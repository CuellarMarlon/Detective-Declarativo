.PHONY: run test

PYTHON ?= python3

# Ejecutar desde la raíz del proyecto para que Haskell encuentre el caso.
run:
	@$(MAKE) --no-print-directory .build/servicio
	@$(PYTHON) escritorio/app.py

.build/servicio: $(wildcard haskell/*.hs)
	@mkdir -p .build
	@ghc -v0 -threaded -ihaskell -outputdir .build -main-is Servicio haskell/Servicio.hs -o $@

test: .build/servicio
	swipl -q -s tests/logica_proposicional_tests.pl -g run_tests -t halt
	swipl -q -s tests/logica_predicados_tests.pl -g run_tests -t halt
	swipl -q -s tests/demostrador_proposicional_tests.pl -g run_tests -t halt
	swipl -q -s tests/resolucion_finita_tests.pl -g run_tests -t halt
	$(PYTHON) tests/test_servicio.py
	QT_QPA_PLATFORM=offscreen $(PYTHON) tests/test_app_grafica.py
	runghc -ihaskell tests/ParserFormulaTest.hs
	runghc -ihaskell tests/ValidarContextoTest.hs
	runghc -ihaskell tests/ValidarFormulaTest.hs
	runghc -ihaskell tests/ObjetivoTest.hs
	runghc -ihaskell tests/CasoTest.hs
	runghc -ihaskell tests/CasoJSONTest.hs
	runghc -ihaskell tests/PrologBridgeTest.hs
