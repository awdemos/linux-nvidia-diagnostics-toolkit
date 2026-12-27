#!/usr/bin/env bash
# exit 0 = healthy, 1 = degraded, 2 = GPU missing or faulted
BDF="${1:-$(lspci -Dn -d 10de: 2>/dev/null | awk 'NR==1{print $1}')}"
if [ -z "$BDF" ]; then
  echo "no NVIDIA PCI device found"; exit 2
fi
rc=0

lspci -n -d 10de: -s "$BDF" >/dev/null 2>&1 || { echo "GPU not on bus $BDF"; exit 2; }
nvidia-smi -L >/dev/null 2>&1 || { echo "nvidia-smi cannot reach driver"; exit 2; }

# srcversion: loaded module must match on-disk module for running kernel
disk=$(modinfo -F srcversion nvidia 2>/dev/null)
loaded=$(cat /sys/module/nvidia/srcversion 2>/dev/null)
if [[ -z $disk || "$disk" != "$loaded" ]]; then
  echo "srcversion mismatch (loaded=$loaded disk=$disk)"; rc=1
fi

# PCIe link width/speed vs capability
want_w=$(lspci -vv -s "$BDF" | sed -n 's/.*LnkCap:.*Width x\([0-9]*\).*/\1/p' | head -1)
now_w=$(cat "/sys/bus/pci/devices/$BDF/current_link_width" 2>/dev/null)
[[ -n $want_w && "$now_w" < "$want_w" ]] && { echo "link width $now_w < $want_w"; rc=1; }

# Xid errors this boot
if journalctl -k -b --no-pager | grep -qE 'NVRM: Xid'; then
  echo "Xid errors present this boot"; journalctl -k -b | grep -E 'NVRM: Xid' | tail -5; rc=1
fi

exit $rc
