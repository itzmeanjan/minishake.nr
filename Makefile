.DEFAULT_GOAL := help

EXAMPLES := minishake128_64_bytes minishake128_128_bytes minishake256_64_bytes minishake256_128_bytes
HINT_CHECK_DISTANCE := 100000
NARGO_FLAGS := --deny-warnings --brillig-constraints-check-max-ancestor-distance $(HINT_CHECK_DISTANCE)

.PHONY: help
help: ## Shows the help menu
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-26s\033[0m %s\n", $$1, $$2}'

.PHONY: test
test: ## Runs library tests
	nargo test --package minishake

.PHONY: test-kats
test-kats: ## Runs KATs
	nargo test --package known_answer_tests

.PHONY: generate-example-inputs
generate-example-inputs: ## Generates example inputs
	python3 reference/generate_example_inputs.py

.PHONY: generate-kats
generate-kats: ## Generates KATs
	python3 reference/generate_kats.py
	python3 reference/generate_noir_kat_tests.py
	nargo fmt --package known_answer_tests

.PHONY: run-examples
run-examples: ## Runs examples
	@for example in $(EXAMPLES); do nargo execute $(NARGO_FLAGS) --package $$example || exit 1; done

.PHONY: bench
bench: ## Shows constraint and witness counts
	@printf '%-24s %12s %12s\n' example constraints witnesses
	@for example in $(EXAMPLES); do \
		log=$$(nargo compile $(NARGO_FLAGS) --package $$example 2>&1) || { echo "$$log"; exit 1; }; \
		stats=$$(provekit-cli circuit-stats target/$$example.json 2>&1) || { echo "$$stats"; exit 1; }; \
		constraints=$$(echo "$$stats" | awk '/^TOTAL CONSTRAINTS:/ { print $$3 }'); \
		witnesses=$$(echo "$$stats" | awk '/^TOTAL WITNESSES:/ { print $$3 }'); \
		printf '%-24s %12s %12s\n' $$example $$constraints $$witnesses; \
	done

.PHONY: lint
lint: ## Lints code
	nargo check --workspace --deny-warnings

.PHONY: format
format: ## Formats code
	nargo fmt --workspace

.PHONY: check-format
check-format: ## Checks format
	nargo fmt --check --workspace

.PHONY: clean
clean: ## Removes build artifacts
	rm -rf target
