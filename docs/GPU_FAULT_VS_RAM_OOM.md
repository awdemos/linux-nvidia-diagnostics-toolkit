# GPU Fault vs Host RAM Exhaustion: Triage Guide

A large share of reports that look like "a dying GPU" are actually host memory exhaustion. The desktop freezes or tabs crash and turn black, and a compositor stall during swap reclaim feels like a GPU failure even when the NVIDIA driver log is completely clean.

## Classification table (from Chapter 23)

| Evidence | Verdict | Next step |
|---|---|---|
| `NVRM: Xid` in `journalctl -k` | GPU/driver fault | Chapter 23 Xid workflows above |
| `systemd-oomd ... memory pressure ... > 80%` | cgroup/PSI kill, host RAM | Find the slice hog; cap it with `MemoryMax` |
| `Out of memory: Killed process` | Kernel global OOM | Find max `anon-rss` offender; add limits/swap discipline |
| Black screen, no Xid, modeset messages | Compositor/DRMS modeset failure | Chapter 7/8 modeset troubleshooting |
| Clean logs, everything just slow | Swap/reclaim storm | `vmstat`, `memory.stat`, PSI `/proc/pressure/memory` |

## How to distinguish the three killers

### 1. NVIDIA Xid events

Look for `NVRM: Xid` in `journalctl -k`. Xid codes are clues, not verdicts by themselves. Pair the code number with what triggered it (compute launch, display modeset, PCIe error, power transition) and check PCIe link state with `./bin/pci-gpu-audit.sh`.

### 2. systemd-oomd PSI kills

`systemd-oomd` kills a cgroup when memory pressure stays above its configured threshold for a sustained window, even when an individual victim process inside that cgroup is using modest RAM. Seeing a small process in the OOM message does **not** clear host RAM pressure: check the parent slice's memory usage and `MemoryMax` or `MemoryHigh` limits.

### 3. Kernel global OOM kills

Look for `Out of memory: Killed process ... total-vm:... anon-rss:...`. Check `anon-rss` (anonymous RSS) of the killed process and its siblings. Large unbounded jobs (LLM inference buffers, large Rust builds with high `-j` parallelism, browser tabs with runaway allocators) are common offenders.

## Run the classifier

```bash
./bin/gpu-triage.py --since "10 min ago"
echo "exit code: $?"
```

Exit codes: `0` no recent fault/OOM match, `1` Xid events, `2` systemd-oomd pressure kill, `3` kernel OOM kill, `4` modeset/reset messages without Xid.

## Low-friction checks when everything is just slow

If `gpu-triage.py` returns 0 but the desktop stutters or black screens briefly:

* Check swap pressure and reclaim activity (`vmstat 1` and `/proc/pressure/memory`).
* Check `/sys/fs/cgroup/memory.stat` or user slice stats for high `pgscan`/`pgsteal` activity relative to allocation rate.
* Retest with factory GPU clocks before blaming the driver if any overclock or undervolt is applied.
