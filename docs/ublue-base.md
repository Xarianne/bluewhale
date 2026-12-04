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
