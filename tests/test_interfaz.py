"""Comprueba el recorrido entre el menú de Haskell y el prototipo Prolog."""

import subprocess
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


if __name__ == "__main__":
    unittest.main()
