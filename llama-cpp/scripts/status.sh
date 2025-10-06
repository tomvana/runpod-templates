#!/bin/bash
echo "═══════════════════════════════════════════════════════════════"
echo "  llama.cpp Server Status"
echo "═══════════════════════════════════════════════════════════════"
echo ""

if pgrep -f "llama-server.*${SERVER_PORT}" > /dev/null; then
    echo "✓ llama.cpp Server (port ${SERVER_PORT}): RUNNING"
else
    echo "✗ llama.cpp Server (port ${SERVER_PORT}): NOT RUNNING"
fi

echo ""
echo "GPU Status:"
nvidia-smi --query-gpu=name,utilization.gpu,memory.used,memory.total --format=csv,noheader
echo ""
echo "Model in ${MODEL_DIR}:"
ls -lh ${MODEL_DIR}/*.gguf 2>/dev/null || echo "  (no models downloaded yet)"
