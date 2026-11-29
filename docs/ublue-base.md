# Switching to a Universal Blue base

What to change if a recipe's `base-image` becomes a Universal Blue image.

## TPM LUKS auto-unlock

Other bases need the recipe's `type: initramfs` module for auto-unlock to work
(the comment above it says why). Universal Blue bases already ship a generic
initramfs (`dracut --no-hostonly --add ostree`) that includes the `tpm2-tss`
module, so:

- The recipe's `type: initramfs` module can be dropped.
- Universal Blue ships its own `setup-luks-tpm-unlock` recipe
  (`/usr/libexec/luks-enable-tpm2-autounlock`), which `files/justfiles/luks.just`
  is a port of. Keep one of the two.

## Hiding unwanted `ujust` recipes

Universal Blue ships recipes that don't apply here (nvidia, broadcom, update
toggles that duplicate this image's own setup, etc.). Rather than vendoring a
frozen copy, which would stop tracking upstream, a build script inserts `just`'s
`[private]` attribute above them in `/usr/share/ublue-os/just/`. Hidden recipes
disappear from `ujust` listings but can still be run.

The script is `files/scripts/hide-ujust-recipes.sh`; restore it with
`git show cef26e0^:files/scripts/hide-ujust-recipes.sh` and reference it from the
recipe. Its hide list is `"file|regex"` entries: if upstream renames a recipe, the
pattern no-ops with a warning and the recipe reappears, so re-check the list
against the upstream recipes:
https://github.com/ublue-os/packages/tree/main/packages/ublue-os-just/src/recipes
