# Sanitizing GPU Bug Reports Before Sharing Them

Diagnostic archives (`nvidia-bug-report.log.gz` from NVIDIA, or `nv-diag.sh` bundles) are meant to help a vendor or maintainer reproduce your issue. They also leak identifying details if posted raw to a public GitHub issue or forum.

## What typically appears in raw reports

* Hostnames and kernel `Cmdline` (which can include disk UUIDs, usernames, or crypttab references)
* Local IPv4 and IPv6 addresses from `ip addr` or network log lines
* Email addresses inside journal log lines (`@` searches catch many of these)
* `/home/<username>/...` paths, mount points, and internal project directory names
* Loaded proprietary module paths and custom scripts in `/usr/local` or `/home`

## Review before sharing

```bash
zcat nvidia-bug-report.log.gz | less
zcat nvidia-bug-report.log.gz | grep -E 'hostname|Cmdline|@'
```

For `nv-diag.sh` directories, grep across the whole directory:

```bash
grep -rnE 'hostname|Cmdline|@|/home/' ~/nv-diag-report/
```

## Redaction rules that preserve diagnostic value

* Replace hostnames with a stable placeholder like `HOST_A` (keep the same placeholder everywhere so cross-log correlation still works).
* Replace private IPs with `IP_A`, `IP_B` consistently rather than deleting whole lines.
* Remove tokens, keys, or URLs with embedded credentials in environment dumps.
* Leave intact: kernel version, driver version, GPU model, Xid lines with timestamps, and PCI link capability lines.

## Browser-based option

The MIT-licensed open-source GPU-Doctor Pro project (`mzl2233/gpu-doctor`) includes a local browser sanitizer for `nvidia-bug-report.log.gz` files. Confirm any third-party sanitizer runs locally in your browser (check the Network panel) before uploading sensitive logs.

## Always attach context alongside a clean report

* Exact kernel version (`uname -r`) and driver version (`modinfo -F version nvidia`)
* GPU model and whether Secure Boot is enabled
* Exact reproduction steps and whether the failure followed a kernel or driver update
* Honest note of any power-limit change, undervolt, or overclock (and whether you retested with stock settings)
