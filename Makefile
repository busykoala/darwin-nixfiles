# Makefile for Nix management with flakes

.DEFAULT_GOAL := help
.PHONY: help rebuild update check clean littlesnitch-rules

LITTLESNITCH_NIX_RULES ?= /etc/profiles/per-user/$(USER)/bin/littlesnitch-nix-rules
LITTLESNITCH_CLI ?= /Applications/Little Snitch.app/Contents/Components/littlesnitch
BREW ?= /opt/homebrew/bin/brew

help: ## Show this help
	@grep -hE '^[a-z-]+:.*##' $(MAKEFILE_LIST) \
		| sed 's/:.*## /|/' \
		| awk -F'|' '{ printf "  make %-20s %s\n", $$1, $$2 }'

rebuild: ## Switch this host
	@echo "🔄 Rebuilding system configuration..."
	@sudo -H darwin-rebuild switch --flake .#$(shell hostname -s)

update: ## Update flake inputs and Homebrew, then rebuild
	@echo "⬆️  Updating flake inputs..."
	@nix flake update
	@if [ -x "$(BREW)" ]; then \
		echo "🍺 Updating Homebrew..."; \
		"$(BREW)" update; \
	fi
	@$(MAKE) --no-print-directory rebuild

check: ## Format, lint, then dry-run build every host
	@echo "🧽 Formatting Nix sources..."
	nix fmt .
	@# Convenience only, and not present on a CI runner. The flake's lint check
	@# below runs `statix check` hermetically, so CI still gates on it.
	@if command -v statix >/dev/null 2>&1; then \
		statix fix .; \
	else \
		echo "statix not on PATH; the flake lint check verifies it"; \
	fi
	nix flake check --show-trace --keep-going
	@set -e; \
	for host in $$(nix eval .#darwinConfigurations --apply 'c: builtins.concatStringsSep " " (builtins.attrNames c)' --raw); do \
		echo "dry-run build: $$host"; \
		nix build .#darwinConfigurations.$$host.system --dry-run; \
	done

clean: ## Collect Nix garbage older than 7d and prune Homebrew
	@echo "🧹 Running garbage collection..."
	@nix-collect-garbage --delete-older-than 7d
	@sudo -H nix-collect-garbage --delete-older-than 7d
	@if [ -x "$(BREW)" ]; then \
		echo "🍺 Removing superseded Homebrew versions and stale downloads..."; \
		"$(BREW)" cleanup; \
	fi

# darwin-rebuild already runs this on activation with the same flags. Invoke it
# directly only to repair the model without a full rebuild.
littlesnitch-rules: ## Repair Little Snitch rules for current Nix paths
	@if [ -x "$(LITTLESNITCH_NIX_RULES)" ] && [ -x "$(LITTLESNITCH_CLI)" ]; then \
		echo "Repairing Little Snitch rules for active Nix paths..."; \
		sudo env \
			HOME="$(HOME)" USER="$(USER)" SUDO_USER="$(USER)" \
			PATH="/etc/profiles/per-user/$(USER)/bin:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
			"$(LITTLESNITCH_NIX_RULES)" --apply --unresolved \
			--littlesnitch-cli "$(LITTLESNITCH_CLI)"; \
	else \
		echo "Little Snitch rule repair skipped; script or CLI not installed."; \
	fi
