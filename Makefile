.DEFAULT_GOAL := help

.PHONY: help
help: ## Shows the help menu
	@grep -E '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

.PHONY: test
test: ## Runs the tests
	nargo test --workspace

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
