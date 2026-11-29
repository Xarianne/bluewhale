# Install ISO — build one from the published image

# Build an install ISO; arguments as in /usr/share/bluewhale/iso/build-iso.sh
[group('iso')]
build-iso *args:
    /usr/share/bluewhale/iso/build-iso.sh {{args}}
