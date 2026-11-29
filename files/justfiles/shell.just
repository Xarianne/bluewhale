# Login shell — switch your account between fish and bash
#
#   just set-fish -> make fish your login shell
#   just set-bash -> switch back to bash
#
# The shell lives in /etc/passwd, which rpm-ostree treats as machine state
# (local /etc wins the 3-way merge), so the image can't set it for an existing
# user — this runs chsh on the machine instead. chsh asks for your password;
# no sudo needed.
#
# Takes effect on the next login. Scripts are unaffected (they use their
# shebang), and terminals that launch fish directly keep doing so either way.

# Make fish your login shell
[group('shell')]
set-fish: (_set-login-shell "/usr/bin/fish")

# Make bash your login shell again
[group('shell')]
set-bash: (_set-login-shell "/usr/bin/bash")


_set-login-shell SHELL_PATH:
    #!/usr/bin/env bash
    set -euo pipefail

    # chsh refuses shells missing from /etc/shells; check first for a clearer
    # message, and so a shell dropped from the image never becomes the login shell.
    if [ ! -x {{SHELL_PATH}} ] || ! grep -qx {{SHELL_PATH}} /etc/shells; then
        echo "{{SHELL_PATH}} is not installed or not listed in /etc/shells — nothing changed." >&2
        exit 1
    fi

    CURRENT="$(getent passwd "$USER" | cut -d: -f7)"
    if [ "$(readlink -f "$CURRENT")" = "$(readlink -f {{SHELL_PATH}})" ]; then
        echo "Login shell is already $CURRENT."
        exit 0
    fi

    chsh -s {{SHELL_PATH}}
    echo "Login shell changed from $CURRENT to {{SHELL_PATH}} — log out and back in for it to apply."
