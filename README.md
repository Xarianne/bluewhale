# Bluewhale

A personal custom [BlueBuild](https://blue-build.org/) Fedora Atomic image for someone who likes to tinker and experiment. Not intended for distribution.

## Installation

To rebase an existing atomic Fedora installation to the latest build:

1. Rebase to the unsigned image first (to install the signing keys and policy), then reboot:
   ```bash
   sudo bootc switch ghcr.io/xarianne/bluewhale-hyprland:latest
   systemctl reboot
   ```
2. Rebase to the signed image, then reboot again:
   ```bash
   sudo bootc switch --enforce-container-sigpolicy ghcr.io/xarianne/bluewhale-hyprland:latest
   systemctl reboot
   ```

The `latest` tag automatically points to the latest build for the Fedora version set in `recipe.yml`, so it won't unexpectedly upgrade you to the next major release.

## ISO

Build an install ISO with:

```bash
just build-iso
```

See [docs/iso.md](docs/iso.md) for how it works and what to check before building.

## Verification

Images are signed with [Sigstore](https://www.sigstore.dev/)'s [cosign](https://github.com/sigstore/cosign). Verify using `cosign.pub` from this repo:

```bash
cosign verify --key cosign.pub ghcr.io/xarianne/bluewhale-hyprland
```

More docs live in `docs/`; to edit this repo, follow [docs/building-conventions.md](docs/building-conventions.md).
