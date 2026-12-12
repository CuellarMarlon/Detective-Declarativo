"""Recorre la ventana con Qt fuera de pantalla y el motor real."""

import json
import os
from pathlib import Path
import sys
import subprocess
import tempfile
import time
import unittest
from unittest.mock import patch

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "escritorio"))

try:
    from PySide6.QtCore import Qt
    from PySide6.QtGui import QPixmap
    from PySide6.QtWidgets import QApplication, QInputDialog, QMessageBox
    from app import IMAGENES, Ventana
    DISPONIBLE = True
except ImportError:
    DISPONIBLE = False


@unittest.skipUnless(DISPONIBLE, "PySide6 no está instalado")
class VentanaTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QApplication.instance() or QApplication([])

    def setUp(self):
        self.temporal = tempfile.TemporaryDirectory()
        self.anterior = os.environ.get("DETECTIVE_CASES_DIR")
        os.environ["DETECTIVE_CASES_DIR"] = self.temporal.name
        self.ventana = Ventana()
        self.ventana.show()
        self.esperar()

    def tearDown(self):
        self.esperar()
        self.ventana.close()
        self.app.processEvents()
        if self.anterior is None:
            os.environ.pop("DETECTIVE_CASES_DIR", None)
        else:
            os.environ["DETECTIVE_CASES_DIR"] = self.anterior
        self.temporal.cleanup()

    def esperar(self):
        limite = time.monotonic() + 20
        while time.monotonic() < limite:
            self.app.processEvents()
            if not self.ventana.ocupada and not any(h.isRunning() for h, _ in self.ventana.hilos):
                self.app.processEvents()
                return
            time.sleep(0.01)
        self.fail("La ventana no terminó de procesar la solicitud")

    def test_ejemplo_y_explicacion(self):
        self.assertEqual(self.ventana.lista.count(), 7)
        self.ventana.analizar_seleccion()
        self.esperar()
        self.assertIn("Se deduce", self.ventana.resultado.text())
        tarjeta = self.ventana.lista_objetivos.itemWidget(self.ventana.lista_objetivos.item(0))
        estado = tarjeta.findChild(type(self.ventana.resultado), "goalStatus")
        self.assertEqual(estado.text(), "Se deduce")
        self.assertEqual(estado.property("estado"), "deducida")
        self.assertGreaterEqual(self.ventana.lista_objetivos.item(0).sizeHint().height(), 80)
        self.assertFalse(self.ventana.botones_menu["Biblioteca"].property("active"))
        self.assertFalse(self.ventana.botones_menu["Crear un caso"].property("active"))
        self.ventana.explicar()
        self.esperar()
        self.assertIn("RI7", self.ventana.explicacion.toPlainText())

    def test_cabecera_permanece_al_cambiar_de_pantalla(self):
        barra = self.ventana.barra
        self.assertTrue(barra.isVisible())
        self.assertTrue(self.ventana.botones_menu["Biblioteca"].property("active"))
        for boton in self.ventana.botones_menu.values():
            self.assertFalse(boton.icon().isNull())

        self.ventana.editor_nuevo()
        self.assertIs(self.ventana.barra, barra)
        self.assertTrue(barra.isVisible())
        self.assertTrue(self.ventana.botones_menu["Crear un caso"].property("active"))
        self.assertTrue(self.ventana.scroll_editor.isVisible())
        self.assertGreater(self.ventana.scroll_editor.verticalScrollBar().maximum(), 0)

        self.ventana.biblioteca()
        self.ventana.analizar_seleccion()
        self.esperar()
        self.assertIs(self.ventana.barra, barra)
        self.assertTrue(barra.isVisible())

        self.assertNotIn("Mis casos", self.ventana.botones_menu)

    def test_biblioteca_muestra_vista_previa_y_se_adapta_al_tamano(self):
        self.ventana.resize(1176, 735)
        self.app.processEvents()
        self.assertEqual(self.ventana.columnas_casos, 3)
        self.assertGreater(self.ventana.scroll_biblioteca.verticalScrollBar().maximum(), 0)
        self.ventana.tarjetas[3].click()
        self.assertIn("Holmes y Watson", self.ventana.preview_titulo.text())
        self.assertIn("premisa", self.ventana.preview_contexto.text())
        self.assertEqual(self.ventana.abrir_ejemplo.text(), "Abrir y analizar")
        self.assertTrue(self.ventana.abrir_ejemplo.property("primaryAction"))
        self.assertTrue(self.ventana.tarjetas[3].property("selected"))
        self.assertFalse(self.ventana.tarjetas[0].property("selected"))
        self.ventana.scroll_biblioteca.verticalScrollBar().setValue(
            self.ventana.scroll_biblioteca.verticalScrollBar().maximum())
        self.app.processEvents()
        self.assertTrue(self.ventana.barra.isVisible())

        self.ventana.resize(800, 735)
        self.app.processEvents()
        self.assertEqual(self.ventana.columnas_casos, 2)
        self.ventana.aplicar_filtro("guardado")
        self.assertEqual(self.ventana.lista.count(), 0)
        self.assertTrue(self.ventana.mensaje_vacio.isVisible())
        self.assertFalse(self.ventana.panel_preview.isVisible())

    def test_interfaz_reorganiza_paneles_en_ventanas_pequenas(self):
        self.ventana.resize(800, 735)
        self.app.processEvents()
        self.assertEqual(self.ventana.columnas_vocabulario, 2)
        self.assertEqual(self.ventana.separador_resultados.orientation(), Qt.Orientation.Vertical)

        self.ventana.resize(700, 735)
        self.app.processEvents()
        self.assertEqual(self.ventana.columnas_vocabulario, 1)
        self.assertEqual(self.ventana.barra.minimumHeight(), 132)
        self.assertEqual(self.ventana.separador_resultados.orientation(), Qt.Orientation.Vertical)

        self.ventana.resize(1176, 735)
        self.app.processEvents()
        self.assertEqual(self.ventana.columnas_vocabulario, 2)
        self.assertEqual(self.ventana.separador_resultados.orientation(), Qt.Orientation.Horizontal)

    def test_imagenes_del_diseno_se_pueden_cargar(self):
        for nombre in ["escritorio.jpeg", "carpetas.jpeg", "reloj.jpeg"]:
            with self.subTest(imagen=nombre):
                self.assertFalse(QPixmap(str(IMAGENES / nombre)).isNull())

    def test_crear_guardar_y_abrir_caso(self):
        self.ventana.editor_nuevo()
        self.ventana.campos["titulo"].setText("Caso de prueba")
        self.ventana.campos["proposiciones"].setPlainText("A\nB")
        self.ventana.campos["premisas"].setPlainText("B implica A\nno A")
        self.ventana.campos["objetivos"].setPlainText("demostrar: no B")
        self.ventana.crear_caso()
        self.esperar()
        self.assertIn("Se deduce", self.ventana.resultado.text())
        with patch.object(QInputDialog, "getText", return_value=("mi_caso", True)), \
             patch.object(QMessageBox, "information"):
            self.ventana.guardar()
            self.esperar()
        self.assertTrue((Path(self.temporal.name) / "mi_caso.json").exists())
        self.ventana.biblioteca()
        self.esperar()
        self.ventana.aplicar_filtro("guardado")
        self.ventana.analizar_seleccion()
        self.esperar()
        self.assertEqual(self.ventana.titulo_caso.text(), "Caso de prueba")
        self.assertIn("Se deduce", self.ventana.resultado.text())

    def test_editar_caso_guardado_y_verlo_actualizado_en_biblioteca(self):
        self.ventana.abrir_editor(self.ventana.ejemplos[0]["caso"])
        self.ventana.campos["titulo"].setText("Copia de prueba")
        self.ventana.crear_caso()
        self.esperar()
        with patch.object(QInputDialog, "getText", return_value=("copia", True)), \
             patch.object(QMessageBox, "information"):
            self.ventana.guardar()
            self.esperar()
        self.ventana.biblioteca()
        self.esperar()
        self.ventana.aplicar_filtro("guardado")
        self.assertEqual(self.ventana.lista.count(), 1)
        self.ventana.editar_seleccion()
        self.ventana.campos["titulo"].setText("Copia actualizada")
        self.ventana.campos["objetivos"].append("posibilidad: A")
        self.ventana.crear_caso()
        self.esperar()
        self.assertEqual(self.ventana.titulo_caso.text(), "Copia actualizada")
        self.assertEqual(self.ventana.lista_objetivos.count(), 3)
        self.ventana.biblioteca()
        self.esperar()
        self.ventana.aplicar_filtro("guardado")
        self.assertIn("Copia actualizada", self.ventana.lista.item(0).text())

    def test_todos_los_ejemplos_pueden_reabrirse_en_el_editor(self):
        for entrada in self.ventana.ejemplos:
            with self.subTest(caso=entrada["titulo"]):
                original = entrada["caso"]
                self.ventana.abrir_editor(original)
                campos = self.ventana.campos
                lineas = lambda clave: [s.strip() for s in campos[clave].toPlainText().splitlines() if s.strip()]
                solicitud = {
                    "accion": "crear", "titulo": campos["titulo"].text(),
                    "proposiciones": lineas("proposiciones"), "individuos": lineas("individuos"),
                    "categorias": ";".join(lineas("categorias")),
                    "predicados": ",".join(lineas("predicados")),
                    "premisas": lineas("premisas"), "objetivos": lineas("objetivos"),
                }
                proceso = subprocess.run([str(RAIZ / ".build/servicio")], cwd=RAIZ,
                    input=json.dumps(solicitud, ensure_ascii=False), capture_output=True,
                    text=True, encoding="utf-8", check=True, timeout=10)
                respuesta = json.loads(proceso.stdout)
                self.assertEqual(respuesta.get("ok"), 1, respuesta)
                self.assertEqual(respuesta["dato"], original)

    def test_error_de_validacion_conserva_el_editor(self):
        self.ventana.editor_nuevo()
        self.ventana.campos["titulo"].setText("Caso con error")
        self.ventana.campos["premisas"].setPlainText("A")
        self.ventana.campos["objetivos"].setPlainText("demostrar: A")
        with patch.object(QMessageBox, "warning") as aviso:
            self.ventana.crear_caso()
            self.esperar()
        aviso.assert_called_once()
        self.assertEqual(self.ventana.paginas.currentIndex(), 1)
        self.assertEqual(self.ventana.campos["titulo"].text(), "Caso con error")
        self.assertEqual(self.ventana.campos["premisas"].toPlainText(), "A")


if __name__ == "__main__":
    unittest.main()
