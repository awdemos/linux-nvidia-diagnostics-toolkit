#!/usr/bin/env bash
# cuda-audit.sh - read-only CUDA stack audit
echo "== driver =="; nvidia-smi --query-gpu=name,driver_version --format=csv
nvidia-smi | grep -i "CUDA Version" || true
echo "== kernel module =="; modinfo -F version nvidia 2>/dev/null
echo "== toolkit =="; command -v nvcc >/dev/null && nvcc --version | tail -1 || echo "no nvcc (fine for prebuilt wheels)"
echo "== driver API lib =="; for p in /usr/lib64/libcuda.so.1 /usr/lib/x86_64-linux-gnu/libcuda.so.1; do [ -e "$p" ] && ls -la "$p"; done
echo "== env pitfalls =="; env | grep -E 'CUDA_VISIBLE|LD_LIBRARY_PATH|CUDA_CACHE|CUDA_FORCE_PTX' || echo "(none set)"
echo "== python stack =="
python3 - <<'EOF' 2>/dev/null || echo "torch not installed or CUDA device unavailable in system python"
import torch
assert torch.cuda.is_available(), "torch.cuda.is_available() is False"
print("torch cuda:", torch.version.cuda)
print("device:", torch.cuda.get_device_name(0), torch.cuda.get_device_capability(0))
print("arch list:", torch.cuda.get_arch_list())
EOF
echo "== JIT cache =="; du -sh ~/.nv/ComputeCache 2>/dev/null || echo "(no cache dir)"
