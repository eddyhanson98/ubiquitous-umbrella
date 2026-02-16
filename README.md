# qwen3-coder-mi300x

Run **Qwen3-Coder-480B-A35B-Instruct-FP8** on 2x AMD MI300X via vLLM. No custom Docker build needed — uses the official `vllm/vllm-openai-rocm` image.

## Requirements

- 2x AMD Instinct MI300X (384GB total VRAM)
- 300GB+ persistent storage for model weights
- HuggingFace token (set as `HF_TOKEN`)

## Pod Template Setup

| Setting | Value |
|---|---|
| **Image** | `vllm/vllm-openai-rocm:latest` |
| **GPU** | MI300X x2 |
| **Volume** | 350GB at `/workspace/models` |
| **HTTP Port** | 8000 |
| **Start Command** | See below |

### Start Command

```bash
bash -c "apt-get update && apt-get install -y git && git clone https://github.com/YOUR_USER/qwen3-coder-mi300x.git /workspace/deploy && chmod +x /workspace/deploy/start.sh && /workspace/deploy/start.sh"
```

### Environment Variables

| Variable | Default | Notes |
|---|---|---|
| `HF_TOKEN` | *(required)* | HuggingFace access token |
| `MODEL_ID` | `Qwen/Qwen3-Coder-480B-A35B-Instruct-FP8` | |
| `TENSOR_PARALLEL_SIZE` | `2` | Match GPU count |
| `MAX_MODEL_LEN` | `65536` | Reduce if OOM |
| `GPU_MEMORY_UTILIZATION` | `0.92` | |
| `PORT` | `8000` | |
| `EXTRA_VLLM_ARGS` | | Pass additional flags |

## First Boot

Model download (~250GB) takes 15-30 min. Subsequent boots load from volume in ~2-3 min.

## Usage

Once running, the server exposes an OpenAI-compatible API:

```bash
curl http://YOUR_POD_IP:8000/v1/chat/completions \
    -H "Content-Type: application/json" \
    -d '{
        "model": "qwen3-coder",
        "messages": [{"role": "user", "content": "Fix this null safety error in my Flutter widget"}],
        "max_tokens": 4096,
        "temperature": 0.7
    }'
```

Works with Claude Code, Cline, Continue, or any OpenAI SDK client.

## Files

```
├── start.sh    # GPU detect → model download → launch vLLM
├── test.sh     # Verify server is working
└── README.md
```

## Sampling Params (Qwen recommended)

- `temperature`: 0.7
- `top_p`: 0.8
- `top_k`: 20  
- `repetition_penalty`: 1.05
