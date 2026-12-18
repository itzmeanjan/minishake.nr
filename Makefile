.DEFAULT_GOAL := help

EXAMPLES := minishake128_64_bytes minishake128_128_bytes minishake256_64_bytes minishake256_128_bytes
HINT_CHECK_DISTANCE := 100000
NARGO_FLAGS := --deny-warnings --brillig-constraints-check-max-ancestor-distance $(HINT_CHECK_DISTANCE)

.PHONY: help
help: ## Shows the help menu
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

.PHONY: test
test: ## Runs the library tests
	nargo test --package minishake

.PHONY: test-kats
test-kats: ## Runs the known answer tests
	nargo test --package known_answer_tests

.PHONY: example-inputs
example-inputs: ## Generates the example inputs with the reference implementation
	python3 reference/generate_example_inputs.py

.PHONY: kats
kats: ## Generates the known answer test files and their Noir tests with the reference implementation
	python3 reference/generate_kats.py
	python3 reference/generate_noir_kat_tests.py
	nargo fmt --package known_answer_tests

.PHONY: examples
examples: ## Runs each example with its known answer
	@for example in $(EXAMPLES); do nargo execute $(NARGO_FLAGS) --package $$example || exit 1; done

.PHONY: bench
bench: ## Shows the R1CS constraints and witnesses of each example
	@printf '%-24s %12s %12s\n' example constraints witnesses
	@for example in $(EXAMPLES); do \
		log=$$(nargo compile $(NARGO_FLAGS) --package $$example 2>&1) || { echo "$$log"; exit 1; }; \
		stats=$$(provekit-cli circuit-stats target/$$example.json 2>&1) || { echo "$$stats"; exit 1; }; \
		constraints=$$(echo "$$stats" | awk '/^TOTAL CONSTRAINTS:/ { print $$3 }'); \
		witnesses=$$(echo "$$stats" | awk '/^TOTAL WITNESSES:/ { print $$3 }'); \
		printf '%-24s %12s %12s\n' $$example $$constraints $$witnesses; \
	done

.PHONY: lint
lint: ## Lints the source code
	nargo check --workspace --deny-warnings

.PHONY: format
format: ## Formats the source code
	nargo fmt --workspace

.PHONY: format-check
format-check: ## Checks the source format
	nargo fmt --check --workspace

.PHONY: clean
clean: ## Removes the build artifacts
	rm -rf target
