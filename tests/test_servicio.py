"""Contrato de comunicación entre la interfaz gráfica y el motor Haskell."""

import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

RAIZ = Path(__file__).resolve().parent.parent


class ServicioTest(unittest.TestCase):
    def setUp(self):
        self.temporal = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporal.cleanup)

    def solicitar(self, peticion):
        resultado = subprocess.run(
            [str(RAIZ / ".build/servicio")],
            input=json.dumps(peticion, ensure_ascii=False),
            capture_output=True, text=True, encoding="utf-8", cwd=RAIZ,
            env={**os.environ, "DETECTIVE_CASES_DIR": self.temporal.name},
            timeout=45, check=True,
        )
        return json.loads(resultado.stdout)

    def test_caso_propio_se_valida_resuelve_guarda_y_abre(self):
        creado = self.solicitar({
            "accion": "crear", "titulo": "La llave", "proposiciones": ["A", "B"],
            "individuos": [], "categorias": "", "predicados": "",
            "premisas": ["B implica A", "no A"], "objetivos": ["demostrar: no B"],
        })
        self.assertEqual(creado["ok"], 1, creado)
        caso = creado["dato"]
        analisis = self.solicitar({"accion": "analizar", "caso": caso, "indice": 0})
        self.assertEqual(analisis["dato"]["estado"], "deducida")
        explicacion = self.solicitar({"accion": "explicar", "caso": caso, "indice": 0})
        self.assertEqual(explicacion["ok"], 1)
        self.assertTrue(any("RI7" in linea for linea in explicacion["dato"]))
        self.assertEqual(self.solicitar({"accion": "guardar", "caso": caso, "nombre": "llave"})["ok"], 1)
        self.assertEqual(self.solicitar({"accion": "listar"})["dato"], ["llave"])
        self.assertEqual(self.solicitar({"accion": "abrir", "nombre": "llave"})["dato"], caso)

        editado = dict(caso)
        editado["titulo"] = "La llave perdida"
        self.assertEqual(self.solicitar({"accion": "actualizar", "caso": editado, "nombre": "llave"})["ok"], 1)
        self.assertEqual(self.solicitar({"accion": "abrir", "nombre": "llave"})["dato"]["titulo"], "La llave perdida")
        self.assertEqual(self.solicitar({"accion": "actualizar", "caso": editado, "nombre": "no_existe"})["ok"], 0)
        invalido = dict(editado)
        invalido["objetivos"] = []
        self.assertEqual(self.solicitar({"accion": "actualizar", "caso": invalido, "nombre": "llave"})["ok"], 0)
        self.assertEqual(self.solicitar({"accion": "abrir", "nombre": "llave"})["dato"], editado)
        catalogo = self.solicitar({"accion": "catalogo"})["dato"]
        self.assertEqual(len(catalogo["casos"]), 8)
        self.assertEqual(catalogo["casos"][-1]["nombre"], "llave")
        self.assertEqual(catalogo["casos"][-1]["titulo"], "La llave perdida")

    def test_errores_y_ejemplos(self):
        self.assertEqual(len(self.solicitar({"accion": "ejemplos"})["dato"]), 7)
        self.assertEqual(self.solicitar({"accion": "inexistente"})["ok"], 0)
        creado = self.solicitar({
            "accion": "crear", "titulo": "Caso", "proposiciones": [], "individuos": [],
            "categorias": "", "predicados": "", "premisas": ["A"], "objetivos": ["demostrar: A"],
        })
        self.assertEqual(creado["ok"], 0)
        self.assertIn("no esta declarada", creado["error"])


if __name__ == "__main__":
    unittest.main()
