#!/usr/bin/env bash
# nv-diag.sh - read-only NVIDIA GPU health check. Changes nothing.
set -u
REPORT_DIR="${1:-$HOME/nv-diag-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$REPORT_DIR"
SUM="$REPORT_DIR/summary.txt"
have() { command -v "$1" >/dev/null 2>&1; }
{
  echo "== nv-diag read-only report: $(date -Is) =="
  uname -a
} > "$SUM"

# 1. GPU enumeration (NVML reachability)
if have nvidia-smi; then
  if nvidia-smi -L > "$REPORT_DIR/gpus.txt" 2>&1; then
    echo "nvidia-smi -L: OK, $(grep -c GPU "$REPORT_DIR/gpus.txt") GPU(s)" >> "$SUM"
  else
    echo "nvidia-smi -L: FAILED (driver not loaded or NVML unreachable)" >> "$SUM"
  fi
  nvidia-smi --query-gpu=index,name,driver_version,memory.total,temperature.gpu,power.draw \
    --format=csv > "$REPORT_DIR/nvml.csv" 2>/dev/null \
    && echo "NVML query sanity: OK" >> "$SUM" \
    || echo "NVML query sanity: FAILED" >> "$SUM"
else
  echo "nvidia-smi not found: NVML checks skipped" >> "$SUM"
fi

# 2. PCIe link state: LnkSta vs LnkCap per NVIDIA GPU (root only)
if have lspci; then
  : > "$REPORT_DIR/pcie-link.txt"
  for bdf in $(lspci -Dn -d 10de: | awk '$2 ~ /^(0300|0302|02)/ {print $1}'); do
    if [ "$(id -u)" -ne 0 ]; then
      echo "note: re-run as root for LnkCap/LnkSta detail" >> "$REPORT_DIR/pcie-link.txt"
      break
    fi
    vv=$(lspci -vv -s "$bdf" 2>/dev/null)
    printf '%s\n  %s\n  %s\n' "$bdf" \
      "$(printf '%s\n' "$vv" | grep -m1 'LnkCap:')" \
      "$(printf '%s\n' "$vv" | grep -m1 'LnkSta:')" >> "$REPORT_DIR/pcie-link.txt"
  done
  echo "PCIe link dump: see pcie-link.txt (compare LnkSta vs LnkCap by eye;" >> "$SUM"
  echo "width or speed below LnkCap = downgrade; check upstream bridges too)" >> "$SUM"
fi

# 3. Loaded vs on-disk module srcversion (mismatch = stale DKMS/AKMS build)
for m in nvidia nvidia_uvm nvidia_modeset nvidia_drm; do
  [ -d "/sys/module/$m" ] || continue
  loaded=$(cat "/sys/module/$m/srcversion" 2>/dev/null)
  disk=$(modinfo -F srcversion "$m" 2>/dev/null)
  if [ -n "$loaded" ] && [ "$loaded" = "$disk" ]; then
    echo "module $m: srcversion match ($loaded)" >> "$SUM"
  else
    echo "module $m: SRCVERSION MISMATCH loaded=$loaded disk=$disk (reboot after rebuild)" >> "$SUM"
  fi
done

# 4. Kernel log scan for NVRM/Xid in current and previous boot
scan_boot() {
  local flag="$1" label="$2"
  if journalctl -k -b "$flag" --no-pager > "$REPORT_DIR/kern-$label.raw" 2>/dev/null; then
    grep -E 'NVRM|Xid' "$REPORT_DIR/kern-$label.raw" > "$REPORT_DIR/kern-$label.txt" || true
    echo "kernel log ($label boot): $(wc -l < "$REPORT_DIR/kern-$label.txt") NVRM/Xid line(s)" >> "$SUM"
  else
    echo "kernel log ($label boot): unavailable (permission denied or journal pruned)" >> "$SUM"
  fi
  rm -f "$REPORT_DIR/kern-$label.raw"
}
scan_boot 0 current
scan_boot -1 previous

# 5. Secure Boot state (unsigned module = silent load failure on lockable BIOS)
if have mokutil; then
  echo "secure boot: $(mokutil --sb-state 2>&1)" >> "$SUM"
else
  echo "secure boot: mokutil not present, check manually" >> "$SUM"
fi

# 6. DRM connector summary (is a display actually attached and enabled?)
for st in /sys/class/drm/card*-[A-Za-z0-9]-*/status; do
  [ -e "$st" ] || continue
  d=$(dirname "$st")
  echo "drm ${d##*/}: status=$(cat "$st") enabled=$(cat "$d/enabled" 2>/dev/null)" >> "$SUM"
done

# 7. OOM events: distinguish memory-pressure kills from GPU faults
if journalctl -k --no-pager 2>/dev/null | grep -E 'Out of memory: Killed process' \
     > "$REPORT_DIR/oom.txt"; then
  echo "kernel OOM kills: $(wc -l < "$REPORT_DIR/oom.txt") line(s) in oom.txt" >> "$SUM"
else
  echo "kernel OOM kills: none found" >> "$SUM"
fi
journalctl -u systemd-oomd --no-pager 2>/dev/null | grep -i 'memory pressure' \
  > "$REPORT_DIR/oomd.txt" || true
echo "(OOM-killed CUDA processes mimic GPU crashes: check oom.txt before RMA talk)" >> "$SUM"

echo "report saved to: $REPORT_DIR"
