# Claude Desktop

Anthropic ships Claude Desktop for Linux only as a `.deb`, so the image build rebuilds it as an RPM and installs it. Personal use only: the app is proprietary, so don't publish the RPM or an image containing it.

## How it works
- The local module [`modules/claude-desktop`](../modules/claude-desktop/claude-desktop.sh) installs the build tools the image lacks, runs `build.sh`, installs the RPM and removes those tools again. Claude Desktop updates whenever the image is built.
- `build.sh` checks Anthropic's signed apt index against `claude-desktop-archive-keyring.asc` (key `31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE`), then checks the package list and `.deb` hashes, then builds the RPM with `claude-desktop.spec`. It installs nothing. `--uncompressed` skips payload compression for an RPM that is installed right away. Outside the image build it also runs on its own (`./build.sh --latest` prints the newest verified version; `./build.sh --out DIR` builds), using a Fedora container via podman if `rpmbuild` is missing.
- The spec unpacks the `.deb` into `/usr/lib/claude-desktop` unchanged, keeps `chrome-sandbox` setuid, skips stripping and dependency scanning, and maps the dependencies to Fedora names. Its one addition is the `/usr/bin/claude-desktop` wrapper (keyring, below).
- A local module, not a package registry: the image build already runs as root.

**Check:** `rpm -V claude-desktop` prints nothing.

## Keyring
Chromium picks its secret store from `XDG_CURRENT_DESKTOP`, and `Hyprland` gets unencrypted `basic_text` ("No system keyring is available", sign-in not saved). The wrapper runs the app with `--password-store=gnome-libsecret` (unless one is given), so it uses the Secret Service, which `oo7-daemon` provides here. The spec requires one of `oo7-daemon`, `kf6-kwallet` or `gnome-keyring`, so it doesn't pull in a second one.

- Gap: a menu entry that runs `/usr/lib/claude-desktop/claude-desktop` directly skips the flag. Reopen from the launcher.

**Check:** with the app open, `pgrep -af '^/usr/lib/claude-desktop/claude-desktop' | head -1` includes `--password-store=gnome-libsecret`; `busctl --user status org.freedesktop.secrets` names `oo7-daemon`.
