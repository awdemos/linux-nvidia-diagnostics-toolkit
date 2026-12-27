#!/usr/bin/env bash
# pci-gpu-audit.sh - read-only PCIe/GPU topology and link audit
set -u
echo "== Topology =="; lspci -tv
echo; echo "== NVIDIA devices and drivers =="; lspci -nnk | grep -A3 -i nvidia
echo; echo "== Per-device link status =="
for d in /sys/bus/pci/devices/*; do
  cls=$(cat "$d/class" 2>/dev/null)
  # 0x0302xx = 3D controller, 0x0300xx = VGA; also show bridges (0x0604xx)
  case $cls in
    0x0302*|0x0300*|0x0604*)
      bdf=${d##*/}
      name=$(lspci -ns "$bdf" | cut -d' ' -f2-)
      printf '%s %s\n' "$bdf" "$name"
      printf '  cur: %s x%s   max: %s x%s\n' \
        "$(cat "$d/current_link_speed" 2>/dev/null)" \
        "$(cat "$d/current_link_width" 2>/dev/null)" \
        "$(cat "$d/max_link_speed" 2>/dev/null)" \
        "$(cat "$d/max_link_width" 2>/dev/null)"
      ;;
  esac
done
echo; echo "== IOMMU groups containing NVIDIA =="
for dev in /sys/kernel/iommu_groups/*/devices/*; do
  t=$(cat "$dev/class" 2>/dev/null)
  case $t in 0x0302*|0x0300*) echo "group ${dev#/sys/kernel/iommu_groups/}: ${dev%/devices/*} $(basename "$dev")";; esac
done | sort -u
echo; echo "== AER / link errors in kernel log =="
journalctl -k --no-pager 2>/dev/null | grep -iE 'AER|pcie.*error|link.*down' | tail -n 15 || true
echo; echo "== BAR assignment failures =="
journalctl -k --no-pager 2>/dev/null | grep -iE 'BAR.*(no space|failed)' | tail -n 10 || true
