#!/usr/bin/env bash
# mok-audit.sh - read-only Secure Boot and NVIDIA module signature audit. Changes nothing.
set -u
echo "== Secure Boot state =="
mokutil --sb-state 2>&1 || echo "mokutil unavailable (install mokutil package)"
echo
echo "== Kernel lockdown =="
if [ -r /sys/kernel/security/lockdown ]; then
  cat /sys/kernel/security/lockdown
else
  echo "lockdown state unreadable (root or securityfs mount required)"
fi
echo
echo "== Enrolled Machine Owner Key subjects =="
mokutil --list-enrolled 2>/dev/null | grep -E 'Subject:|Issuer:' | head -n 30 || echo "unable to list enrolled MOK subjects"
echo
echo "== NVIDIA module signature and provenance =="
for mod in nvidia nvidia_modeset nvidia_drm nvidia_uvm; do
  if modinfo "$mod" >/dev/null 2>&1; then
    signer=$(modinfo -F signer "$mod" 2>/dev/null || true)
    ver=$(modinfo -F version "$mod" 2>/dev/null || true)
    src=$(modinfo -F srcversion "$mod" 2>/dev/null || true)
    lsrc=$(cat "/sys/module/$mod/srcversion" 2>/dev/null || echo none)
    lic=$(modinfo -F license "$mod" 2>/dev/null || echo unknown)
    printf '%s:\n  license=%s version=%s\n  signer=%s\n  srcversion on-disk=%s loaded=%s\n' \
      "$mod" "$lic" "${ver:-unknown}" "${signer:-NONE (unsigned or module not on disk)}" "${src:-unknown}" "$lsrc"
  fi
done
echo
echo "== Kernel command line lockdown or sig_enforce flags =="
grep -oE '(lockdown|module\.sig_enforce)=[^ ]+' /proc/cmdline || echo "no explicit lockdown or sig_enforce boot flags"
echo
echo "== Custom modprobe install overrides for nvidia =="
grep -rnE '^[[:space:]]*install[[:space:]]+nvidia' /etc/modprobe.d/ 2>/dev/null || echo "no custom install overrides found"
