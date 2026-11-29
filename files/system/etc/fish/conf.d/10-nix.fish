# fish reads /usr/etc/fish here, so the nix.fish the installer writes to
# /etc/fish/conf.d is never loaded. Source the Nix profile from the image instead.
if test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
    source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
end
