# WookieeNix

Flake with:

- `nixosConfigurations.nab5`: home server (NixOS + Home Manager)
- `nixosConfigurations.tower`: desktop (NixOS + Home Manager)
- `homeConfigurations."shawn@darwin"`: macOS (Home Manager only)

## Install

Install Nix (if not on NixOS and Nix isn't already installed) and check out
this repo into `~/Projects`:

```sh
curl -fsSL https://raw.githubusercontent.com/gipetto/nixos/main/install.sh | bash
```

The script deliberately doesn't apply a configuration, so it also works for
bootstrapping a new host.

### Post-install: NixOS

```sh
sudo cp -r /etc/nixos /etc/nixos-orig
git clone git@github.com:Gipetto/nixos.git ~/Projects/nixos
cd ~/Projects/nixos
```

For a new host:

- Create `hosts/<host>/default.nix` and copy in the generated
  `/etc/nixos/hardware-configuration.nix` as `hosts/<host>/hardware-configuration.nix`
- Add the host to `nixosConfigurations` in `flake.nix` and to `NIXOS_HOSTS`
  in the `Makefile`

Then apply it:

```sh
make rebuild
```

A fresh install's hostname is still the installer default until the first
rebuild, so name the host explicitly that time:

```sh
make rebuild HOSTNAME=tower
```

#### tower: first rebuild

`make rebuild` passes tower's CUDA binary cache (`cache.nixos-cuda.org`) on
the command line, because a fresh install's `nix.conf` doesn't list it yet.
Without it, CUDA packages (such as llama.cpp, when enabled) compile from
source for hours. If you rebuild without `make`, pass the flags yourself:

```sh
sudo nixos-rebuild switch --flake .#tower \
  --option extra-substituters https://cache.nixos-cuda.org \
  --option extra-trusted-public-keys 'cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M='
```

#### tower: llama.cpp server

`hosts/tower/llama.nix` defines a CUDA llama.cpp server, but it is **disabled**
(the import is commented out in `hosts/tower/default.nix`) because the GPU is
too loud under load. To enable it, uncomment `./llama.nix` there and run
`make rebuild`.

When enabled, `llama-cpp` generates its API key in `/etc/llama-cpp/api-key` on
first start (read it with `sudo cat`) and downloads the model (about 6 GB).
Clients use `http://tower.wookiee.internal:8080/v1` with that key, so copy the
new key to them after a reinstall.

### Post-install: macOS

```sh
cd ~/Projects/nixos
make rebuild
```

## Automatic upgrades (nab5)

`nab5` runs `nixos-upgrade.service` nightly at 02:00. It builds
`github:Gipetto/nixos#nab5`, so it applies whatever is pushed to `main`;
local, unpushed changes are not picked up. To move the server forward:

```sh
make update   # bump flake.lock
git commit -am "Update flake inputs" && git push
```

Check the last run with `systemctl status nixos-upgrade`.

## Notes

### Zsh

- Local ad-hoc configuration can be done by adding a `~/.zshrc.local` file

### Git

- Home Manager writes the managed configuration to `~/.config/git/config`
- Global Git ignores are read from `~/.config/git/ignore`
- Add local overrides to `~/.config/git/config-local`

### Docs

- [NixOS Manual](https://nixos.org/manual/nixos/stable/)
- [Home Manager](https://nix-community.github.io/home-manager/index.html#ch-nix-flakes)

# Cheat Sheet

Find details on Packages, NixOS options and Flakes:
[https://search.nixos.org](https://search.nixos.org)

## Nix Commands

| Operation | Command |
| --------- | ------- |
| Search | `nix search nixpkgs -t name 'package'` |
| Update flake inputs | `make update` |
| Apply config (any host) | `make rebuild` |
| Apply config (NixOS, explicit) | `sudo nixos-rebuild switch --flake .#<host>` |
| Check the flake | `make check` |

**A full upgrade cycle consists of:**
- Update flake inputs
- Apply config (or, on nab5, push and let the nightly upgrade apply it)

## Nix-Shell

| Operation | Command |
| --------- | ------- |
| New shell with packages | `nix shell nixpkgs#pandoc` |

## Garbage Collection & Pruning

`nab5` also collects garbage weekly (generations older than 7 days).

| Operation | Command |
| --------- | ------- |
| Remove old generations & garbage collect | `make clean` |
| Remove system generations older than 14 days (NixOS) | `sudo nix-collect-garbage --delete-older-than 14d` |
| List system generations (NixOS) | `nixos-rebuild list-generations` |

## Show installed packages

| Operation | Command |
| --------- | ------- |
| System packages (NixOS) | `cat /etc/current-system-packages` (nab5) |
| Current system closure | `nix-store -q --requisites /run/current-system` |
| Direct dependencies of the current system | `nix-store -q --references /run/current-system` |

# Discover package configuration options

```sh
$ nix repl
```

Then

``` sh
:lf .
homeConfigurations."shawn@darwin".options.programs.zsh
```

## Mounting Drives (NixOS)

To permanently mount a drive, update `hosts/<host>/default.nix`. Keep hardware-specific mount definitions in `hosts/<host>/hardware-configuration.nix` when appropriate.

## Test in VM

```sh
nixos-rebuild build-vm --flake .#nab5
./result/bin/run-nab5-vm
```

[More Info on VMs](https://nixos.org/manual/nixos/stable/)

## Uninstall (macOS)

[Uninstalling Nix (Determinate)](https://docs.determinate.systems/nix/installation/uninstalling)

``` sh
curl -fsSL https://install.determinate.systems/nix/uninstall > uninstall.sh
less uninstall.sh  # review
sh uninstall.sh
```
