# /etc/fish/config.fish — system-wide fish config shipped in the image.
# User config (~/.config/fish/config.fish) is sourced after this one.

# Only execute this file once per shell. Its own flag: the usual
# __fish_config_sourced would make ~/.config/fish/config.fish exit early.
set -q __bluewhale_fish_config_sourced; and exit
set -g __bluewhale_fish_config_sourced 1

# Distrobox container isolation guard
if set -q CONTAINER_ID
    if test -f ~/.config/distrobox/$CONTAINER_ID/fish/config.fish
        source ~/.config/distrobox/$CONTAINER_ID/fish/config.fish
    end
    return
end

set -gx EDITOR fresh

fish_add_path ~/.local/bin
if test -d ~/.cargo/bin
    fish_add_path ~/.cargo/bin
end
if test -d ~/.opencode/bin
    fish_add_path ~/.opencode/bin
end

# GitHub PAT for opencode's GitHub MCP server, from the keyring (empty if unset).
if command -q opencode; and command -q secret-tool
    set -gx GITHUB_PERSONAL_ACCESS_TOKEN (secret-tool lookup service opencode account github)
end

status is-login; and begin
    # Login shell initialisation
end

# Tool integrations (must run after PATH is set up)
if command -q fzf
    fzf --fish | source
end

if command -q zoxide
    abbr --add -- cd z
    # zoxide's init copies cd from $__fish_data_dir/functions/cd.fish, which
    # fish 4 no longer installs (functions are built in). Copy it first.
    functions --query cd; and functions --copy cd __zoxide_cd_internal
    zoxide init fish | source
end

# Starship prompt
if command -q starship
    starship init fish | source
end
