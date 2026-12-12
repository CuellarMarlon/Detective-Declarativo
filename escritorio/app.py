"""Aplicación gráfica de Detective Declarativo; Haskell y Prolog hacen el análisis."""

import json
import subprocess
import sys
from pathlib import Path

from PySide6.QtCore import QObject, QSize, QThread, Signal, Slot, Qt
from PySide6.QtGui import QColor, QIcon, QPainter, QPixmap
from PySide6.QtWidgets import (
    QApplication, QFrame, QGridLayout, QHBoxLayout, QLabel, QLineEdit, QListWidget,
    QListWidgetItem, QMainWindow, QMessageBox, QPushButton, QScrollArea,
    QSizePolicy, QSplitter, QStackedWidget, QTextEdit, QVBoxLayout, QWidget,
)


RAIZ = Path(__file__).resolve().parent.parent
SERVICIO = RAIZ / ".build" / "servicio"
ICONOS = Path(__file__).resolve().parent / "recursos" / "iconos"
IMAGENES = Path(__file__).resolve().parent / "recursos" / "imagenes"
DESCRIPCIONES = {
    "Sospechosos A y B": "Una deducción sobre la culpabilidad de A y B.",
    "Personas culpables": "Relaciona la culpabilidad con las sospechas.",
    "Nobles y cazadores (variante de Goodman)": "Averigua quién dice la verdad y quién miente.",
    "Holmes y Watson: el canguro y el zoológico": "Una pista sobre un canguro y un zoológico.",
    "Red de sospechosos: un vínculo común": "Una relación simétrica entre tres sospechosos.",
    "¿Cada sospechoso confía en la misma persona?": "Comprueba el orden de los cuantificadores.",
    "Los siete sospechosos de Craig": "Una conclusión a partir de tres indicios.",
}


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


def icono_vintage(archivo, color=None):
    """Carga los iconos incluidos junto a la aplicación, sin depender del directorio actual."""
    imagen = QPixmap(str(ICONOS / archivo))
    if color and not imagen.isNull():
        pintor = QPainter(imagen)
        pintor.setCompositionMode(QPainter.CompositionMode.CompositionMode_SourceIn)
        pintor.fillRect(imagen.rect(), QColor(color))
        pintor.end()
    return QIcon(imagen)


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


class TarjetaCaso(QPushButton):
    """Tarjeta seleccionable: mantiene foco de teclado y accesibilidad de botón."""

    def __init__(self, codigo, tipo, nombre, resumen, cantidad, al_elegir):
        super().__init__()
        self.setProperty("caseCard", True)
        self.setCursor(Qt.CursorShape.PointingHandCursor)
        self.setMinimumHeight(150)
        self.setSizePolicy(QSizePolicy.Policy.Expanding, QSizePolicy.Policy.Minimum)
        self.setAccessibleName(f"{nombre}, {tipo}, {cantidad}")
        contenido = QVBoxLayout(self)
        contenido.setContentsMargins(20, 16, 20, 16)
        contenido.setSpacing(7)
        superior = QHBoxLayout()
        identificador = QLabel(codigo)
        identificador.setProperty("caseCode", True)
        identificador.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        superior.addWidget(identificador)
        superior.addStretch()
        etiqueta = QLabel(tipo)
        etiqueta.setProperty("caseBadge", True)
        etiqueta.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        superior.addWidget(etiqueta)
        contenido.addLayout(superior)
        nombre_caso = QLabel(nombre)
        nombre_caso.setProperty("caseTitle", True)
        nombre_caso.setWordWrap(True)
        nombre_caso.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        contenido.addWidget(nombre_caso)
        descripcion = QLabel(resumen)
        descripcion.setProperty("caseDescription", True)
        descripcion.setWordWrap(True)
        descripcion.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        contenido.addWidget(descripcion)
        contenido.addStretch()
        pie = QLabel(cantidad)
        pie.setProperty("caseCount", True)
        pie.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
        contenido.addWidget(pie)
        self.clicked.connect(al_elegir)


class Ventana(QMainWindow):
    def __init__(self):
        super().__init__()
        self.setWindowTitle("Detective Declarativo")
        self.resize(1240, 790)
        self.caso = None
        self.ejemplos = []
        self.casos_catalogo = []
        self.filtro = "todos"
        self.nombre_guardado = None
        self.editando_nombre = None
        self.respuestas = []
        self.hilos = set()
        self.ocupada = False
        contenedor = QWidget()
        self.setCentralWidget(contenedor)
        horizontal = QVBoxLayout(contenedor)
        horizontal.setContentsMargins(0, 0, 0, 0)
        horizontal.setSpacing(0)

        self.barra = QFrame()
        self.barra.setObjectName("sidebar")
        lateral = QHBoxLayout(self.barra)
        lateral.setContentsMargins(32, 12, 32, 0)
        cabecera_marca = QHBoxLayout()
        cabecera_marca.setSpacing(10)
        sello = QLabel()
        sello.setObjectName("brandSeal")
        sello.setFixedSize(43, 43)
        sello.setAlignment(Qt.AlignmentFlag.AlignCenter)
        sello.setPixmap(icono_vintage("icons8-detective-100.png", "#c99a4d").pixmap(27, 27))
        cabecera_marca.addWidget(sello)
        titulos_marca = QVBoxLayout()
        titulos_marca.setSpacing(0)
        marca = QLabel("Detective Declarativo")
        marca.setObjectName("brand")
        firma = QLabel("LÓGICA + INVESTIGACIÓN")
        firma.setObjectName("brandCaption")
        titulos_marca.addWidget(marca)
        titulos_marca.addWidget(firma)
        cabecera_marca.addLayout(titulos_marca)
        cabecera_marca.addStretch()
        lateral.addLayout(cabecera_marca)
        lateral.addStretch()
        self.botones_menu = {}
        for texto, icono, accion in [
            ("Biblioteca", "icons8-open-book-64.png", self.biblioteca),
            ("Crear un caso", "icons8-pencil-drawing-64.png", self.editor_nuevo),
        ]:
            b = boton(texto, accion, True)
            b.setProperty("nav", True)
            b.setProperty("iconFile", icono)
            b.setIconSize(QSize(18, 18))
            self.botones_menu[texto] = b
            lateral.addWidget(b, 0, Qt.AlignmentFlag.AlignBottom)
        horizontal.addWidget(self.barra)

        self.paginas = QStackedWidget()
        horizontal.addWidget(self.paginas, 1)
        self.estado = QLabel("Listo")
        self.statusBar().addPermanentWidget(self.estado)
        self.construir_biblioteca()
        self.construir_editor()
        self.construir_resultados()
        self.biblioteca()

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
        pagina.setObjectName("library")
        raiz = QVBoxLayout(pagina)
        raiz.setContentsMargins(0, 0, 0, 0)
        scroll = QScrollArea()
        self.scroll_biblioteca = scroll
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        scroll.setAlignment(Qt.AlignmentFlag.AlignHCenter | Qt.AlignmentFlag.AlignTop)
        contenido = QWidget()
        contenido.setObjectName("libraryContent")
        contenido.setMaximumWidth(1220)
        layout = QVBoxLayout(contenido)
        layout.setContentsMargins(32, 28, 32, 36)
        layout.setSpacing(22)
        portada = QFrame()
        portada.setProperty("card", True)
        encabezado = QHBoxLayout(portada)
        encabezado.setContentsMargins(28, 0, 0, 0)
        encabezado.setSpacing(20)
        texto_portada = QVBoxLayout()
        ceja = QLabel("ARCHIVO DE EXPEDIENTES")
        ceja.setProperty("eyebrow", True)
        texto_portada.addWidget(ceja)
        texto_portada.addLayout(titulo("Biblioteca de casos", "Explora los casos de ejemplo o tus expedientes guardados antes de analizarlos."))
        encabezado.addLayout(texto_portada, 3)
        imagen = QLabel()
        imagen.setMinimumSize(280, 190)
        imagen.setMaximumHeight(210)
        imagen.setSizePolicy(QSizePolicy.Policy.Expanding, QSizePolicy.Policy.Fixed)
        imagen.setPixmap(QPixmap(str(IMAGENES / "escritorio.jpeg")).scaled(
            QSize(500, 210), Qt.AspectRatioMode.KeepAspectRatioByExpanding,
            Qt.TransformationMode.SmoothTransformation))
        imagen.setScaledContents(True)
        encabezado.addWidget(imagen, 2)
        layout.addWidget(portada)
        filtros = QHBoxLayout()
        etiqueta = QLabel("Selecciona un expediente")
        etiqueta.setProperty("subheading", True)
        filtros.addWidget(etiqueta)
        filtros.addStretch()
        self.botones_filtro = {}
        for texto, filtro in [("Todos", "todos"), ("Ejemplos", "ejemplo"), ("Guardados", "guardado")]:
            control = boton(texto, lambda _, valor=filtro: self.aplicar_filtro(valor), True)
            control.setProperty("filter", True)
            self.botones_filtro[filtro] = control
            filtros.addWidget(control)
        self.contador_casos = QLabel("0 casos")
        self.contador_casos.setProperty("badge", True)
        filtros.addWidget(self.contador_casos)
        layout.addLayout(filtros)
        self.lista = QListWidget(pagina)
        self.lista.hide()
        self.lista.currentRowChanged.connect(self.vista_previa)
        self.rejilla_casos = QGridLayout()
        self.rejilla_casos.setSpacing(16)
        self.tarjetas = []
        self.columnas_casos = None
        layout.addLayout(self.rejilla_casos)
        self.mensaje_vacio = QLabel("No hay expedientes en esta sección.")
        self.mensaje_vacio.setProperty("muted", True)
        self.mensaje_vacio.hide()
        layout.addWidget(self.mensaje_vacio)
        self.panel_preview = QFrame()
        self.panel_preview.setProperty("card", True)
        detalle = QVBoxLayout(self.panel_preview)
        detalle.setContentsMargins(28, 24, 28, 24)
        detalle.setSpacing(18)
        cabecera_preview = QHBoxLayout()
        miniatura = QLabel()
        miniatura.setFixedSize(58, 58)
        miniatura.setPixmap(QPixmap(str(IMAGENES / "reloj.jpeg")).scaled(
            miniatura.size(), Qt.AspectRatioMode.KeepAspectRatioByExpanding,
            Qt.TransformationMode.SmoothTransformation))
        miniatura.setScaledContents(True)
        cabecera_preview.addWidget(miniatura)
        titulos = QVBoxLayout()
        self.preview_codigo = QLabel("EXPEDIENTE")
        self.preview_codigo.setProperty("caseCode", True)
        titulos.addWidget(self.preview_codigo)
        self.preview_titulo = QLabel("Selecciona un caso")
        self.preview_titulo.setProperty("subheading", True)
        self.preview_titulo.setWordWrap(True)
        titulos.addWidget(self.preview_titulo)
        cabecera_preview.addLayout(titulos, 1)
        self.editar_ejemplo = boton("Editar expediente", self.editar_seleccion, True)
        self.editar_ejemplo.setProperty("outline", True)
        cabecera_preview.addWidget(self.editar_ejemplo)
        self.abrir_ejemplo = boton("Abrir y analizar expediente  →", self.analizar_seleccion)
        cabecera_preview.addWidget(self.abrir_ejemplo)
        detalle.addLayout(cabecera_preview)
        linea = QFrame()
        linea.setFrameShape(QFrame.Shape.HLine)
        detalle.addWidget(linea)
        for nombre, atributo in [("Premisas formalizadas", "filas_premisas"), ("Preguntas del caso", "filas_preguntas")]:
            encabezado_lista = QLabel(nombre)
            encabezado_lista.setProperty("sectionTitle", True)
            detalle.addWidget(encabezado_lista)
            contenedor = QFrame()
            contenedor.setProperty("formulaRows", True)
            filas = QVBoxLayout(contenedor)
            filas.setContentsMargins(0, 0, 0, 0)
            filas.setSpacing(0)
            setattr(self, atributo, filas)
            detalle.addWidget(contenedor)
        layout.addWidget(self.panel_preview)
        scroll.setWidget(contenido)
        raiz.addWidget(scroll)
        self.paginas.addWidget(pagina)

    def biblioteca(self):
        self.paginas.setCurrentIndex(0)
        self.marcar_menu("Biblioteca")
        self.actualizar_catalogo()

    def actualizar_catalogo(self):
        self.llamar({"accion": "catalogo"}, self.recibir_catalogo)

    def recibir_catalogo(self, datos):
        self.casos_catalogo = datos["casos"]
        self.ejemplos = [entrada for entrada in self.casos_catalogo if entrada["origen"] == "ejemplo"]
        self.aplicar_filtro(self.filtro)
        if datos["errores"]:
            QMessageBox.warning(self, "Archivos que no se pudieron abrir", "\n".join(datos["errores"]))

    def aplicar_filtro(self, filtro):
        self.filtro = filtro
        visibles = [entrada for entrada in self.casos_catalogo if filtro == "todos" or entrada["origen"] == filtro]
        self.lista.clear()
        for tarjeta in self.tarjetas:
            self.rejilla_casos.removeWidget(tarjeta)
            tarjeta.deleteLater()
        self.tarjetas.clear()
        for nombre_filtro, control in self.botones_filtro.items():
            control.setProperty("active", nombre_filtro == filtro)
            control.style().unpolish(control)
            control.style().polish(control)
        for numero, entrada in enumerate(visibles, 1):
            caso = entrada["caso"]
            origen = "Guardado" if entrada["origen"] == "guardado" else "Ejemplo"
            tipo = "Predicados" if caso["contexto"]["predicados"] else "Proposicional"
            codigo = entrada.get("nombre", f"EXP-{self.casos_catalogo.index(entrada) + 1:02d}")
            item = QListWidgetItem(caso["titulo"])
            item.setData(Qt.ItemDataRole.UserRole, entrada)
            self.lista.addItem(item)
            cantidad = (f"{len(caso['premisas'])} {'premisa' if len(caso['premisas']) == 1 else 'premisas'}"
                        f" · {len(caso['objetivos'])} {'pregunta' if len(caso['objetivos']) == 1 else 'preguntas'}")
            descripcion = ("Expediente guardado en tu equipo." if origen == "Guardado"
                           else DESCRIPCIONES.get(caso["titulo"], "Caso preparado para investigar."))
            tarjeta = TarjetaCaso(codigo, origen if origen == "Guardado" else tipo,
                caso["titulo"], descripcion, cantidad,
                lambda _, fila=numero - 1: self.lista.setCurrentRow(fila))
            self.tarjetas.append(tarjeta)
        self.organizar_tarjetas()
        self.contador_casos.setText(f"{len(visibles)} casos")
        habilitado = bool(visibles)
        self.editar_ejemplo.setEnabled(habilitado)
        self.abrir_ejemplo.setEnabled(habilitado)
        self.panel_preview.setVisible(habilitado)
        self.mensaje_vacio.setVisible(not habilitado)
        if habilitado:
            self.lista.setCurrentRow(0)

    def organizar_tarjetas(self):
        columnas = 3 if self.width() >= 1000 else 2 if self.width() >= 680 else 1
        self.columnas_casos = columnas
        for indice, tarjeta in enumerate(self.tarjetas):
            self.rejilla_casos.addWidget(tarjeta, indice // columnas, indice % columnas)
        for columna in range(3):
            self.rejilla_casos.setColumnStretch(columna, 1 if columna < columnas else 0)

    def resizeEvent(self, evento):
        super().resizeEvent(evento)
        if hasattr(self, "tarjetas") and self.tarjetas:
            columnas = 3 if self.width() >= 1000 else 2 if self.width() >= 680 else 1
            if columnas != self.columnas_casos:
                self.organizar_tarjetas()
        if hasattr(self, "tarjetas_premisas") and self.tarjetas_premisas:
            self.organizar_premisas()

    def marcar_menu(self, seleccionado):
        for nombre, widget in self.botones_menu.items():
            widget.setProperty("active", nombre == seleccionado)
            widget.setIcon(icono_vintage(widget.property("iconFile"),
                                         "#8b5738" if nombre == seleccionado else "#fffaf1"))
            widget.style().unpolish(widget)
            widget.style().polish(widget)

    def vista_previa(self, indice):
        item = self.lista.item(indice)
        if item is None:
            return
        entrada = item.data(Qt.ItemDataRole.UserRole)
        caso = entrada["caso"]
        self.preview_codigo.setText("EXPEDIENTE " + entrada.get("nombre", f"EXP-{self.casos_catalogo.index(entrada) + 1:02d}"))
        self.preview_titulo.setText(caso["titulo"])
        self.rellenar_filas(self.filas_premisas, [formula(p) for p in caso["premisas"]], "P")
        self.rellenar_filas(self.filas_preguntas, [objetivo_texto(o) for o in caso["objetivos"]], "")
        for numero, tarjeta in enumerate(self.tarjetas):
            tarjeta.setProperty("selected", numero == indice)
            tarjeta.style().unpolish(tarjeta)
            tarjeta.style().polish(tarjeta)

    def rellenar_filas(self, layout, textos, prefijo):
        while layout.count():
            item = layout.takeAt(0)
            if item.widget() is not None:
                item.widget().deleteLater()
        if not textos:
            textos = ["Sin elementos registrados."]
        for numero, texto in enumerate(textos, 1):
            fila = QFrame()
            fila.setProperty("formulaRow", True)
            contenido = QHBoxLayout(fila)
            contenido.setContentsMargins(14, 8, 14, 8)
            marcador = QLabel(f"{prefijo}{numero}" if prefijo else "⌕")
            marcador.setProperty("caseCode", True)
            marcador.setFixedWidth(28)
            contenido.addWidget(marcador, 0, Qt.AlignmentFlag.AlignTop)
            etiqueta = QLabel(texto)
            etiqueta.setTextFormat(Qt.TextFormat.PlainText)
            etiqueta.setProperty("formulaText", True)
            etiqueta.setWordWrap(True)
            etiqueta.setTextInteractionFlags(Qt.TextInteractionFlag.TextSelectableByMouse)
            contenido.addWidget(etiqueta, 1)
            layout.addWidget(fila)

    def analizar_seleccion(self):
        item = self.lista.currentItem()
        if item is not None:
            entrada = item.data(Qt.ItemDataRole.UserRole)
            self.nombre_guardado = entrada.get("nombre")
            self.abrir_caso(entrada["caso"])

    def editar_seleccion(self):
        item = self.lista.currentItem()
        if item is not None:
            entrada = item.data(Qt.ItemDataRole.UserRole)
            self.abrir_editor(entrada["caso"], entrada.get("nombre"))

    def construir_editor(self):
        pagina = QWidget()
        layout = QVBoxLayout(pagina)
        layout.setContentsMargins(0, 0, 0, 0)
        contenido = QScrollArea()
        self.scroll_editor = contenido
        contenido.setWidgetResizable(True)
        contenido.setAlignment(Qt.AlignmentFlag.AlignHCenter | Qt.AlignmentFlag.AlignTop)
        contenido.setFrameShape(QFrame.Shape.NoFrame)
        formulario = QWidget()
        formulario.setObjectName("editorContent")
        formulario.setMaximumWidth(900)
        campos = QVBoxLayout(formulario)
        campos.setContentsMargins(32, 28, 32, 36)
        campos.setSpacing(20)
        encabezado_pagina = QHBoxLayout()
        textos_encabezado = QVBoxLayout()
        self.editor_encabezado = QLabel("Redactar nuevo expediente")
        self.editor_encabezado.setProperty("heading", True)
        self.editor_encabezado.setWordWrap(True)
        textos_encabezado.addWidget(self.editor_encabezado)
        subtitulo = QLabel("Declara el vocabulario y escribe una fórmula por línea.")
        subtitulo.setProperty("muted", True)
        subtitulo.setWordWrap(True)
        textos_encabezado.addWidget(subtitulo)
        encabezado_pagina.addLayout(textos_encabezado, 1)
        encabezado_pagina.addWidget(boton("▷  Validar y analizar", self.crear_caso))
        campos.addLayout(encabezado_pagina)
        self.campos = {}
        definiciones = [
            ("titulo", "Título", "El nombre del caso", False),
            ("proposiciones", "Proposiciones · una por línea", "A\nB\nC", True),
            ("individuos", "Individuos · uno por línea", "ana\nbruno", True),
            ("categorias", "Categorías · una por línea", "persona=ana,bruno", True),
            ("predicados", "Predicados y argumentos · uno por línea", "culpable/1\nayudo/2", True),
            ("premisas", "Premisas · una por línea", "B implica A\nno A", True),
            ("objetivos", "Preguntas · una por línea", "demostrar: no B\nposibilidad: B", True),
        ]
        def campo(clave, nombre, ejemplo, multilinea):
            bloque = QVBoxLayout()
            etiqueta = QLabel(nombre)
            etiqueta.setProperty("fieldLabel", True)
            bloque.addWidget(etiqueta)
            entrada = QTextEdit() if multilinea else QLineEdit()
            entrada.setPlaceholderText(ejemplo)
            if multilinea:
                entrada.setFixedHeight(80 if clave not in ("premisas", "objetivos") else 120)
                entrada.setProperty("formula", True)
            self.campos[clave] = entrada
            bloque.addWidget(entrada)
            return bloque

        tarjeta_titulo = QFrame()
        tarjeta_titulo.setProperty("card", True)
        fila_titulo = QHBoxLayout(tarjeta_titulo)
        fila_titulo.setContentsMargins(20, 16, 20, 16)
        fila_titulo.setSpacing(15)
        miniatura = QLabel()
        miniatura.setFixedSize(72, 72)
        miniatura.setPixmap(QPixmap(str(IMAGENES / "carpetas.jpeg")).scaled(
            miniatura.size(), Qt.AspectRatioMode.KeepAspectRatioByExpanding,
            Qt.TransformationMode.SmoothTransformation))
        miniatura.setScaledContents(True)
        fila_titulo.addWidget(miniatura)
        fila_titulo.addLayout(campo(*definiciones[0]), 1)
        campos.addWidget(tarjeta_titulo)

        tarjeta_vocabulario = QFrame()
        tarjeta_vocabulario.setProperty("card", True)
        vocabulario = QVBoxLayout(tarjeta_vocabulario)
        vocabulario.setContentsMargins(22, 18, 22, 20)
        vocabulario.setSpacing(12)
        encabezado = QLabel("1. Vocabulario del dominio")
        encabezado.setProperty("subheading", True)
        vocabulario.addWidget(encabezado)
        separador_vocabulario = QFrame()
        separador_vocabulario.setFrameShape(QFrame.Shape.HLine)
        vocabulario.addWidget(separador_vocabulario)
        cuadricula = QGridLayout()
        for indice, definicion in enumerate(definiciones[1:5]):
            cuadricula.addLayout(campo(*definicion), indice // 2, indice % 2)
        vocabulario.addLayout(cuadricula)
        campos.addWidget(tarjeta_vocabulario)

        tarjeta_formulas = QFrame()
        tarjeta_formulas.setProperty("card", True)
        formulas = QVBoxLayout(tarjeta_formulas)
        formulas.setContentsMargins(22, 18, 22, 20)
        formulas.setSpacing(12)
        encabezado_formulas = QLabel("2. Fórmulas y preguntas")
        encabezado_formulas.setProperty("subheading", True)
        formulas.addWidget(encabezado_formulas)
        separador_formulas = QFrame()
        separador_formulas.setFrameShape(QFrame.Shape.HLine)
        formulas.addWidget(separador_formulas)
        for definicion in definiciones[5:]:
            formulas.addLayout(campo(*definicion))
        acciones = QHBoxLayout()
        acciones.addWidget(boton("Volver", self.biblioteca, True))
        acciones.addStretch()
        acciones.addWidget(boton("▷  Validar y analizar", self.crear_caso))
        formulas.addLayout(acciones)
        campos.addWidget(tarjeta_formulas)
        contenido.setWidget(formulario)
        layout.addWidget(contenido, 1)
        self.paginas.addWidget(pagina)

    def editor_nuevo(self):
        self.editando_nombre = None
        self.nombre_guardado = None
        for widget in self.campos.values():
            widget.clear()
        self.editor_encabezado.setText("Redactar nuevo expediente")
        self.paginas.setCurrentIndex(1)
        self.marcar_menu("Crear un caso")

    def abrir_editor(self, caso, nombre_guardado=None):
        contexto = caso["contexto"]
        valores = {
            "titulo": caso["titulo"],
            "proposiciones": "\n".join(contexto["proposiciones"]),
            "individuos": "\n".join(contexto["individuos"]),
            "categorias": "\n".join(c["nombre"] + "=" + ",".join(c["miembros"]) for c in contexto["categorias"]),
            "predicados": "\n".join(p["nombre"] + "/" + str(p["aridad"]) for p in contexto["predicados"]),
            "premisas": "\n".join(formula(f) for f in caso["premisas"]),
            "objetivos": "\n".join(objetivo_texto(o) for o in caso["objetivos"]),
        }
        for clave, valor in valores.items():
            widget = self.campos[clave]
            widget.setPlainText(valor) if isinstance(widget, QTextEdit) else widget.setText(valor)
        self.editando_nombre = nombre_guardado
        self.nombre_guardado = nombre_guardado
        self.editor_encabezado.setText("Editar expediente")
        self.paginas.setCurrentIndex(1)
        self.marcar_menu("Crear un caso")

    def crear_caso(self):
        def texto(clave):
            w = self.campos[clave]
            return w.toPlainText() if isinstance(w, QTextEdit) else w.text()
        def entradas(clave):
            return [linea.strip() for linea in texto(clave).splitlines() if linea.strip()]
        solicitud = {"accion": "crear", "titulo": texto("titulo"),
                     "proposiciones": entradas("proposiciones"),
                     "individuos": entradas("individuos"),
                     "categorias": ";".join(entradas("categorias")), "predicados": ",".join(entradas("predicados")),
                     "premisas": [x.strip() for x in texto("premisas").splitlines() if x.strip()],
                     "objetivos": [x.strip() for x in texto("objetivos").splitlines() if x.strip()]}
        def validado(caso):
            if self.editando_nombre is None:
                self.nombre_guardado = None
                self.abrir_caso(caso)
            else:
                nombre = self.editando_nombre
                def actualizado(_):
                    self.nombre_guardado = nombre
                    self.abrir_caso(caso)
                self.llamar({"accion": "actualizar", "nombre": nombre, "caso": caso}, actualizado)
        self.llamar(solicitud, validado)

    def construir_resultados(self):
        pagina = QWidget()
        raiz = QVBoxLayout(pagina)
        raiz.setContentsMargins(0, 0, 0, 0)
        scroll = QScrollArea()
        self.scroll_resultados = scroll
        scroll.setWidgetResizable(True)
        scroll.setFrameShape(QFrame.Shape.NoFrame)
        scroll.setAlignment(Qt.AlignmentFlag.AlignHCenter | Qt.AlignmentFlag.AlignTop)
        contenido = QWidget()
        contenido.setObjectName("resultsContent")
        contenido.setMaximumWidth(1220)
        layout = QVBoxLayout(contenido)
        layout.setContentsMargins(32, 28, 32, 32)
        layout.setSpacing(18)
        panel_cabecera = QFrame()
        panel_cabecera.setProperty("card", True)
        cabecera = QHBoxLayout(panel_cabecera)
        cabecera.setContentsMargins(20, 16, 20, 16)
        imagen = QLabel()
        imagen.setFixedSize(64, 64)
        imagen.setPixmap(QPixmap(str(IMAGENES / "reloj.jpeg")).scaled(
            imagen.size(), Qt.AspectRatioMode.KeepAspectRatioByExpanding,
            Qt.TransformationMode.SmoothTransformation))
        imagen.setScaledContents(True)
        cabecera.addWidget(imagen)
        textos_cabecera = QVBoxLayout()
        self.volver_resultados = boton("←  Volver a Biblioteca", self.biblioteca, True)
        self.volver_resultados.setProperty("link", True)
        textos_cabecera.addWidget(self.volver_resultados, 0, Qt.AlignmentFlag.AlignLeft)
        self.titulo_caso = QLabel()
        self.titulo_caso.setProperty("heading", True)
        self.titulo_caso.setWordWrap(True)
        textos_cabecera.addWidget(self.titulo_caso)
        cabecera.addLayout(textos_cabecera, 1)
        boton_guardar = boton("Guardar caso (.json)", self.guardar, True)
        boton_guardar.setProperty("outline", True)
        cabecera.addWidget(boton_guardar)
        layout.addWidget(panel_cabecera)
        panel_premisas = QFrame()
        panel_premisas.setProperty("card", True)
        contenido_premisas = QVBoxLayout(panel_premisas)
        contenido_premisas.setContentsMargins(16, 14, 16, 14)
        etiqueta_premisas = QLabel("PREMISAS ACTIVAS")
        etiqueta_premisas.setProperty("eyebrow", True)
        contenido_premisas.addWidget(etiqueta_premisas)
        self.rejilla_premisas = QGridLayout()
        self.rejilla_premisas.setSpacing(8)
        self.tarjetas_premisas = []
        contenido_premisas.addLayout(self.rejilla_premisas)
        layout.addWidget(panel_premisas)
        separador = QSplitter(Qt.Orientation.Horizontal)
        separador.setChildrenCollapsible(False)
        separador.setMinimumHeight(390)
        panel_objetivos = QWidget()
        columna_objetivos = QVBoxLayout(panel_objetivos)
        columna_objetivos.setContentsMargins(0, 0, 0, 0)
        etiqueta_objetivos = QLabel("Objetivos")
        etiqueta_objetivos.setProperty("subheading", True)
        columna_objetivos.addWidget(etiqueta_objetivos)
        self.lista_objetivos = QListWidget()
        self.lista_objetivos.setObjectName("goalList")
        self.lista_objetivos.setWordWrap(True)
        self.lista_objetivos.setTextElideMode(Qt.TextElideMode.ElideNone)
        self.lista_objetivos.currentRowChanged.connect(self.seleccionar_objetivo)
        columna_objetivos.addWidget(self.lista_objetivos, 1)
        separador.addWidget(panel_objetivos)
        panel = QFrame()
        panel.setProperty("card", True)
        detalle = QVBoxLayout(panel)
        detalle.setContentsMargins(24, 24, 24, 24)
        etiqueta_pregunta = QLabel("PREGUNTA SELECCIONADA")
        etiqueta_pregunta.setProperty("eyebrow", True)
        detalle.addWidget(etiqueta_pregunta)
        encabezado_resultado = QHBoxLayout()
        self.pregunta = QLabel("Selecciona una pregunta")
        self.pregunta.setProperty("subheading", True)
        self.pregunta.setWordWrap(True)
        encabezado_resultado.addWidget(self.pregunta, 1)
        encabezado_resultado.addWidget(boton("Explicar este resultado", self.explicar))
        detalle.addLayout(encabezado_resultado)
        self.resultado = QLabel("Pendiente de análisis")
        self.resultado.setProperty("result", True)
        self.resultado.setWordWrap(True)
        detalle.addWidget(self.resultado)
        linea = QFrame()
        linea.setFrameShape(QFrame.Shape.HLine)
        detalle.addWidget(linea)
        etiqueta_explicacion = QLabel("Demostración o contraejemplo")
        etiqueta_explicacion.setProperty("fieldLabel", True)
        detalle.addWidget(etiqueta_explicacion)
        self.explicacion = QTextEdit()
        self.explicacion.setReadOnly(True)
        self.explicacion.setProperty("formula", True)
        self.explicacion.setPlaceholderText("Aquí aparecerá la demostración, el modelo o las premisas en conflicto.")
        detalle.addWidget(self.explicacion, 1)
        separador.addWidget(panel)
        separador.setSizes([330, 630])
        layout.addWidget(separador, 1)
        scroll.setWidget(contenido)
        raiz.addWidget(scroll)
        self.paginas.addWidget(pagina)

    def abrir_caso(self, caso):
        self.caso = caso
        self.respuestas = [None] * len(caso["objetivos"])
        self.titulo_caso.setText(caso["titulo"])
        self.actualizar_premisas(caso["premisas"])
        self.lista_objetivos.clear()
        for obj in caso["objetivos"]:
            item = QListWidgetItem()
            item.setSizeHint(QSize(0, 90))
            item.setToolTip(objetivo_texto(obj))
            self.lista_objetivos.addItem(item)
            tarjeta = QWidget()
            tarjeta.setProperty("goalCard", True)
            contenido = QVBoxLayout(tarjeta)
            contenido.setContentsMargins(10, 6, 10, 6)
            contenido.setSpacing(4)
            pregunta = QLabel(objetivo_texto(obj))
            pregunta.setProperty("goalFormula", True)
            pregunta.setWordWrap(True)
            pregunta.setTextFormat(Qt.TextFormat.PlainText)
            pregunta.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
            contenido.addWidget(pregunta)
            estado = QLabel("Pendiente")
            estado.setObjectName("goalStatus")
            estado.setProperty("estado", "pendiente")
            estado.setAttribute(Qt.WidgetAttribute.WA_TransparentForMouseEvents)
            contenido.addWidget(estado, 0, Qt.AlignmentFlag.AlignLeft)
            self.lista_objetivos.setItemWidget(item, tarjeta)
        self.paginas.setCurrentIndex(2)
        self.marcar_menu(None)
        self.lista_objetivos.setCurrentRow(0)

    def actualizar_premisas(self, premisas):
        for widget in self.tarjetas_premisas:
            self.rejilla_premisas.removeWidget(widget)
            widget.deleteLater()
        self.tarjetas_premisas.clear()
        for numero, premisa in enumerate(premisas, 1):
            etiqueta = QLabel(f"P{numero}  {formula(premisa)}")
            etiqueta.setProperty("premiseChip", True)
            etiqueta.setTextFormat(Qt.TextFormat.PlainText)
            etiqueta.setWordWrap(True)
            etiqueta.setTextInteractionFlags(Qt.TextInteractionFlag.TextSelectableByMouse)
            self.tarjetas_premisas.append(etiqueta)
        self.organizar_premisas()

    def organizar_premisas(self):
        columnas = 4 if self.width() >= 1000 else 2 if self.width() >= 680 else 1
        for indice, widget in enumerate(self.tarjetas_premisas):
            self.rejilla_premisas.addWidget(widget, indice // columnas, indice % columnas)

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
                estado = respuesta.get("estado", "resultados disponibles")
                etiquetas = {"deducida": "Se deduce", "negacion_deducida": "Se deduce la negación",
                             "indeterminada": "Indeterminado", "inconsistente": "Inconsistente",
                             "posible": "Posible", "imposible": "Imposible"}
                tarjeta = self.lista_objetivos.itemWidget(self.lista_objetivos.item(indice))
                if tarjeta is not None:
                    etiqueta = tarjeta.findChild(QLabel, "goalStatus")
                    if etiqueta is not None:
                        etiqueta.setText(etiquetas.get(estado, estado.capitalize()))
                        etiqueta.setProperty("estado", estado)
                        etiqueta.style().unpolish(etiqueta)
                        etiqueta.style().polish(etiqueta)
                if self.lista_objetivos.currentRow() == indice:
                    self.mostrar_estado(respuesta)
        self.llamar({"accion": "analizar", "caso": self.caso, "indice": indice}, recibido)

    def mostrar_estado(self, respuesta):
        etiquetas = {"deducida": "✓  Se deduce de las premisas", "negacion_deducida": "✕  Se deduce la negación",
                     "indeterminada": "◌  La información no permite decidir", "inconsistente": "⚠  Premisas inconsistentes",
                     "posible": "✓  Es posible", "imposible": "✕  No es posible"}
        if respuesta["tipo"] == "busqueda":
            self.resultado.setText("\n".join(x["nombre"] + ": " + etiquetas.get(x["estado"], x["estado"]) for x in respuesta["individuos"]))
            self.resultado.setProperty("estado", "busqueda")
        else:
            self.resultado.setText(etiquetas.get(respuesta["estado"], respuesta["estado"]))
            self.resultado.setProperty("estado", respuesta["estado"])
        self.resultado.style().unpolish(self.resultado)
        self.resultado.style().polish(self.resultado)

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
        if self.nombre_guardado:
            self.llamar({"accion": "actualizar", "caso": self.caso, "nombre": self.nombre_guardado},
                        lambda ruta: QMessageBox.information(self, "Caso guardado", f"Actualizado en {ruta}"))
            return
        nombre, aceptado = QInputDialog.getText(self, "Guardar caso", "Nombre del archivo (sin extensión):")
        if aceptado and nombre:
            def guardado(ruta):
                self.nombre_guardado = nombre
                QMessageBox.information(self, "Caso guardado", f"Guardado en {ruta}")
            self.llamar({"accion": "guardar", "caso": self.caso, "nombre": nombre},
                        guardado)


ESTILO = """
QMainWindow, QWidget { background: #f5eddf; color: #36271f; font-family: 'DejaVu Sans'; font-size: 13px; }
#sidebar { background: #4c3428; border-bottom: 2px solid #c99a4d; }
#sidebar QLabel { background: transparent; }
#sidebar #brandSeal { background: #5b4134; border: 1px solid #c99a4d; border-radius: 7px; }
#brand { color: #fff6e7; font-family: 'DejaVu Serif'; font-size: 19px; font-weight: 700; }
#brandCaption { color: #d6b999; font-size: 8px; font-weight: 600; }
#sidebarHint { color: #d2b99e; font-size: 10px; font-weight: 600; }
QLabel[heading="true"] { font-family: 'DejaVu Serif'; font-size: 25px; font-weight: 700; color: #36271f; }
QLabel[subheading="true"] { font-family: 'DejaVu Serif'; font-size: 18px; font-weight: 700; }
QLabel[muted="true"] { color: #6a5b54; }
QLabel[fieldLabel="true"] { font-weight: 600; margin-top: 8px; }
QLabel[result="true"] { background: transparent; color: #6a5b54; padding: 4px 0; font-weight: 600; }
QLabel[result="true"][estado="deducida"], QLabel[result="true"][estado="posible"] { color: #2d6a3f; }
QLabel[result="true"][estado="negacion_deducida"], QLabel[result="true"][estado="imposible"], QLabel[result="true"][estado="inconsistente"] { color: #9b3434; }
QLabel[result="true"][estado="indeterminada"] { color: #835400; }
QLabel[eyebrow="true"] { color: #6a5b54; font-size: 10px; font-weight: 700; }
QFrame[card="true"] { background: #fffaf1; border: 1px solid #d6c3b9; border-radius: 12px; }
QFrame[card="true"] QLabel { background: transparent; }
QFrame[card="true"] QLabel[result="true"] { background: transparent; }
QPushButton { background: #8b5738; color: white; padding: 11px 16px; border: 0; border-radius: 7px; font-weight: 600; }
QPushButton:hover { background: #a16b46; }
QPushButton[secondary="true"] { background: #e9e2d4; color: #4c3428; }
QPushButton[nav="true"] { text-align: left; background: transparent; color: #fffaf1; padding: 10px 22px; font-size: 13px; font-weight: 600; border: 1px solid transparent; border-bottom: 0; border-top-left-radius: 9px; border-top-right-radius: 9px; border-bottom-left-radius: 0; border-bottom-right-radius: 0; }
QPushButton[nav="true"]:hover { background: #674938; color: #fff8ed; }
QPushButton[nav="true"][active="true"] { background: #f5eddf; color: #36271f; border: 1px solid #c99a4d; border-bottom: 0; font-weight: 700; }
QListWidget, QTextEdit, QLineEdit { background: #fffaf1; border: 1px solid #d6c3b9; border-radius: 8px; padding: 9px; }
QTextEdit[formula="true"] { font-family: 'DejaVu Sans Mono'; }
QListWidget::item { padding: 13px 8px; border-radius: 5px; }
QListWidget::item:selected { background: #f2e4cc; color: #573721; }
QScrollArea { border: none; }
#editorContent, #resultsContent { background: #f5eddf; }
#editorContent QTextEdit, #editorContent QLineEdit { background: #f8f0e2; border: 1px solid #84746c; }
QPushButton[link="true"] { background: transparent; color: #8b5738; padding: 0; font-size: 11px; }
QPushButton[outline="true"] { background: #fffaf1; color: #36271f; border: 1px solid #84746c; }
QPushButton[outline="true"]:hover { background: #f8f0e2; }
#resultsContent QFrame[card="true"] QLabel[premiseChip="true"] { background: #f8f0e2; border: 1px solid #d6c3b9; border-radius: 5px; padding: 6px 8px; font-family: 'DejaVu Sans Mono'; font-size: 11px; }
#goalList { background: transparent; border: none; padding: 0; }
#goalList::item { background: #fffaf1; border: 1px solid #d6c3b9; border-radius: 8px; padding: 14px; margin-bottom: 8px; }
#goalList::item:selected { background: #fffaf1; border: 2px solid #c99a4d; color: #36271f; }
#goalList QWidget[goalCard="true"] { background: transparent; }
#goalList QLabel[goalFormula="true"] { background: transparent; font-family: 'DejaVu Sans Mono'; font-size: 11px; }
#goalStatus { background: #e9e2d4; color: #6a5b54; border-radius: 5px; padding: 3px 7px; font-size: 10px; font-weight: 700; }
#goalStatus[estado="deducida"], #goalStatus[estado="posible"] { background: #b0f2bb; color: #00210c; }
#goalStatus[estado="negacion_deducida"], #goalStatus[estado="imposible"], #goalStatus[estado="inconsistente"] { background: #ffdad5; color: #410002; }
#goalStatus[estado="indeterminada"] { background: #ffddb5; color: #2a1800; }
#resultsContent QTextEdit[formula="true"] { background: #f8f0e2; }
QScrollBar:vertical { border: 0; background: transparent; width: 10px; margin: 2px; }
QScrollBar::handle:vertical { background: #cbb7a5; min-height: 28px; border-radius: 4px; }
QScrollBar::handle:vertical:hover { background: #a78b72; }
QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical { height: 0; }
QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical { background: transparent; }
#library { background: #f5eddf; }
#library QLabel { background: transparent; color: #3b2b22; }
#library QLabel[heading="true"] { font-family: 'DejaVu Serif'; font-size: 25px; font-weight: 700; }
#library QLabel[subheading="true"] { font-family: 'DejaVu Serif'; font-size: 18px; font-weight: 700; }
#library QLabel[muted="true"] { color: #826e5c; }
#library QFrame[card="true"] { background: #fffaf1; border: 1px solid #e6d9c7; border-radius: 12px; }
#library QListWidget, #library QTextEdit { background: #fffaf1; color: #3b2b22; border: 1px solid #e6d9c7; }
#library QPushButton { background: #8b5738; color: #fffaf1; }
#library QPushButton:hover { background: #a16b46; }
#library QLabel[eyebrow="true"] { color: #8b5738; font-size: 10px; font-weight: 700; letter-spacing: 1px; }
#library QLabel[sectionTitle="true"] { font-weight: 700; color: #36271f; }
#library QLabel[badge="true"] { background: #e9e2d4; color: #6a5b54; border-radius: 12px; padding: 5px 10px; font-size: 11px; }
#library QPushButton[filter="true"] { background: #e9e2d4; color: #6a5b54; padding: 6px 14px; font-size: 11px; }
#library QPushButton[filter="true"][active="true"] { background: #fffaf1; color: #36271f; border: 1px solid #d6c3b9; }
#library QPushButton[outline="true"] { background: #fffaf1; color: #36271f; border: 1px solid #84746c; }
#library QPushButton[outline="true"]:hover { background: #f8f0e2; }
#library QPushButton[caseCard="true"] { background: #fffaf1; border: 1px solid #d6c3b9; border-radius: 10px; text-align: left; }
#library QPushButton[caseCard="true"]:hover { border: 1px solid #c99a4d; background: #f8f0e2; }
#library QPushButton[caseCard="true"][selected="true"] { border: 2px solid #c99a4d; background: #fffaf1; }
#library QPushButton[caseCard="true"] QLabel { background: transparent; border: none; }
#library QLabel[caseCode="true"] { color: #6a5b54; font-family: 'DejaVu Sans Mono'; font-size: 10px; }
#library QPushButton[caseCard="true"] QLabel[caseBadge="true"] { background: #f5e9d9; border-radius: 5px; padding: 4px 8px; color: #765338; font-size: 10px; font-weight: 700; }
#library QLabel[caseTitle="true"] { color: #36271f; font-size: 13px; font-weight: 700; }
#library QLabel[caseDescription="true"] { color: #6a5b54; font-size: 12px; }
#library QLabel[caseCount="true"] { color: #8b5738; font-size: 10px; font-weight: 700; }
#library QFrame[formulaRows="true"] { background: #f8f0e2; border: 1px solid #d6c3b9; border-radius: 6px; }
#library QFrame[formulaRow="true"] { background: transparent; border: none; border-bottom: 1px solid #e6d9c7; border-radius: 0; }
#library QLabel[formulaText="true"] { font-family: 'DejaVu Sans Mono'; font-size: 12px; color: #36271f; }
"""


def main():
    app = QApplication(sys.argv)
    app.setStyleSheet(ESTILO)
    ventana = Ventana()
    ventana.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
