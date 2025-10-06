#!/bin/bash
##############################################################################
# llama.cpp Server Startup Script for RunPod
# This script handles model download and server initialization
# Uses single Qwen model for both chat and autocomplete endpoints
# FIXED: Handles RunPod's non-standard GPU device numbering
##############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

log() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] WARNING:${NC} $1"
}

error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] ERROR:${NC} $1"
}

section() {
    echo ""
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${MAGENTA}  $1${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
    echo ""
}

##############################################################################
# Fix GPU Device Numbering
##############################################################################

section "GPU Device Detection"

# CRITICAL: RunPod pods may have GPU at /dev/nvidia[1-9] instead of nvidia0
# Create symlink before anything else to ensure CUDA works properly

if nvidia-smi &> /dev/null; then
    ACTUAL_GPU_DEVICE=$(ls /dev/nvidia[0-9] 2>/dev/null | grep -o '[0-9]$' | head -n1)
    
    if [ ! -z "$ACTUAL_GPU_DEVICE" ]; then
        log "Found GPU at /dev/nvidia${ACTUAL_GPU_DEVICE}"
        
        if [ "$ACTUAL_GPU_DEVICE" != "0" ]; then
            if [ ! -e /dev/nvidia0 ]; then
                log "Creating symlink: /dev/nvidia0 -> /dev/nvidia${ACTUAL_GPU_DEVICE}"
                ln -sf /dev/nvidia${ACTUAL_GPU_DEVICE} /dev/nvidia0 || warn "Failed to create symlink (may need root)"
            else
                log "/dev/nvidia0 already exists"
            fi
        fi
        
        # Verify GPU is accessible
        GPU_NAME=$(nvidia-smi --query-gpu=name --format=csv,noheader | head -n1)
        log "GPU: ${GPU_NAME}"
    else
        warn "No GPU device files found"
    fi
else
    warn "nvidia-smi not available"
fi

##############################################################################
# Generate API Key if not set
##############################################################################

if [ -z "${API_KEY}" ]; then
    API_KEY="sk-runpod-llama-$(openssl rand -hex 16)"
    warn "No API_KEY environment variable set"
    warn "Generated random API key: ${API_KEY}"
    warn "Set API_KEY environment variable in RunPod to use a custom key"
    
    # Save API key to file for easy retrieval
    echo "${API_KEY}" > /workspace/API_KEY.txt
    chmod 600 /workspace/API_KEY.txt
    warn "API key saved to: /workspace/API_KEY.txt"
    echo ""
fi

##############################################################################
# Display Environment Information
##############################################################################

section "llama.cpp RunPod Startup"

log "Environment:"
log "  MODEL: ${MODEL_REPO}/${MODEL_FILE}"
log "  SERVER_PORT: ${SERVER_PORT}"
log "  API_KEY: ${API_KEY:0:20}... (truncated)"
if nvidia-smi &> /dev/null; then
    log "  GPU: $(nvidia-smi --query-gpu=name --format=csv,noheader | head -n1)"
fi

##############################################################################
# Download Model if Needed
##############################################################################

section "Checking Model"

MODEL_PATH="${MODEL_DIR}/${MODEL_FILE}"

# Download model if not exists
if [ ! -f "${MODEL_PATH}" ]; then
    log "📥 Downloading model..."
    log "Repository: ${MODEL_REPO}"
    log "File: ${MODEL_FILE}"
    log "Size: ~20GB (this will take 5-10 minutes)"
    
    huggingface-cli download "${MODEL_REPO}" \
        "${MODEL_FILE}" \
        --local-dir "${MODEL_DIR}" \
        --local-dir-use-symlinks False
    
    log "✅ Model downloaded!"
else
    log "✓ Model already exists"
fi

log "Model size: $(du -h ${MODEL_PATH} | cut -f1)"

##############################################################################
# Start Server
##############################################################################

section "Starting Server"

log "Starting llama.cpp server on port ${SERVER_PORT}..."
log "This single server provides:"
log "  - Chat completions (/v1/chat/completions)"
log "  - Text completions (/v1/completions) - for autocomplete"
log "  - Embeddings (/v1/embeddings)"
log ""

# Start server in background
/workspace/scripts/start-server.sh > /workspace/logs/server.log 2>&1 &
SERVER_PID=$!
log "Server PID: ${SERVER_PID}"

# Wait for server to initialize
sleep 5

##############################################################################
# Display Status and Connection Info
##############################################################################

section "Startup Complete"

# Check server status
if pgrep -f "llama-server.*${SERVER_PORT}" > /dev/null; then
    log "✅ llama.cpp server is running"
else
    error "Server failed to start. Check /workspace/logs/server.log"
    exit 1
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}Connection Information:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"

if [ ! -z "$RUNPOD_POD_ID" ]; then
    SERVER_URL="https://${RUNPOD_POD_ID}-${SERVER_PORT}.proxy.runpod.net"
    echo -e "${GREEN}Server URL:${NC}      ${SERVER_URL}"
    echo ""
    echo -e "${BLUE}API Endpoints:${NC}"
    echo -e "  Chat:          ${SERVER_URL}/v1/chat/completions"
    echo -e "  Autocomplete:  ${SERVER_URL}/v1/completions"
    echo -e "  Embeddings:    ${SERVER_URL}/v1/embeddings"
    echo -e "  Models:        ${SERVER_URL}/v1/models"
    echo ""
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}⚠️  IMPORTANT - API KEY:${NC}"
    echo -e "${GREEN}${API_KEY}${NC}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}💾 Saved to: /workspace/API_KEY.txt${NC}"
    echo -e "${YELLOW}📋 Retrieve anytime: /workspace/scripts/show-api-key.sh${NC}"
else
    SERVER_URL="http://localhost:${SERVER_PORT}"
    echo -e "${GREEN}Server URL:${NC}      ${SERVER_URL}"
    echo ""
    echo -e "${BLUE}API Endpoints:${NC}"
    echo -e "  Chat:          ${SERVER_URL}/v1/chat/completions"
    echo -e "  Autocomplete:  ${SERVER_URL}/v1/completions"
    echo -e "  Embeddings:    ${SERVER_URL}/v1/embeddings"
    echo -e "  Models:        ${SERVER_URL}/v1/models"
    echo ""
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}⚠️  IMPORTANT - API KEY:${NC}"
    echo -e "${GREEN}${API_KEY}${NC}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${YELLOW}💾 Saved to: /workspace/API_KEY.txt${NC}"
    echo -e "${YELLOW}📋 Retrieve anytime: /workspace/scripts/show-api-key.sh${NC}"
fi

echo ""
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}Useful Commands:${NC}"
echo -e "${CYAN}═══════════════════════════════════════════════════════════════${NC}"
echo "  Show API key:    /workspace/scripts/show-api-key.sh"
echo "  Check status:    /workspace/scripts/status.sh"
echo "  View logs:       tail -f /workspace/logs/server.log"
echo "  Stop server:     /workspace/scripts/stop-server.sh"
echo "  Test API:        /workspace/scripts/test-api.sh"
echo ""

log "🎉 llama.cpp server is ready!"
log "💡 Single server handles both chat and autocomplete requests"
log "   - Use /v1/chat/completions for conversational AI"
log "   - Use /v1/completions for code autocomplete"
log "   - 32K context window, 8 concurrent slots"

# Keep script running if FOREGROUND=true
if [ "${FOREGROUND}" = "true" ] || [ "${FOREGROUND}" = "1" ]; then
    log "Running in foreground mode (FOREGROUND=true)"
    tail -f /workspace/logs/server.log
fi