# -------------------------------------------------------------------------------
# Home Manager (Nix flake setup)
# -------------------------------------------------------------------------------

# Install Determinate Nix if missing and set up a flake-based Home Manager in ~/.config/home-manager
[group('nix')]
setup-home-manager:
    #!/usr/bin/bash
    set -euo pipefail

    NIX_PROFILE=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    if [ -e "$NIX_PROFILE" ]; then
        echo "Nix is already installed."
    else
        echo "Installing Determinate Nix..."
        curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | \
            sh -s -- install --no-confirm
    fi
    # Don't rely on the calling shell's PATH: load nix into this script directly.
    . "$NIX_PROFILE"
    echo "Using $(nix --version)"

    HM_DIR="$HOME/.config/home-manager"
    if [ -d "$HM_DIR" ]; then
        echo "Home Manager directory already exists at $HM_DIR"
    else
        echo "Creating Home Manager flake directory at $HM_DIR..."
        mkdir -p "$HM_DIR"
    fi

    if [ ! -f "$HM_DIR/flake.nix" ]; then
        printf '%s\n' \
            '{' \
            '  description = "Home Manager configuration";' \
            '' \
            '  inputs = {' \
            '    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";' \
            '    home-manager = {' \
            '      url = "github:nix-community/home-manager";' \
            '      inputs.nixpkgs.follows = "nixpkgs";' \
            '    };' \
            '  };' \
            '' \
            '  outputs = { self, nixpkgs, home-manager, ... }:' \
            '    let' \
            '      system = "x86_64-linux";' \
            '      pkgs = import nixpkgs { inherit system; };' \
            '    in {' \
            '      homeConfigurations."xariann" = home-manager.lib.homeManagerConfiguration {' \
            '        inherit pkgs;' \
            '        modules = [ ./home.nix ];' \
            '      };' \
            '    };' \
            '}' > "$HM_DIR/flake.nix"
        echo "Created $HM_DIR/flake.nix"
    fi

    if [ ! -f "$HM_DIR/home.nix" ]; then
        printf '%s\n' \
            '{ config, pkgs, ... }:' \
            '' \
            '{' \
            '  home.username = "xariann";' \
            '  home.homeDirectory = "/home/xariann";' \
            '  home.stateVersion = "26.05";' \
            '' \
            '  # Add your own packages here.' \
            '  home.packages = with pkgs; [' \
            '    nh' \
            '  ];' \
            '' \
            '  # Weekly Nix garbage collection.' \
            '  nix.gc.automatic = true;' \
            '  nix.gc.dates = "weekly";' \
            '' \
            '  programs.home-manager.enable = true;' \
            '}' > "$HM_DIR/home.nix"
        echo "Created $HM_DIR/home.nix"
    fi

    echo "Activating Home Manager..."
    # nh isn't installed yet on a fresh machine, so run it straight from nixpkgs.
    # --no-nom: nix-output-monitor can't parse Determinate Nix's log messages.
    nix run nixpkgs#nh -- home switch --no-nom "$HM_DIR"

    echo "Home Manager setup complete."

# Switch to the current Home Manager flake configuration
[group('nix')]
switch-home-manager:
    #!/usr/bin/bash
    set -euo pipefail
    HM_DIR="$HOME/.config/home-manager"
    if [ ! -f "$HM_DIR/flake.nix" ]; then
        echo "No Home Manager flake found at $HM_DIR. Run 'just setup-home-manager' first."
        exit 1
    fi
    # nh prints a package diff afterwards. --no-nom: nix-output-monitor can't parse Determinate Nix's log messages.
    nh home switch --no-nom "$HM_DIR"

# Update the Home Manager and nixpkgs inputs, then switch
[group('nix')]
update-home-manager:
    #!/usr/bin/bash
    set -euo pipefail
    HM_DIR="$HOME/.config/home-manager"
    if [ ! -f "$HM_DIR/flake.nix" ]; then
        echo "No Home Manager flake found at $HM_DIR. Run 'just setup-home-manager' first."
        exit 1
    fi
    # nh updates the flake inputs and prints a package diff afterwards.
    # --no-nom: nix-output-monitor can't parse Determinate Nix's log messages.
    nh home switch --update --no-nom "$HM_DIR"

# Uninstall Determinate Nix (leaves ~/.config/home-manager in place)
[group('nix')]
uninstall-nix:
    sudo /nix/nix-installer uninstall
