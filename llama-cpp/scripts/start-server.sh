#!/bin/bash
##############################################################################
# Start llama.cpp Server with Automatic GPU Device Detection
# Handles RunPod's non-standard GPU device numbering (nvidia0-nvidia9)
##############################################################################

set -e

MODEL_PATH="${MODEL_DIR}/${MODEL_FILE}"

# Set default API key if not provided
if [ -z "${API_KEY}" ]; then
    API_KEY="sk-runpod-llama-$(openssl rand -hex 16)"
    echo "⚠️  No API_KEY set, generated: ${API_KEY}"
    echo "   Set API_KEY environment variable to use a custom key"
fi

##############################################################################
# GPU Device Detection and Symlink Creation
##############################################################################

# CRITICAL: RunPod pods may have GPU at /dev/nvidia[1-9] instead of nvidia0
# CUDA/PyTorch expect /dev/nvidia0, so we create a symlink if needed

GPU_AVAILABLE=false
GPU_LAYERS=0
SLOTS=2

if nvidia-smi &> /dev/null; then
    echo "🔍 Detecting GPU device..."
    
    # Find any nvidia device file (nvidia0 through nvidia9)
    ACTUAL_GPU_DEVICE=$(ls /dev/nvidia[0-9] 2>/dev/null | grep -o '[0-9]$' | head -n1)
    
    if [ ! -z "$ACTUAL_GPU_DEVICE" ]; then
        echo "   Found GPU at /dev/nvidia${ACTUAL_GPU_DEVICE}"
        
        # If GPU is not at nvidia0, create symlink
        if [ "$ACTUAL_GPU_DEVICE" != "0" ]; then
            if [ ! -e /dev/nvidia0 ]; then
                echo "   Creating symlink: /dev/nvidia0 -> /dev/nvidia${ACTUAL_GPU_DEVICE}"
                ln -sf /dev/nvidia${ACTUAL_GPU_DEVICE} /dev/nvidia0
            else
                echo "   /dev/nvidia0 already exists (may be from previous run)"
            fi
        fi
        
        # Unset CUDA_VISIBLE_DEVICES to use default (nvidia0)
        unset CUDA_VISIBLE_DEVICES
        
        # Verify CUDA can actually access the GPU
        if python3 -c "import torch; exit(0 if torch.cuda.is_available() else 1)" 2>/dev/null; then
            GPU_AVAILABLE=true
            GPU_INFO=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n1)
            GPU_LAYERS=99
            SLOTS=8
            echo "   ✅ GPU accessible via CUDA: ${GPU_INFO}"
        else
            echo "   ⚠️  GPU found but CUDA/PyTorch cannot access it"
            echo "      Falling back to CPU mode"
            GPU_INFO="CPU only (GPU detected but not accessible)"
        fi
    else
        echo "   ⚠️  No GPU device files found in /dev/nvidia[0-9]"
        echo "      Running in CPU mode"
        GPU_INFO="CPU only (no device files)"
    fi
else
    echo "⚠️  nvidia-smi not found - running in CPU mode"
    GPU_INFO="CPU only (nvidia-smi not available)"
fi

##############################################################################
# Display Server Configuration
##############################################################################

echo ""
echo "🚀 Starting llama.cpp Server"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Model:       ${MODEL_FILE}"
echo "Port:        ${SERVER_PORT}"
echo "Context:     32,768 tokens"
echo "Hardware:    ${GPU_INFO}"
echo "GPU Layers:  ${GPU_LAYERS}"
echo "Threads:     ${OMP_NUM_THREADS}"
echo "Slots:       ${SLOTS} (concurrent requests)"
echo "API Key:     ${API_KEY:0:15}..."
if [ ! -z "$ACTUAL_GPU_DEVICE" ]; then
    echo "GPU Device:  /dev/nvidia${ACTUAL_GPU_DEVICE}"
    if [ "$ACTUAL_GPU_DEVICE" != "0" ]; then
        echo "             (symlinked to /dev/nvidia0 for CUDA)"
    fi
fi
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "API Endpoints:"
echo "  - Chat completions: /v1/chat/completions"
echo "  - Text completions: /v1/completions"
echo "  - Embeddings:       /v1/embeddings"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

##############################################################################
# Start llama.cpp Server
##############################################################################

cd ${LLAMACPP_DIR}/build/bin

exec ./llama-server \
    -m "${MODEL_PATH}" \
    --host 0.0.0.0 \
    --port ${SERVER_PORT} \
    --alias "qwen3-coder" \
    --api-key "${API_KEY}" \
    -ngl ${GPU_LAYERS} \
    -c 32768 \
    -t ${OMP_NUM_THREADS} \
    --log-disable \
    --metrics