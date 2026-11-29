# LUKS TPM2 auto-unlock — port of Universal Blue's luks-enable-tpm2-autounlock.
# Enrolls a TPM2 key bound to PCRs 7+14 (Secure Boot + shim/MOK state) so the
# root volume unlocks automatically at boot.
#
# Your existing password keyslot is kept as a fallback. BIOS/shim updates or
# Secure Boot changes alter PCRs 7+14 and will require re-enrolling.

# Enable TPM2 auto-unlock for the root LUKS device
[group('security')]
enable-tpm2-unlock:
    #!/usr/bin/env bash
    set -euo pipefail
    # set -e exits silently; say which command stopped the script.
    trap 'echo "Failed: $BASH_COMMAND" >&2' ERR

    # Resolve the root LUKS device: kernel cmdline first, /etc/crypttab as fallback.
    CRYPT_DISK=$(sed -n 's/.*rd\.luks\.uuid=\([^ ]*\).*/\1/p' /proc/cmdline | head -n1)
    CRYPT_DISK=${CRYPT_DISK#luks-}
    if [ -z "$CRYPT_DISK" ]; then
        CRYPT_DISK=$(awk '!/^#/ && $2 ~ /^UUID=/ {sub(/^UUID=/, "", $2); print $2; exit}' /etc/crypttab)
    fi
    if [ -z "$CRYPT_DISK" ]; then
        echo "Could not find the root LUKS device in the kernel cmdline or /etc/crypttab." >&2
        exit 1
    fi
    CRYPT_DISK="/dev/disk/by-uuid/$CRYPT_DISK"

    if ! sudo cryptsetup luksDump "$CRYPT_DISK" >/dev/null 2>&1; then
        echo "$CRYPT_DISK is not a LUKS device." >&2
        exit 1
    fi

    # Read the JSON header rather than luksDump's text output, which is meant
    # for people and broke the keyslot lookup when scraped with sed/grep.
    tpm2_keyslot() {
        sudo cryptsetup luksDump --dump-json-metadata "$CRYPT_DISK" \
            | jq -r '[.tokens[] | select(.type == "systemd-tpm2") | .keyslots[]] | first // empty'
    }

    KEYSLOT=$(tpm2_keyslot)
    if [ -n "$KEYSLOT" ]; then
        echo "TPM2 key already present in LUKS keyslot $KEYSLOT of $CRYPT_DISK."
        read -r -p "Wipe it and re-enroll? (y/N): " -n 1 REPLY
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            sudo systemd-cryptenroll --wipe-slot=tpm2 "$CRYPT_DISK"
            KEYSLOT=""
        else
            echo "Keeping the existing TPM2 key."
        fi
    fi

    if [ -z "$KEYSLOT" ]; then
        echo "Enrolling TPM2 unlock — enter your existing LUKS password when prompted."
        sudo systemd-cryptenroll --tpm2-device=auto --tpm2-pcrs=7+14 "$CRYPT_DISK"
        KEYSLOT=$(tpm2_keyslot)
    fi
    if [ -z "$KEYSLOT" ]; then
        echo "No systemd-tpm2 token found in $CRYPT_DISK after enrolling." >&2
        exit 1
    fi

    # Prefer the TPM2 key so the password prompt only appears when TPM unlock fails.
    sudo cryptsetup config --key-slot "$KEYSLOT" --priority prefer "$CRYPT_DISK"

    echo "TPM2 LUKS auto-unlock configured. Reboot to test."

# Remove the TPM2 key from the root LUKS device (password unlock remains)
[group('security')]
disable-tpm2-unlock:
    #!/usr/bin/env bash
    set -euo pipefail

    CRYPT_DISK=$(sed -n 's/.*rd\.luks\.uuid=\([^ ]*\).*/\1/p' /proc/cmdline | head -n1)
    CRYPT_DISK=${CRYPT_DISK#luks-}
    if [ -z "$CRYPT_DISK" ]; then
        CRYPT_DISK=$(awk '!/^#/ && $2 ~ /^UUID=/ {sub(/^UUID=/, "", $2); print $2; exit}' /etc/crypttab)
    fi
    if [ -z "$CRYPT_DISK" ]; then
        echo "Could not find the root LUKS device in the kernel cmdline or /etc/crypttab." >&2
        exit 1
    fi
    CRYPT_DISK="/dev/disk/by-uuid/$CRYPT_DISK"

    sudo systemd-cryptenroll --wipe-slot=tpm2 "$CRYPT_DISK"
    echo "TPM2 key removed — password unlock only from now on."
