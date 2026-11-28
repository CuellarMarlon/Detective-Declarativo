"""Comprueba el recorrido entre el menú de Haskell y el prototipo Prolog."""

import subprocess
import unittest
from pathlib import Path


class InterfazPrototipoTest(unittest.TestCase):
    def test_consultas_y_salida(self):
        raiz = Path(__file__).resolve().parent.parent
        resultado = subprocess.run(
            ["runghc", "haskell/Main.hs"],
            input="1\n2\n3\n0\n",
            text=True,
            capture_output=True,
            cwd=raiz,
            timeout=60,
            check=True,
        )
        self.assertIn("ana", resultado.stdout)
        self.assertIn("clara declaro salir a las 2000", resultado.stdout)
        self.assertIn("ana tenia acceso", resultado.stdout)
        self.assertIn("Hasta pronto.", resultado.stdout)
        self.assertNotIn("No se pudo completar la consulta", resultado.stdout)


if __name__ == "__main__":
    unittest.main()
