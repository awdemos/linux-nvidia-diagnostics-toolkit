#!/bin/bash
# nvidia-srcversion-audit.sh: compare loaded modules vs on-disk .ko files (uses modinfo so hyphenated names like nvidia-modeset.ko are resolved correctly)
set -u
kver=$(uname -r)
found_disk=0
for mod in nvidia nvidia_modeset nvidia_drm nvidia_uvm; do
    loaded=""
    [ -r "/sys/module/$mod/srcversion" ] && loaded=$(cat "/sys/module/$mod/srcversion")
    disk=$(modinfo -n "$mod" 2>/dev/null)
    if [ -z "$disk" ]; then
        printf '%-16s loaded=%-12s disk=MISSING\n' "$mod" "${loaded:-none}"
        continue
    fi
    found_disk=1
    diskver=$(modinfo -F srcversion "$disk" 2>/dev/null || echo "unreadable")
    status="OK"
    [ -n "$loaded" ] && [ "$loaded" != "$diskver" ] && status="MISMATCH"
    printf '%-16s loaded=%-12s disk=%-12s (%s) %s\n' \
        "$mod" "${loaded:-none}" "$diskver" "$disk" "$status"
done
if [ "$found_disk" -eq 0 ]; then
    echo "No nvidia modules found for kernel $kver"
fi
