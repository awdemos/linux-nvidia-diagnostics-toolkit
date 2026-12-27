#!/usr/bin/env bash
# nvidia-stack-snapshot.sh - read-only NVIDIA stack audit
set -u
echo "== Secure Boot =="; mokutil --sb-state 2>/dev/null || echo "mokutil unavailable"
echo "== Driver version =="; cat /proc/driver/nvidia/version 2>/dev/null || echo "no /proc/driver/nvidia"
echo "== Module license =="; modinfo -F license nvidia 2>/dev/null || echo "nvidia module not found"
echo "== Loaded modules =="; lsmod | grep -E '^nvidia' || echo "no nvidia modules loaded"
echo "== PCI binding =="; lspci -nnk | grep -A3 -i nvidia
echo "== GPU info =="
if [ -d /proc/driver/nvidia/gpus ]; then
  for f in /proc/driver/nvidia/gpus/*/information; do
    echo "-- ${f%/information}"; cat "$f"
  done
else
  echo "no /proc/driver/nvidia/gpus"
fi
echo "== nvidia-smi =="; nvidia-smi --query-gpu=index,name,driver_version,pstate,persistence_mode --format=csv 2>&1
echo "== Device nodes =="; ls -l /dev/nvidia* /dev/dri/ 2>/dev/null
echo "== modprobe.d references =="; grep -rn nvidia /etc/modprobe.d/ 2>/dev/null || true
echo "== Recent kernel messages =="
journalctl -k --no-pager 2>/dev/null | grep -E 'NVRM|Xid' | tail -n 20 || dmesg | grep -E 'NVRM|Xid' | tail -n 20
