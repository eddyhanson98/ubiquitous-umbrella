#!/bin/bash
set -euo pipefail

# =============================================================================
# Qwen3-Coder-480B-A35B on 2x MI300X
# Clone repo, run this script. That's it.
# =============================================================================

# --- Defaults (override via env vars in pod template) ---
export MODEL_ID="${MODEL_ID:-Qwen/Qwen3-Coder-480B-A35B-Instruct-FP8}"
export TENSOR_PARALLEL_SIZE="${TENSOR_PARALLEL_SIZE:-2}"
export MAX_MODEL_LEN="${MAX_MODEL_LEN:-65536}"
export GPU_MEMORY_UTILIZATION="${GPU_MEMORY_UTILIZATION:-0.92}"
export PORT="${PORT:-8000}"
export MODEL_CACHE="${MODEL_CACHE:-/workspace/models}"

# ROCm + vLLM optimizations for MI300X MoE
export PYTORCH_TUNABLEOP_ENABLED=1
export VLLM_USE_TRITON_FLASH_ATTN=0
export VLLM_ROCM_USE_AITER=0          # MoE regression workaround
export MIOPEN_USER_DB_PATH=/workspace/miopen
export MIOPEN_FIND_MODE=FAST
export SAFETENSORS_FAST_GPU=1
export HF_HUB_ENABLE_HF_TRANSFER=1

echo "============================================="
echo " Qwen3-Coder-480B-A35B on MI300X"
echo " vLLM + ROCm | FP8 | TP=${TENSOR_PARALLEL_SIZE}"
echo "============================================="

# --- Install fast downloader ---
pip install --no-cache-dir hf_transfer 2>/dev/null || true

# --- GPU Detection ---
echo ""
echo "[1/4] Detecting GPUs..."
if command -v rocm-smi &>/dev/null; then
    rocm-smi --showid --showtemp --showmeminfo vram 2>/dev/null || true
fi

# --- Model Download ---
mkdir -p "${MODEL_CACHE}" "${MIOPEN_USER_DB_PATH}"

echo ""
echo "[2/4] Checking model cache..."
if python3 -c "
from huggingface_hub import try_to_load_from_cache
result = try_to_load_from_cache('${MODEL_ID}', 'config.json', cache_dir='${MODEL_CACHE}')
assert result is not None
" 2>/dev/null; then
    echo "  Model found in cache"
else
    echo "  Downloading ${MODEL_ID} (~250GB)..."
    echo "  This takes 15-30 min on datacenter bandwidth."
    python3 -c "
from huggingface_hub import snapshot_download
import os
snapshot_download(
    '${MODEL_ID}',
    cache_dir='${MODEL_CACHE}',
    token=os.environ.get('HF_TOKEN'),
    resume_download=True,
)
print('  Download complete!')
"
fi

# --- Launch ---
echo ""
echo "[3/4] Launching vLLM on port ${PORT}..."
echo "  API: http://0.0.0.0:${PORT}/v1"
echo "============================================="

exec python3 -m vllm.entrypoints.openai.api_server \
    --model "${MODEL_ID}" \
    --download-dir "${MODEL_CACHE}" \
    --tensor-parallel-size "${TENSOR_PARALLEL_SIZE}" \
    --quantization fp8 \
    --kv-cache-dtype fp8 \
    --dtype float16 \
    --max-model-len "${MAX_MODEL_LEN}" \
    --gpu-memory-utilization "${GPU_MEMORY_UTILIZATION}" \
    --enable-auto-tool-choice \
    --tool-call-parser qwen3_coder \
    --enable-expert-parallel \
    --swap-space 16 \
    --disable-log-requests \
    --host 0.0.0.0 \
    --port "${PORT}" \
    --served-model-name qwen3-coder \
    ${EXTRA_VLLM_ARGS:-}
