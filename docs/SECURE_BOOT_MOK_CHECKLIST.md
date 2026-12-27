# Secure Boot and MOK Survival Checklist (Linux NVIDIA Modules)

Module signing problems often look exactly like broken driver builds: the module compiles, installs, and still refuses to load under Secure Boot lockdown. Work through these checks in order.

## 1. Read-only state checks

```bash
./bin/mok-audit.sh
mokutil --sb-state
cat /sys/kernel/security/lockdown 2>/dev/null || true
```

What to look for:

* `SecureBoot enabled` plus module rejection or lockdown messages in kernel logs points to a signature or enrollment failure, not a compiler failure.
* `module.sig_enforce=0` on the kernel command line **does not** bypass EFI lockdown mode.
* Enrolled Machine Owner Keys live in the kernel's secondary keyring (`mokutil --list-enrolled` lists subjects). A cert generated on disk only helps once it is enrolled and trusted by the firmware and shim chain.

## 2. Compare signer fields on the exact module that is loaded

```bash
modinfo /lib/modules/$(uname -r)/extra/nvidia/nvidia.ko* | grep -E 'signer|sig_id|srcversion'
cat /sys/module/nvidia/srcversion
```

* A missing `signer:` field means the module file is unsigned.
* A `signer:` value that does not match your enrolled MOK certificate subject means the module was signed with a different or stale key.
* Even when both match, a signed module on disk does not prove the running module in memory is that file: always compare `srcversion` (`./bin/nvidia-srcversion-audit.sh`).

## 3. Watch out for custom module loader overrides

Some signing setups hijack module loading with `install` lines in `/etc/modprobe.d/` pointing at scripts under `/var/lib`:

```text
install nvidia /usr/bin/bash /var/lib/nvidia-signed/load.sh
```

Why these are fragile:

* Hardcoded `insmod` calls bypass `depmod` and `modprobe` dependency ordering and drop `/etc/modprobe.d` `options` settings.
* Fallback directories without a matching kernel-version subdirectory can load last kernel's modules after a kernel upgrade, causing `vermagic` mismatches or partial module-set mixes.
* Scripts under `/var/lib` often lack executable SELinux entrypoint labels, which is why loaders invoke `/usr/bin/bash` explicitly.

Audit these with `mok-audit.sh` and prefer standard package-managed signing (akmods/MOK or dkms) with `depmod` over custom `insmod` loaders.

## 4. Field checklist (from Chapter 6)

- Check `mokutil --sb-state` before debugging any "module won't load" case with Secure Boot machines.
- Confirm `akmods-keygen.service` exists and that its cert is enrolled: `mokutil --list-enrolled`.
- Never reboot away a pending MOK enrollment without writing down the enrollment password.
- After signing, verify with `modinfo -F signer` and cross-check srcversion against loaded modules.
- Treat `install` overrides pointing at `/var/lib` scripts as debt: audit vermagic of every fallback module and migrate back to akmods+depmod.
- Remember `module.sig_enforce=0` cannot bypass lockdown; sign and enroll, or disable Secure Boot in firmware.
- Keep SSH and a GRUB previous-kernel entry as recovery paths before changing anything in the signing chain.

## 5. Safe recovery posture before changing signing state

* Keep SSH access and a previous kernel entry in GRUB or systemd-boot before touching Secure Boot or signing configuration.
* Never reboot away a pending MOK enrollment screen without writing down the enrollment password you chose.
* Test on one non-production machine first. Kernel updates on Fedora-family systems can race with `akmods` builds; verify modules exist for the exact target `uname -r` before rebooting into a new kernel.
