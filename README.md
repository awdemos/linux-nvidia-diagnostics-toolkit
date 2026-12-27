# Linux NVIDIA Diagnostics Toolkit

<!-- product-intro-video -->
<a href="https://github.com/awdemos/linux-nvidia-diagnostics-toolkit/releases/download/intro-video/awdemos-linux-nvidia-diagnostics-toolkit-intro.mp4?v=3"><img src="https://github.com/awdemos/linux-nvidia-diagnostics-toolkit/releases/download/intro-video/awdemos-linux-nvidia-diagnostics-toolkit-preview.gif?v=3" alt="NVIDIA Diagnostics intro video preview (click for full video with sound)" width="100%"></a>

<p align="center"><a href="https://github.com/awdemos/linux-nvidia-diagnostics-toolkit/releases/download/intro-video/awdemos-linux-nvidia-diagnostics-toolkit-intro.mp4?v=3">Watch or download the intro video with sound (MP4)</a> | <a href="https://github.com/awdemos/linux-nvidia-diagnostics-toolkit/releases/download/intro-video/awdemos-linux-nvidia-diagnostics-toolkit-poster.jpg?v=3">Poster image</a></p>
<!-- /product-intro-video -->


Read-only diagnostic scripts and field checklists for Linux NVIDIA driver, Secure Boot, PCIe link, power, and memory-pressure triage.

Every tool in `bin/` is **read-only**. Nothing reloads modules, changes clock or power limits, prompts for a `sudo` password, or modifies configuration files. Run scripts as a normal user first; a few kernel log and PCIe config-space details become visible only when run as root or with passwordless read access.

![Managing Linux NVIDIA Drivers cover](assets/cover.jpg)

These tools come from the open companion materials to **Managing Linux NVIDIA Drivers** by Andrew White (25 chapters on kernel modules, akmods/DKMS, Secure Boot MOK, Wayland, power, CUDA, and OOM-safe AI workloads).

* Free book sample and DRM-free PDF/EPUB on Leanpub: https://leanpub.com/managing-linux-nvidia-drivers
* Web guide and checklist version: https://vibecodingagency.com/resources/nvidia-linux-diagnostics-toolkit/

## Quick start

```bash
git clone https://github.com/awdemos/linux-nvidia-diagnostics-toolkit.git
cd linux-nvidia-diagnostics-toolkit

# Full stack snapshot (Secure Boot, modules, PCI binding, device nodes, NVRM/Xid log tail)
./bin/nvidia-stack-snapshot.sh

# One-command structured report bundle written to a new directory
./bin/nv-diag.sh ~/nv-diag-report

# Secure Boot state, lockdown, MOK subjects, and module signer fields
./bin/mok-audit.sh

# Loaded vs on-disk module srcversion (detects stale DKMS/akmods builds after kernel updates)
./bin/nvidia-srcversion-audit.sh

# Distinguish GPU Xid faults from systemd-oomd and kernel RAM OOM kills
./bin/gpu-triage.py --since "15 min ago"
```

Or download the release archive from the [Releases page](https://github.com/awdemos/linux-nvidia-diagnostics-toolkit/releases) and extract it anywhere. No installation into system directories is required.

## Tools in `bin/`

| Script | Purpose | Exit codes |
|---|---|---|
| `nvidia-stack-snapshot.sh` | One-screen stack snapshot: Secure Boot, `/proc` driver version, module license, `lsmod`, `lspci` binding, GPU `/proc` info, NVML query, `/dev/nvidia*` nodes, `modprobe.d` references, recent NVRM/Xid lines | `0` |
| `nv-diag.sh [out_dir]` | Builds a directory bundle (`summary.txt`, NVML CSV, PCIe link dump, NVRM/Xid logs for current and previous boot, OOM and systemd-oomd logs, DRM connector state) | `0` |
| `mok-audit.sh` | Secure Boot state, kernel lockdown mode, enrolled MOK subjects, NVIDIA module `signer` and `srcversion` fields, `sig_enforce` boot flags, and custom `modprobe` `install` overrides | `0` |
| `nvidia-srcversion-audit.sh` | Compares loaded `srcversion` against on-disk module `srcversion` via `modinfo -n`, correctly resolving hyphenated filenames like `nvidia-modeset.ko` and compressed `.ko.xz` files | `0` (inspect `MISMATCH` or `disk=MISSING` columns) |
| `pci-gpu-audit.sh` | PCIe topology tree, per-device current vs max link speed/width from sysfs, IOMMU groups containing NVIDIA devices, AER/link-down and BAR allocation errors | `0` |
| `nvidia-power-audit.sh` | PCI `runtime_status`, `power/control`, NVreg power parameters (`DynamicPowerManagement`, `PreserveVideoMemoryAllocations`, S0ix), `nvidia-persistenced`, suspend/resume unit files | `0` |
| `cuda-audit.sh` | Driver version and max CUDA version, `nvcc` toolkit version, `libcuda.so.1` paths, `CUDA_VISIBLE_DEVICES`/`LD_LIBRARY_PATH` environment flags, PyTorch CUDA capability check, JIT cache size | `0` |
| `gpu-triage.py [--since "..."]` | Classifies recent kernel events into Xid GPU fault, systemd-oomd PSI kill, kernel global OOM, or display/modeset issue | `0` clean, `1` Xid, `2` systemd-oomd, `3` kernel OOM, `4` modeset |
| `gpu-postboot-check.sh [BDF]` | Single-exit-code post-boot health gate for systemd `oneshot` units: bus presence, NVML reachability, srcversion match, link width vs capability, Xid scan this boot | `0` healthy, `1` degraded, `2` GPU missing/faulted |

## System packages useful for full output

Most tools need only standard Linux utilities. For complete coverage install the distro equivalents of:

* `pciutils` (`lspci`), `kmod` (`modinfo`, `lsmod`), `mokutil`, `util-linux`, `systemd` (`journalctl`)
* NVIDIA driver userspace (`nvidia-smi`) and optionally `python3` + PyTorch (only `cuda-audit.sh` uses PyTorch if installed)

## Privacy before sharing reports

Diagnostic bundles and `nvidia-bug-report.sh` output contain hostnames, kernel command lines, PCI topology, usernames in paths, local IP addresses, and sometimes email addresses inside log lines. See `docs/SANITIZING_BUG_REPORTS.md` before posting a bundle to a public issue or vendor RMA portal.

## Why one book script was upgraded and one was excluded

* `nvidia-srcversion-audit.sh` in the printed draft searched `find` for `${mod}.ko*`. That misses modules whose on-disk filename uses hyphens (`nvidia-modeset.ko.xz`, `nvidia-drm.ko.xz`). This release uses `modinfo -n` so all four NVIDIA modules resolve correctly.
* The book's power-profile switching script (`nvidia-smi -pl` power limit changes) was deliberately **excluded** from this read-only pack so every script here is safe to run on production systems during an incident.

## Companion book

For full chapter walkthroughs, the signing pipeline, MOK enrollment flows, and field case studies, see *Managing Linux NVIDIA Drivers* by Andrew White: https://leanpub.com/managing-linux-nvidia-drivers

## Legal

The NVIDIA name is a trademark of NVIDIA Corporation. This is an independent open-source toolkit and is not affiliated with, endorsed by, or sponsored by NVIDIA Corporation. Content is for educational and diagnostic purposes; review commands before running them on production hardware.

## License

Scripts and documentation are released under the MIT License (see `LICENSE`).
