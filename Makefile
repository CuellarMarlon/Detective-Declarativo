.PHONY: run test

# Ejecutar desde la raíz del proyecto para que Haskell encuentre el caso.
run:
	runghc -ihaskell haskell/Main.hs

test:
	swipl -q -s tests/prototipo_tests.pl -g run_tests -t halt
	swipl -q -s tests/logica_proposicional_tests.pl -g run_tests -t halt
	swipl -q -s tests/logica_predicados_tests.pl -g run_tests -t halt
	swipl -q -s tests/demostrador_proposicional_tests.pl -g run_tests -t halt
	swipl -q -s tests/resolucion_finita_tests.pl -g run_tests -t halt
	python3 tests/test_interfaz.py
	runghc -ihaskell tests/ParserFormulaTest.hs
	runghc -ihaskell tests/ValidarContextoTest.hs
	runghc -ihaskell tests/ValidarFormulaTest.hs
	runghc -ihaskell tests/ObjetivoTest.hs
	runghc -ihaskell tests/CasoTest.hs
	runghc -ihaskell tests/CasoJSONTest.hs
	runghc -ihaskell tests/PrologBridgeTest.hs
