# samsho-demake — thin wrapper around the Nix flake.
# The flake is the source of truth; these targets are the obvious commands.

.PHONY: help build run shell clean

help: ## Show available targets
	@grep -E '^[a-z-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[1m%-8s\033[0m %s\n", $$1, $$2}'

build: ## Build the pinned Ikemen GO into ./result
	nix build .#engine

run: ## Assemble the runtime tree and launch the engine
	bash ./scripts/run.sh

shell: ## Enter the development shell (Go, SDL2, FFmpeg, engine)
	nix develop

clean: ## Remove ./result and the disposable runtime tree
	rm -rf result .run
