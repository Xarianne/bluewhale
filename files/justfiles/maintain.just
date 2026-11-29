# System maintenance — prune podman images, view and save boot logs, clean up system accounts

# Remove unused podman images, dangling ones included (images used by containers are kept)
[group('maintenance')]
prune-images:
    podman image prune -a -f

# Show all messages from this boot
[group('logs')]
logs-this-boot:
    sudo journalctl --no-hostname -b 0

# Show all messages from last boot
[group('logs')]
logs-last-boot:
    sudo journalctl --no-hostname -b -1

# Save all messages from this boot to ~/this-boot.log
[group('logs')]
save-this-boot:
    sudo journalctl --no-hostname -b 0 > ~/this-boot.log
    echo "Saved to ~/this-boot.log"

# Save all messages from last boot to ~/last-boot.log
[group('logs')]
save-last-boot:
    sudo journalctl --no-hostname -b -1 > ~/last-boot.log
    echo "Saved to ~/last-boot.log"

# System accounts created at boot stay in /etc after their package leaves the
# image. The image assigns its own account IDs at build time without seeing
# /etc, so a leftover can end up sharing an ID with a different account.

# Print "user|group <name> <id>" for each system account in /etc that the
# current image doesn't ship or declare in sysusers.d. IDs 1000-59999 are
# people, not system accounts, so they're skipped.
_stale-accounts:
    #!/usr/bin/bash
    set -euo pipefail
    shopt -s nullglob
    confs=(/usr/lib/sysusers.d/*.conf /etc/sysusers.d/*.conf)
    declared=$(awk '$1 ~ /^[ug]!?$/ {print $2}' "${confs[@]}" | sort -u)
    for db in passwd group; do
        kind=$([ "$db" = passwd ] && echo user || echo group)
        while IFS=: read -r name _ id _; do
            if (( id >= 1000 && id < 60000 )); then continue; fi
            if grep -q "^$name:" /usr/etc/$db /usr/lib/$db; then continue; fi
            if grep -qx "$name" <<<"$declared"; then continue; fi
            echo "$kind $name $id"
        done < /etc/$db
    done

# List accounts in /etc that clash with the image or are left over
[group('maintenance')]
check-users:
    #!/usr/bin/bash
    set -euo pipefail
    echo "Accounts in /etc whose ID the image gives to a different name:"
    found=0
    for db in passwd group; do
        while IFS=: read -r name _ id _; do
            other=$(awk -F: -v id="$id" -v name="$name" '$3 == id && $1 != name {print $1}' /usr/lib/$db)
            if [ -n "$other" ]; then
                echo "  $db: $name ($id) clashes with $other"
                found=1
            fi
        done < /etc/$db
    done
    if [ "$found" = 0 ]; then echo "  none"; fi
    echo
    echo "System accounts in /etc that nothing in the image declares:"
    stale=$({{ just_executable() }} -f {{ justfile() }} _stale-accounts)
    if [ -n "$stale" ]; then sed 's/^/  /' <<<"$stale"; else echo "  none"; fi

# Remove the leftover accounts that check-users lists, after confirming
[group('maintenance')]
clean-stale-users:
    #!/usr/bin/bash
    set -euo pipefail
    stale=$({{ just_executable() }} -f {{ justfile() }} _stale-accounts)
    if [ -z "$stale" ]; then echo "No stale accounts."; exit 0; fi
    echo "These will be removed from /etc:"
    sed 's/^/  /' <<<"$stale"
    read -rp "Continue? [y/N] " answer
    if [[ $answer != [yY] ]]; then exit 0; fi
    while read -r kind name _; do
        if [ "$kind" = user ]; then
            if pgrep -u "$name" >/dev/null; then
                echo "Skipping user $name: it has running processes"
                continue
            fi
            sudo userdel "$name"
        # userdel usually removes the user's own group too
        elif grep -q "^$name:" /etc/group; then
            sudo groupdel "$name" || echo "Skipping group $name"
        fi
    done <<<"$stale"

# Remove half-finished build containers (podman lists them as "Storage"). Real
# containers, including stopped distroboxes, are never touched.
_prune-build-leftovers:
    #!/usr/bin/bash
    set -euo pipefail
    ids=$(podman ps -a --external --format '{{"{{.ID}} {{.Status}}"}}' | awk '$2 == "Storage" {print $1}')
    if [ -n "$ids" ]; then
        echo "Removing build leftovers: $(wc -w <<<"$ids")"
        podman rm --force $ids >/dev/null
    fi

# Remove networks no container uses, and volumes no container uses after confirming
_prune-podman-unused:
    #!/usr/bin/bash
    set -euo pipefail
    podman network prune -f >/dev/null
    vols=$(podman volume ls --filter dangling=true --format '{{"{{.Name}}"}}')
    if [ -n "$vols" ]; then
        echo "Volumes no container uses (their data goes with them):"
        sed 's/^/  /' <<<"$vols"
        if gum confirm "Remove these volumes?"; then
            podman volume prune -f >/dev/null
        fi
    fi

# Remove flatpak runtimes that no installed app needs any more
_flatpak-unused:
    flatpak uninstall --unused -y --noninteractive

# Remove unused podman images, build leftovers, networks and volumes, plus unused flatpak runtimes
[group('maintenance')]
clean: prune-images _prune-build-leftovers _prune-podman-unused _flatpak-unused
