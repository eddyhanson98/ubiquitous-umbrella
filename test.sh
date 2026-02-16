#!/bin/bash
# =============================================================================
# Quick test: verify vLLM is serving and responsive
# Run after start.sh has the server up
# =============================================================================

PORT="${PORT:-8000}"
BASE="http://localhost:${PORT}"

echo "Testing vLLM server at ${BASE}..."
echo ""

# Health check
echo "[1] Health check..."
if curl -sf "${BASE}/health" > /dev/null 2>&1; then
    echo "    OK"
else
    echo "    FAIL - server not responding"
    exit 1
fi

# Model list
echo "[2] Available models..."
curl -s "${BASE}/v1/models" | python3 -m json.tool 2>/dev/null || echo "    Could not parse response"
echo ""

# Test completion
echo "[3] Test completion..."
curl -s "${BASE}/v1/chat/completions" \
    -H "Content-Type: application/json" \
    -d '{
        "model": "qwen3-coder",
        "messages": [{"role": "user", "content": "Write a hello world in Dart"}],
        "max_tokens": 256,
        "temperature": 0.7,
        "top_p": 0.8
    }' | python3 -m json.tool 2>/dev/null

echo ""
echo "Done. If you see Dart code above, you're good to go."
