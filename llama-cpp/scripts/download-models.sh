#!/bin/bash
##############################################################################
# Model Download Script
# Downloads GGUF models from HuggingFace
##############################################################################

set -e

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] ERROR:${NC} $1"
    exit 1
}

# Default values
MODEL_DIR="${MODEL_DIR:-/workspace/models}"
MODEL_REPO="${MODEL_REPO:-BasedBase/Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2}"
MODEL_FILE="${MODEL_FILE:-Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2-Q4_K_M.gguf}"

# Create model directory
mkdir -p "${MODEL_DIR}"

##############################################################################
# Download Model
##############################################################################

MODEL_PATH="${MODEL_DIR}/${MODEL_FILE}"

if [ -f "${MODEL_PATH}" ]; then
    log "Model already exists: ${MODEL_FILE}"
    log "Size: $(du -h ${MODEL_PATH} | cut -f1)"
else
    log "📥 Downloading model..."
    log "Repository: ${MODEL_REPO}"
    log "File: ${MODEL_FILE}"
    log "Destination: ${MODEL_DIR}"
    log "Note: This model will be used for both chat and autocomplete"
    
    huggingface-cli download "${MODEL_REPO}" \
        "${MODEL_FILE}" \
        --local-dir "${MODEL_DIR}" \
        --local-dir-use-symlinks False || error "Failed to download model"
    
    log "✅ Model downloaded!"
    log "Size: $(du -h ${MODEL_PATH} | cut -f1)"
fi

##############################################################################
# Summary
##############################################################################

echo ""
log "📊 Model directory: ${MODEL_DIR}"
log "Total size: $(du -sh ${MODEL_DIR} | cut -f1)"
echo ""
log "Models:"
ls -lh "${MODEL_DIR}"/*.gguf 2>/dev/null || echo "  No GGUF models found"
echo ""
log "✅ Download complete!"
