"""Recorre la ventana con Qt fuera de pantalla y el motor real."""

import os
from pathlib import Path
import sys
import tempfile
import time
import unittest
from unittest.mock import patch

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "escritorio"))

try:
    from PySide6.QtWidgets import QApplication, QInputDialog, QMessageBox
    from app import Ventana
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
        self.ventana.explicar()
        self.esperar()
        self.assertIn("RI7", self.ventana.explicacion.toPlainText())

    def test_crear_guardar_y_abrir_caso(self):
        self.ventana.editor_nuevo()
        self.ventana.campos["titulo"].setText("Caso de prueba")
        self.ventana.campos["proposiciones"].setText("A,B")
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
        with patch.object(QInputDialog, "getItem", return_value=("mi_caso", True)):
            self.ventana.mis_casos()
            self.esperar()
        self.assertEqual(self.ventana.titulo_caso.text(), "Caso de prueba")
        self.assertIn("Se deduce", self.ventana.resultado.text())


if __name__ == "__main__":
    unittest.main()
