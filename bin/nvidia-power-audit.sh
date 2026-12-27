#!/usr/bin/env bash
# nvidia-power-audit.sh - read-only power state audit
set -u
BDF=$(lspci -D | awk '/VGA|3D controller/ && /NVIDIA/ {print $1; exit}')
echo "== GPU at $BDF =="
if [ -n "$BDF" ]; then
  echo "runtime_status: $(cat /sys/bus/pci/devices/$BDF/power/runtime_status 2>/dev/null)"
  echo "power/control:  $(cat /sys/bus/pci/devices/$BDF/power/control 2>/dev/null)"
fi
echo "== NVreg parameters =="
for p in NVreg_DynamicPowerManagement NVreg_PreserveVideoMemoryAllocations \
         NVreg_EnableS0ixPowerManagement NVreg_S0ixPowerManagement; do
  f=/sys/module/nvidia/parameters/$p
  [ -r "$f" ] && echo "$p = $(cat $f)"
done
modinfo -p nvidia 2>/dev/null | grep -iE 'dynamicpower|preserve|s0ix'
echo "== persistenced =="
systemctl is-active nvidia-persistenced 2>/dev/null
nvidia-smi --query-gpu=memory.used,pstate,power.draw --format=csv,noheader 2>/dev/null
echo "== sleep hook services =="
systemctl list-unit-files 'nvidia-*suspend*' 'nvidia-*resume*' 'nvidia-*hibernate*' 2>/dev/null | grep nvidia
echo "== processes holding GPU/audio device nodes =="
echo "(non-root view; re-run with sudo for other users processes)"; ls -l /proc/*/fd 2>/dev/null | grep -E '/dev/(nvidia|dri|snd)' | awk '{print $NF}' | sort | uniq -c
