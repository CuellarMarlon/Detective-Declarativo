"""Comprueba el recorrido entre el menú de Haskell y el prototipo Prolog."""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path


class InterfazCasosTest(unittest.TestCase):
    def test_caso_proposicional_y_salida(self):
        raiz = Path(__file__).resolve().parent.parent
        resultado = subprocess.run(
            ["runghc", "-ihaskell", "haskell/Main.hs"],
            input="1\n0\n",
            text=True,
            capture_output=True,
            cwd=raiz,
            timeout=60,
            check=True,
        )
        self.assertIn("Sospechosos A y B", resultado.stdout)
        self.assertIn("La conclusión se deduce de las premisas.", resultado.stdout)
        self.assertIn("Demostración formal encontrada", resultado.stdout)
        self.assertIn("RI7 — Modus tollens", resultado.stdout)
        self.assertIn("Prueba de: no B", resultado.stdout)
        self.assertIn("No, la situación no es posible", resultado.stdout)
        self.assertIn("Hasta pronto.", resultado.stdout)

    def test_caso_de_predicados(self):
        raiz = Path(__file__).resolve().parent.parent
        resultado = subprocess.run(
            ["runghc", "-ihaskell", "haskell/Main.hs"],
            input="2\n0\n",
            text=True,
            capture_output=True,
            cwd=raiz,
            timeout=60,
            check=True,
        )
        self.assertIn("Personas culpables", resultado.stdout)
        self.assertIn("Buscar y en persona: culpable(y)", resultado.stdout)
        self.assertIn("ana: La conclusión se deduce", resultado.stdout)
        self.assertIn("bruno: Las premisas no determinan", resultado.stdout)
        self.assertIn("RI14 — Instanciacion universal", resultado.stdout)
        self.assertIn("RI1 — Modus ponens", resultado.stdout)
        self.assertIn("MODELO_POSITIVO", resultado.stdout)
        self.assertIn("MODELO_NEGATIVO", resultado.stdout)
        self.assertIn("RI14 — Instanciacion universal", resultado.stdout)
        self.assertIn("RI1 — Modus ponens", resultado.stdout)

    def test_creacion_de_caso_proposicional(self):
        raiz = Path(__file__).resolve().parent.parent
        entrada = "3\nCaso escrito por usuario\nA,B\n\n\n\nB implica A\nno A\n\ndemostrar: no B\n\n0\n"
        resultado = subprocess.run(
            ["runghc", "-ihaskell", "haskell/Main.hs"],
            input=entrada,
            text=True,
            capture_output=True,
            cwd=raiz,
            timeout=60,
            check=True,
        )
        self.assertIn("Título: Caso escrito por usuario", resultado.stdout)
        self.assertIn("B implica A", resultado.stdout)
        self.assertIn("La conclusión se deduce de las premisas.", resultado.stdout)
        self.assertNotIn("No se pudo crear el caso", resultado.stdout)

    def test_caso_inconsistente_muestra_premisas_en_conflicto(self):
        raiz = Path(__file__).resolve().parent.parent
        entrada = "3\nDeclaraciones incompatibles\nA\n\n\n\nA\nno A\n\ndemostrar: A\n\nS\n"
        resultado = subprocess.run(
            ["runghc", "-ihaskell", "haskell/Main.hs"],
            input=entrada,
            text=True,
            capture_output=True,
            cwd=raiz,
            timeout=60,
            check=True,
        )
        self.assertIn("Las premisas son inconsistentes.", resultado.stdout)
        self.assertIn("Premisas que ya bastan para producir la contradicción", resultado.stdout)
        self.assertIn("Premisa 1: A", resultado.stdout)
        self.assertIn("Premisa 2: no A", resultado.stdout)

    def test_guardar_y_abrir_caso_json(self):
        raiz = Path(__file__).resolve().parent.parent
        with tempfile.TemporaryDirectory() as directorio_casos:
            entorno = os.environ.copy()
            entorno["DETECTIVE_CASES_DIR"] = directorio_casos
            crear = subprocess.run(
                ["runghc", "-ihaskell", "haskell/Main.hs"],
                input=("3\nCaso persistente\nA,B\n\n\n\nB implica A\nno A\n\n"
                       "demostrar: no B\n\ns\ns\ncaso_prueba\nM\n0\n"),
                text=True,
                capture_output=True,
                cwd=raiz,
                env=entorno,
                timeout=60,
                check=True,
            )
            ruta = Path(directorio_casos) / "caso_prueba.json"
            self.assertTrue(ruta.is_file())
            with ruta.open(encoding="utf-8") as archivo:
                guardado = json.load(archivo)
            self.assertEqual(guardado["titulo"], "Caso persistente")
            self.assertEqual(len(guardado["premisas"]), 2)

            abrir = subprocess.run(
                ["runghc", "-ihaskell", "haskell/Main.hs"],
                input="4\ncaso_prueba\nM\n0\n",
                text=True,
                capture_output=True,
                cwd=raiz,
                env=entorno,
                timeout=60,
                check=True,
            )
            self.assertIn("Caso persistente", abrir.stdout)
            self.assertIn("La conclusión se deduce de las premisas.", abrir.stdout)


if __name__ == "__main__":
    unittest.main()
