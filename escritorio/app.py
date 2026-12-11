"""Aplicación gráfica de Detective Declarativo; Haskell y Prolog hacen el análisis."""

import json
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QObject, QThread, Signal, Slot, Qt
from PySide6.QtWidgets import (
    QApplication, QFrame, QHBoxLayout, QLabel, QLineEdit, QListWidget,
    QMainWindow, QMessageBox, QPushButton, QScrollArea,
    QSplitter, QStackedWidget, QTextEdit, QVBoxLayout, QWidget,
)


RAIZ = Path(__file__).resolve().parent.parent
SERVICIO = RAIZ / ".build" / "servicio"


class Peticion(QObject):
    terminada = Signal(object, object)

    def __init__(self, datos):
        super().__init__()
        self.datos = datos

    def ejecutar(self):
        try:
            resultado = subprocess.run(
                [str(SERVICIO)], input=json.dumps(self.datos, ensure_ascii=False),
                text=True, encoding="utf-8", capture_output=True, cwd=RAIZ,
                timeout=120, check=True,
            )
            respuesta = json.loads(resultado.stdout)
            if respuesta.get("ok") != 1:
                raise ValueError(respuesta.get("error", "El motor no pudo completar la solicitud."))
            self.terminada.emit(respuesta["dato"], None)
        except (OSError, ValueError, subprocess.SubprocessError) as error:
            self.terminada.emit(None, str(error))


def formula(f):
    tipo = f.get("tipo")
    if tipo == "proposicion":
        return f["nombre"]
    if tipo == "predicado":
        return f["nombre"] + "(" + ", ".join(t["nombre"] for t in f["terminos"]) + ")"
    if tipo == "negacion":
        return "no (" + formula(f["formula"]) + ")"
    operadores = {"conjuncion": "y", "disyuncion": "o", "implicacion": "implica", "equivalencia": "si_y_solo_si"}
    if tipo in operadores:
        return "(" + formula(f["izquierda"]) + " " + operadores[tipo] + " " + formula(f["derecha"]) + ")"
    if tipo in ("paraTodo", "existe"):
        palabra = "para todo" if tipo == "paraTodo" else "existe"
        return f"{palabra} {f['variable']} en {f['conjunto']}: {formula(f['formula'])}"
    return "Fórmula desconocida"


def objetivo_texto(o):
    if o["tipo"] == "buscar":
        return f"Buscar {o['variable']} en {o['conjunto']}: {formula(o['formula'])}"
    return o["tipo"].capitalize() + ": " + formula(o["formula"])


def boton(texto, funcion, secundario=False):
    b = QPushButton(texto)
    if secundario:
        b.setProperty("secondary", True)
    b.clicked.connect(funcion)
    return b


def titulo(texto, subtitulo=""):
    caja = QVBoxLayout()
    t = QLabel(texto)
    t.setProperty("heading", True)
    caja.addWidget(t)
    if subtitulo:
        s = QLabel(subtitulo)
        s.setProperty("muted", True)
        s.setWordWrap(True)
        caja.addWidget(s)
    return caja


class Ventana(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Detective Declarativo")
        self.resize(1240, 790)
        self.caso = None
        self.ejemplos = []
        self.respuestas = []
        self.hilos = set()
        self.ocupada = False
        contenedor = QWidget()
        self.setCentralWidget(contenedor)
        horizontal = QHBoxLayout(contenedor)
        horizontal.setContentsMargins(0, 0, 0, 0)
        horizontal.setSpacing(0)

        barra = QFrame()
        barra.setObjectName("sidebar")
        barra.setFixedWidth(210)
        lateral = QVBoxLayout(barra)
        lateral.setContentsMargins(18, 28, 18, 22)
        marca = QLabel("◈  DETECTIVE\n     DECLARATIVO")
        marca.setObjectName("brand")
        lateral.addWidget(marca)
        lateral.addSpacing(35)
        for texto, accion in [("Biblioteca", self.biblioteca), ("Crear un caso", self.editor_nuevo), ("Mis casos", self.mis_casos)]:
            b = boton(texto, accion, True)
            b.setProperty("nav", True)
            lateral.addWidget(b)
        lateral.addStretch()
        pie = QLabel("LÓGICA · INVESTIGACIÓN\nHaskell + Prolog")
        pie.setObjectName("sidebarHint")
        lateral.addWidget(pie)
        horizontal.addWidget(barra)

        self.paginas = QStackedWidget()
        horizontal.addWidget(self.paginas, 1)
        self.estado = QLabel("Listo")
        self.statusBar().addPermanentWidget(self.estado)
        self.construir_biblioteca()
        self.construir_editor()
        self.construir_resultados()
        self.biblioteca()
        self.llamar({"accion": "ejemplos"}, self.recibir_ejemplos)

    def llamar(self, datos, al_terminar):
        if self.ocupada:
            return
        self.ocupada = True
        self.centralWidget().setEnabled(False)
        self.estado.setText("Consultando el motor…")
        self.callback_actual = al_terminar
        hilo = QThread(self)
        self.hilo_actual = hilo
        trabajador = Peticion(datos)
        trabajador.moveToThread(hilo)
        self.hilos.add((hilo, trabajador))
        hilo.started.connect(trabajador.ejecutar)

        trabajador.terminada.connect(self.recibir_respuesta, Qt.ConnectionType.QueuedConnection)
        trabajador.terminada.connect(trabajador.deleteLater)
        hilo.finished.connect(lambda: self.hilos.discard((hilo, trabajador)))
        hilo.finished.connect(hilo.deleteLater)
        hilo.start()

    @Slot(object, object)
    def recibir_respuesta(self, dato, error):
        callback = self.callback_actual
        self.hilo_actual.quit()
        self.ocupada = False
        self.centralWidget().setEnabled(True)
        self.estado.setText("Listo" if error is None else "La operación no se completó")
        if error:
            if self.paginas.currentIndex() == 2:
                self.resultado.setText("No se pudo completar la operación.")
            QMessageBox.warning(self, "Detective Declarativo", error)
        else:
            callback(dato)

    def closeEvent(self, evento):
        if self.ocupada or any(hilo.isRunning() for hilo, _ in self.hilos):
            self.estado.setText("Espera a que termine la operación antes de cerrar.")
            evento.ignore()
        else:
            evento.accept()

    def construir_biblioteca(self):
        pagina = QWidget()
        layout = QVBoxLayout(pagina)
        layout.setContentsMargins(38, 32, 38, 28)
        layout.addLayout(titulo("Elige tu próximo caso", "Explora un expediente y consulta sus conclusiones."))
        layout.addSpacing(18)
        separador = QSplitter(Qt.Orientation.Horizontal)
        self.lista = QListWidget()
        self.lista.currentRowChanged.connect(self.vista_previa)
        separador.addWidget(self.lista)
        panel = QFrame()
        panel.setProperty("card", True)
        detalle = QVBoxLayout(panel)
        detalle.setContentsMargins(24, 24, 24, 24)
        self.preview_titulo = QLabel("Selecciona un caso")
        self.preview_titulo.setProperty("subheading", True)
        self.preview_titulo.setWordWrap(True)
        detalle.addWidget(self.preview_titulo)
        self.preview = QTextEdit()
        self.preview.setReadOnly(True)
        detalle.addWidget(self.preview, 1)
        self.abrir_ejemplo = boton("Abrir expediente  →", self.analizar_seleccion)
        detalle.addWidget(self.abrir_ejemplo)
        separador.addWidget(panel)
        separador.setSizes([320, 650])
        layout.addWidget(separador, 1)
        self.paginas.addWidget(pagina)

    def biblioteca(self):
        self.paginas.setCurrentIndex(0)

    def recibir_ejemplos(self, ejemplos):
        self.ejemplos = ejemplos
        self.lista.clear()
        for e in ejemplos:
            self.lista.addItem(e["titulo"])
        if ejemplos:
            self.lista.setCurrentRow(0)

    def vista_previa(self, indice):
        if not 0 <= indice < len(self.ejemplos):
            return
        caso = self.ejemplos[indice]["caso"]
        self.preview_titulo.setText(caso["titulo"])
        premisas = "\n".join(f"{i}. {formula(p)}" for i, p in enumerate(caso["premisas"], 1))
        preguntas = "\n".join(f"{i}. {objetivo_texto(o)}" for i, o in enumerate(caso["objetivos"], 1))
        self.preview.setPlainText("PREMISAS\n\n" + premisas + "\n\nPREGUNTAS\n\n" + preguntas)

    def analizar_seleccion(self):
        indice = self.lista.currentRow()
        if 0 <= indice < len(self.ejemplos):
            self.abrir_caso(self.ejemplos[indice]["caso"])

    def construir_editor(self):
        pagina = QWidget()
        layout = QVBoxLayout(pagina)
        layout.setContentsMargins(38, 30, 38, 25)
        layout.addLayout(titulo("Nuevo expediente", "Declara los símbolos y escribe una fórmula por línea."))
        contenido = QScrollArea()
        contenido.setWidgetResizable(True)
        formulario = QWidget()
        campos = QVBoxLayout(formulario)
        self.campos = {}
        definiciones = [
            ("titulo", "Título", "El nombre del caso", False),
            ("proposiciones", "Proposiciones", "A, B, C", False),
            ("individuos", "Individuos", "ana, bruno", False),
            ("categorias", "Categorías", "persona=ana,bruno", False),
            ("predicados", "Predicados y argumentos", "culpable/1, ayudo/2", False),
            ("premisas", "Premisas · una por línea", "B implica A\nno A", True),
            ("objetivos", "Preguntas · una por línea", "demostrar: no B\nposibilidad: B", True),
        ]
        for clave, nombre, ejemplo, multilinea in definiciones:
            etiqueta = QLabel(nombre)
            etiqueta.setProperty("fieldLabel", True)
            campos.addWidget(etiqueta)
            entrada = QTextEdit() if multilinea else QLineEdit()
            entrada.setPlaceholderText(ejemplo)
            if multilinea:
                entrada.setFixedHeight(100)
            self.campos[clave] = entrada
            campos.addWidget(entrada)
        contenido.setWidget(formulario)
        layout.addWidget(contenido, 1)
        acciones = QHBoxLayout()
        acciones.addWidget(boton("Volver", self.biblioteca, True))
        acciones.addStretch()
        acciones.addWidget(boton("Validar y analizar  →", self.crear_caso))
        layout.addLayout(acciones)
        self.paginas.addWidget(pagina)

    def editor_nuevo(self):
        for widget in self.campos.values():
            widget.clear()
        self.paginas.setCurrentIndex(1)

    def crear_caso(self):
        def texto(clave):
            w = self.campos[clave]
            return w.toPlainText() if isinstance(w, QTextEdit) else w.text()
        solicitud = {"accion": "crear", "titulo": texto("titulo"),
                     "proposiciones": [x.strip() for x in texto("proposiciones").split(",") if x.strip()],
                     "individuos": [x.strip() for x in texto("individuos").split(",") if x.strip()],
                     "categorias": texto("categorias"), "predicados": texto("predicados"),
                     "premisas": [x.strip() for x in texto("premisas").splitlines() if x.strip()],
                     "objetivos": [x.strip() for x in texto("objetivos").splitlines() if x.strip()]}
        self.llamar(solicitud, self.abrir_caso)

    def construir_resultados(self):
        pagina = QWidget()
        layout = QVBoxLayout(pagina)
        layout.setContentsMargins(38, 30, 38, 25)
        cabecera = QHBoxLayout()
        self.titulo_caso = QLabel()
        self.titulo_caso.setProperty("heading", True)
        cabecera.addWidget(self.titulo_caso, 1)
        cabecera.addWidget(boton("Guardar caso", self.guardar, True))
        layout.addLayout(cabecera)
        self.premisas = QLabel()
        self.premisas.setWordWrap(True)
        self.premisas.setProperty("muted", True)
        layout.addWidget(self.premisas)
        separador = QSplitter(Qt.Orientation.Horizontal)
        self.lista_objetivos = QListWidget()
        self.lista_objetivos.currentRowChanged.connect(self.seleccionar_objetivo)
        separador.addWidget(self.lista_objetivos)
        panel = QFrame()
        panel.setProperty("card", True)
        detalle = QVBoxLayout(panel)
        detalle.setContentsMargins(24, 24, 24, 24)
        self.pregunta = QLabel("Selecciona una pregunta")
        self.pregunta.setProperty("subheading", True)
        self.pregunta.setWordWrap(True)
        detalle.addWidget(self.pregunta)
        self.resultado = QLabel("Pendiente de análisis")
        self.resultado.setProperty("result", True)
        self.resultado.setWordWrap(True)
        detalle.addWidget(self.resultado)
        detalle.addWidget(boton("Explicar este resultado", self.explicar, True))
        self.explicacion = QTextEdit()
        self.explicacion.setReadOnly(True)
        self.explicacion.setPlaceholderText("Aquí aparecerá la demostración, el modelo o las premisas en conflicto.")
        detalle.addWidget(self.explicacion, 1)
        separador.addWidget(panel)
        separador.setSizes([330, 630])
        layout.addWidget(separador, 1)
        self.paginas.addWidget(pagina)

    def abrir_caso(self, caso):
        self.caso = caso
        self.respuestas = [None] * len(caso["objetivos"])
        self.titulo_caso.setText(caso["titulo"])
        self.premisas.setText("Premisas: " + "   ·   ".join(formula(p) for p in caso["premisas"]))
        self.lista_objetivos.clear()
        for obj in caso["objetivos"]:
            self.lista_objetivos.addItem(objetivo_texto(obj))
        self.paginas.setCurrentIndex(2)
        self.lista_objetivos.setCurrentRow(0)

    def seleccionar_objetivo(self, indice):
        if self.caso is None or not 0 <= indice < len(self.respuestas):
            return
        self.pregunta.setText(objetivo_texto(self.caso["objetivos"][indice]))
        self.explicacion.clear()
        if self.respuestas[indice] is not None:
            self.mostrar_estado(self.respuestas[indice])
            return
        self.resultado.setText("Analizando…")
        caso_actual = self.caso
        def recibido(respuesta):
            if self.caso is caso_actual:
                self.respuestas[indice] = respuesta
                if self.lista_objetivos.currentRow() == indice:
                    self.mostrar_estado(respuesta)
        self.llamar({"accion": "analizar", "caso": self.caso, "indice": indice}, recibido)

    def mostrar_estado(self, respuesta):
        etiquetas = {"deducida": "✓  Se deduce de las premisas", "negacion_deducida": "✕  Se deduce la negación",
                     "indeterminada": "◌  La información no permite decidir", "inconsistente": "⚠  Premisas inconsistentes",
                     "posible": "✓  Es posible", "imposible": "✕  No es posible"}
        if respuesta["tipo"] == "busqueda":
            self.resultado.setText("\n".join(x["nombre"] + ": " + etiquetas.get(x["estado"], x["estado"]) for x in respuesta["individuos"]))
        else:
            self.resultado.setText(etiquetas.get(respuesta["estado"], respuesta["estado"]))

    def explicar(self):
        indice = self.lista_objetivos.currentRow()
        if self.caso is None or indice < 0:
            return
        caso_actual = self.caso
        self.explicacion.setPlainText("Generando justificación…")
        def mostrar(lineas):
            if self.caso is caso_actual and self.lista_objetivos.currentRow() == indice:
                self.explicacion.setPlainText("\n".join(lineas))
        self.llamar({"accion": "explicar", "caso": self.caso, "indice": indice}, mostrar)

    def guardar(self):
        from PySide6.QtWidgets import QInputDialog
        nombre, aceptado = QInputDialog.getText(self, "Guardar caso", "Nombre del archivo (sin extensión):")
        if aceptado and nombre:
            self.llamar({"accion": "guardar", "caso": self.caso, "nombre": nombre},
                        lambda ruta: QMessageBox.information(self, "Caso guardado", f"Guardado en {ruta}"))

    def mis_casos(self):
        def mostrar(nombres):
            if not nombres:
                QMessageBox.information(self, "Mis casos", "Todavía no hay casos guardados.")
                return
            from PySide6.QtWidgets import QInputDialog
            nombre, aceptado = QInputDialog.getItem(self, "Mis casos", "Selecciona un caso:", nombres, 0, False)
            if aceptado:
                self.llamar({"accion": "abrir", "nombre": nombre}, self.abrir_caso)
        self.llamar({"accion": "listar"}, mostrar)


ESTILO = """
QMainWindow, QWidget { background: #f3f8f6; color: #19343e; font-family: 'DejaVu Sans'; font-size: 13px; }
#sidebar { background: #112e36; }
#sidebar QLabel { background: transparent; }
#brand { color: #ecfffa; font-size: 16px; font-weight: 700; }
#sidebarHint { color: #9bb9b5; font-size: 11px; }
QLabel[heading="true"] { font-size: 25px; font-weight: 700; color: #142f3a; }
QLabel[subheading="true"] { font-size: 18px; font-weight: 700; }
QLabel[muted="true"] { color: #627d81; }
QLabel[fieldLabel="true"] { font-weight: 600; margin-top: 8px; }
QLabel[result="true"] { background: #e2f3ed; color: #147052; padding: 14px; border-radius: 8px; }
QFrame[card="true"] { background: white; border: 1px solid #deebe6; border-radius: 12px; }
QFrame[card="true"] QLabel { background: transparent; }
QFrame[card="true"] QLabel[result="true"] { background: #e2f3ed; }
QPushButton { background: #176d6d; color: white; padding: 11px 16px; border: 0; border-radius: 7px; font-weight: 600; }
QPushButton:hover { background: #20827f; }
QPushButton[secondary="true"] { background: #e4f0ed; color: #176d6d; }
QPushButton[nav="true"] { text-align: left; background: #193f46; color: #d9efea; }
QPushButton[nav="true"]:hover { background: #285a60; }
QListWidget, QTextEdit, QLineEdit { background: white; border: 1px solid #dce9e5; border-radius: 8px; padding: 9px; }
QListWidget::item { padding: 13px 8px; border-radius: 5px; }
QListWidget::item:selected { background: #d9f0e9; color: #125c59; }
QScrollArea { border: none; }
"""


def main():
    app = QApplication(sys.argv)
    app.setStyleSheet(ESTILO)
    ventana = Ventana()
    ventana.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
