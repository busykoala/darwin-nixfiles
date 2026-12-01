# Makefile for Nix management with flakes

.PHONY: help rebuild update clean deep-clean format check littlesnitch-rules littlesnitch-prune kill-tmux

LITTLESNITCH_NIX_RULES ?= /etc/profiles/per-user/$(USER)/bin/littlesnitch-nix-rules
LITTLESNITCH_CLI ?= /Applications/Little Snitch.app/Contents/Components/littlesnitch
BREW ?= /opt/homebrew/bin/brew

# Default target
help:
	@echo "Usage:"
	@echo "  make help          - Display this help message"
	@echo "  make rebuild       - Rebuild and switch to the new configuration"
	@echo "  make update        - Update flake inputs and rebuild"
	@echo "  make clean         - Run Nix garbage collection and Homebrew cleanup"
	@echo "  make deep-clean    - Run aggressive cleanup of stubborn store paths"
	@echo "  make format        - Rewrite sources: nix fmt + statix fix"
	@echo "  make check         - flake check, fmt/statix/deadnix checks, dry-run build every host"
	@echo "  make littlesnitch-rules - Repair Little Snitch rules for current Nix paths"
	@echo "  make littlesnitch-prune - Repair rules and drop ones for uninstalled software"
	@echo "  make kill-tmux     - Kill the tmux session named 'main'"

rebuild:
	@echo "🔄 Rebuilding system configuration..."
	@sudo -H darwin-rebuild switch --flake .#$(shell hostname -s)
	@$(MAKE) --no-print-directory littlesnitch-rules

littlesnitch-rules:
	@if [ -x "$(LITTLESNITCH_NIX_RULES)" ] && [ -x "$(LITTLESNITCH_CLI)" ]; then \
		echo "Repairing Little Snitch rules for active Nix paths..."; \
		sudo env \
			HOME="$(HOME)" USER="$(USER)" SUDO_USER="$(USER)" \
			PATH="/etc/profiles/per-user/$(USER)/bin:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
			"$(LITTLESNITCH_NIX_RULES)" --apply --unresolved --littlesnitch-cli "$(LITTLESNITCH_CLI)"; \
	else \
		echo "Little Snitch rule repair skipped; script or CLI not installed."; \
	fi

littlesnitch-prune:
	@if [ -x "$(LITTLESNITCH_NIX_RULES)" ] && [ -x "$(LITTLESNITCH_CLI)" ]; then \
		echo "Pruning Little Snitch rules for software that no longer exists..."; \
		sudo env \
			HOME="$(HOME)" USER="$(USER)" SUDO_USER="$(USER)" \
			PATH="/etc/profiles/per-user/$(USER)/bin:/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
			"$(LITTLESNITCH_NIX_RULES)" --apply --prune-dead --littlesnitch-cli "$(LITTLESNITCH_CLI)"; \
	else \
		echo "Little Snitch rule prune skipped; script or CLI not installed."; \
	fi

update:
	@echo "⬆️  Updating flake inputs..."
	@nix flake update
	@if [ -x "$(BREW)" ]; then \
		echo "🍺 Updating Homebrew..."; \
		"$(BREW)" update; \
	fi
	@$(MAKE) --no-print-directory rebuild

clean:
	@echo "🧹 Running garbage collection..."
	@nix-collect-garbage --delete-older-than 7d
	@sudo -H nix-collect-garbage --delete-older-than 7d
	@if [ -x "$(BREW)" ]; then \
		echo "🍺 Removing superseded Homebrew versions and stale downloads..."; \
		"$(BREW)" cleanup; \
	fi

deep-clean:
	@echo "🧨 Running deep cleanup..."
	@if [ "$$REALLY_DEEP_CLEAN" != "1" ]; then \
		echo "Refusing deep cleanup without REALLY_DEEP_CLEAN=1."; \
		exit 1; \
	fi
	@if [ -x "$(BREW)" ]; then \
		echo "   Discarding every cached Homebrew download..."; \
		"$(BREW)" cleanup --prune=all; \
	fi
	@tmp_user_log=$$(mktemp -t nix-gc-user); \
	tmp_system_log=$$(mktemp -t nix-gc-system); \
	trap 'rm -f "$$tmp_user_log" "$$tmp_system_log"' EXIT; \
	echo "   User-level GC:"; \
	nix-collect-garbage --delete-older-than 7d 2>&1 | tee "$$tmp_user_log" | grep -v 'error: chmod' || true; \
	echo "   System-level GC (sudo):"; \
	sudo -H nix-collect-garbage --delete-older-than 7d 2>&1 | tee "$$tmp_system_log" | grep -v 'error: chmod' || true; \
	echo "   Removing store paths left immutable (BSD schg/uchg flags)..."; \
	grep -hq 'error: chmod "/nix/store/' "$$tmp_user_log" "$$tmp_system_log" 2>/dev/null && \
		grep -h 'error: chmod "/nix/store/' "$$tmp_user_log" "$$tmp_system_log" 2>/dev/null \
		| sed 's|.*error: chmod "/nix/store/\([^/]*\)/.*|\1|' \
		| sort -u \
		| while read -r pkg; do \
			path="/nix/store/$$pkg"; \
			if [ -d "$$path" ]; then \
				echo "   Force-removing $$path"; \
				sudo chflags -R noschg,nouchg "$$path" 2>/dev/null; \
				sudo rm -rf "$$path"; \
			fi; \
		done && \
		echo "   Verifying store consistency after forced removals..." && \
		sudo -H nix-store --verify --repair || true
format:
	@echo "🧽 Formatting Nix sources..."
	nix fmt .
	statix fix .

check:
	nix flake check --show-trace --keep-going
	nixpkgs-fmt --check .
	statix check .
	deadnix --fail .
	@set -e; \
	for host in $$(nix eval .#darwinConfigurations --apply builtins.attrNames --json | jq -r '.[]'); do \
		echo "dry-run build: $$host"; \
		nix build .#darwinConfigurations.$$host.system --dry-run; \
	done

kill-tmux:
	@echo "🛑 Killing tmux session..."
	tmux kill-session -t main
