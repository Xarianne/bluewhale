# Install ISO

Why install ISOs are built with `build-iso.sh` and not BlueBuild's
`bluebuild generate-iso`, and what to check before building one.

## Why not `bluebuild generate-iso`

- **Kinoite and Silverblue installers have no user screen.** They leave
  creating the user to a first-boot setup tool from the KDE or GNOME desktop.
  This image has neither, so an install from them has no user to log in with.
  `generate-iso` uses Kinoite unless told otherwise.
- **The Server installer has a user screen, but a poor disk layout.** Its
  profile puts `/` on a fixed-size LVM volume and leaves the rest of the disk
  unused. Fixing that needs an extra Anaconda template, and `generate-iso` has
  no option for adding one.

So `build-iso.sh` runs build-container-installer directly, with the Server
installer and `anaconda-storage.tmpl` added. The template's comments explain
the layout it sets up. Both files live in
`files/system/usr/share/bluewhale/iso/`, so they ship in the image and
`just build-iso` runs the script.

## Not chosen: creating the user at first boot

Creating the user at first boot with `systemd-homed-firstboot.service` would
let the default Kinoite installer work. It was tested and worked, but homed
accounts add complications to creating and managing users that aren't worth
taking on.

## Before building

The ISO is built with `IMAGE_SIGNED=true`, so the installed system enforces
the image's signature policy from its first boot. Build only from an image
that passes `cosign verify` (see the README). Otherwise the installed system
rejects every update.
