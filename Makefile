.PHONY: help update rebuild check clean

PLATFORM := $(shell uname -s)
HOSTNAME := $(shell hostname -s)
USER := $(shell whoami)

# List of hosts that run full NixOS (not just Home Manager)
NIXOS_HOSTS := nab5 tower

# Binary caches a host needs before its own nix.conf has them, i.e. on the
# first rebuild of a fresh install. Passing them every time is harmless.
# Keep in sync with nix.settings in hosts/<host>/default.nix.
NIXOS_REBUILD_OPTS_tower := \
	--option extra-substituters https://cache.nixos-cuda.org \
	--option extra-trusted-public-keys cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M=

# Default target
help:
	@echo "Available targets:"
	@echo "  update            - Update flake inputs"
	@echo "  rebuild           - Rebuild nix"
	@echo "  check             - Check flake validity"
	@echo "  clean             - Clean up old generations"

# Update flake inputs
update:
	nix flake update

# Update just the private fonts flake
update-fonts:
	nix flake update private-fonts

# Rebuild based on platform and hostname
rebuild:
ifeq ($(PLATFORM),Darwin)
	@echo "Rebuilding home-manager (darwin)..."
	nix run .#hm -- switch -b "bkp" --flake .#$(USER)@darwin --show-trace -L
else ifeq ($(PLATFORM),Linux)
ifneq ($(filter $(HOSTNAME),$(NIXOS_HOSTS)),)
	@echo "Rebuilding NixOS system ($(HOSTNAME))..."
	sudo nixos-rebuild switch --show-trace --flake .#$(HOSTNAME) $(NIXOS_REBUILD_OPTS_$(HOSTNAME))
else
	@echo "Unknown Linux host: $(HOSTNAME)"
	@echo "Add $(HOSTNAME) to NIXOS_HOSTS in Makefile or create homeConfiguration"
	@exit 1
endif
else
	@echo "Unsupported platform: $(PLATFORM)"
	@exit 1
endif

# Check flake validity
check:
	nix flake check --show-trace

# Garbage collection
clean:
	@echo "Cleaning old generations..."
ifneq ($(filter $(HOSTNAME),$(NIXOS_HOSTS)),)
	sudo nix-collect-garbage -d
else
	nix-collect-garbage -d
endif
	@echo "Optimizing nix store..."
	nix-store --optimise

upgrade-nix:
	sudo determinate-nixd upgrade
