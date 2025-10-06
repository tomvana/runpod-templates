#!/bin/bash
##############################################################################
# Build Script for llama.cpp RunPod Template
# Handles building and pushing Docker images with proper tagging
##############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] ERROR:${NC} $1"
    exit 1
}

##############################################################################
# Configuration
##############################################################################

DOCKER_REPO="tomvana/runpod-templates"
LLAMA_CPP_BUILD="b6680"  # Update this for new llama.cpp versions
CUDA_VERSION="12.4"
DATE=$(date +%Y%m%d)

# Generate tag following convention: llamacpp<version>-cuda<cuda_version>-<date>
TAG="llamacpp${LLAMA_CPP_BUILD}-cuda${CUDA_VERSION}-${DATE}"
FULL_IMAGE="${DOCKER_REPO}:${TAG}"
LATEST_IMAGE="${DOCKER_REPO}:latest"

##############################################################################
# Parse Arguments
##############################################################################

PUSH=false
PLATFORM="linux/amd64"
NO_CACHE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --push)
            PUSH=true
            shift
            ;;
        --no-cache)
            NO_CACHE="--no-cache"
            shift
            ;;
        --platform)
            PLATFORM="$2"
            shift 2
            ;;
        --build)
            LLAMA_CPP_BUILD="$2"
            TAG="llamacpp${LLAMA_CPP_BUILD}-cuda${CUDA_VERSION}-${DATE}"
            FULL_IMAGE="${DOCKER_REPO}:${TAG}"
            shift 2
            ;;
        --help|-h)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --push              Push image to Docker Hub after build"
            echo "  --no-cache          Build without using cache"
            echo "  --platform PLATFORM Set build platform (default: linux/amd64)"
            echo "  --build VERSION     Set llama.cpp build version (default: ${LLAMA_CPP_BUILD})"
            echo "  --help, -h          Show this help message"
            echo ""
            echo "Examples:"
            echo "  $0                          # Build only"
            echo "  $0 --push                   # Build and push"
            echo "  $0 --build b4500 --push    # Build specific version and push"
            exit 0
            ;;
        *)
            error "Unknown option: $1. Use --help for usage information."
            ;;
    esac
done

##############################################################################
# Display Build Information
##############################################################################

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${YELLOW}  llama.cpp RunPod Template - Build Script${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
log "Build Configuration:"
log "  Image:         ${FULL_IMAGE}"
log "  llama.cpp:     ${LLAMA_CPP_BUILD}"
log "  CUDA:          ${CUDA_VERSION}"
log "  Platform:      ${PLATFORM}"
log "  Push:          ${PUSH}"
log "  No Cache:      ${NO_CACHE:-(using cache)}"
echo ""

##############################################################################
# Pre-build Checks
##############################################################################

log "Running pre-build checks..."

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    error "Docker is not running. Please start Docker and try again."
fi

# Check if buildx is available
if ! docker buildx version > /dev/null 2>&1; then
    error "Docker buildx is not available. Please update Docker to a newer version."
fi

# Check if Dockerfile exists
if [ ! -f "Dockerfile" ]; then
    error "Dockerfile not found in current directory."
fi

# Check if scripts directory exists
if [ ! -d "scripts" ]; then
    error "scripts/ directory not found. Please create required scripts first."
fi

# Check required scripts
REQUIRED_SCRIPTS=(
    "scripts/start-servers.sh"
    "scripts/download-models.sh"
    "scripts/health-check.sh"
)

for script in "${REQUIRED_SCRIPTS[@]}"; do
    if [ ! -f "$script" ]; then
        error "Required script not found: $script"
    fi
done

log "✓ All pre-build checks passed"

##############################################################################
# Build Image
##############################################################################

echo ""
log "Starting Docker build..."
log "This may take 15-20 minutes for first build (compiling llama.cpp)"
echo ""

docker buildx build \
    --platform ${PLATFORM} \
    --build-arg LLAMA_CPP_VERSION=${LLAMA_CPP_BUILD} \
    ${NO_CACHE} \
    -t ${FULL_IMAGE} \
    -t ${LATEST_IMAGE} \
    --load \
    . || error "Docker build failed"

log "✅ Build successful!"

##############################################################################
# Display Image Information
##############################################################################

echo ""
log "Image Information:"
docker images ${DOCKER_REPO} --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}" | head -n 5
echo ""

##############################################################################
# Push to Docker Hub
##############################################################################

if [ "$PUSH" = true ]; then
    echo ""
    log "Pushing images to Docker Hub..."
    
    # Check if logged in to Docker Hub
    if ! docker info 2>/dev/null | grep -q "Username:"; then
        log "Not logged in to Docker Hub. Please login:"
        docker login || error "Docker login failed"
    fi
    
    log "Pushing ${FULL_IMAGE}..."
    docker push ${FULL_IMAGE} || error "Failed to push ${FULL_IMAGE}"
    
    log "Pushing ${LATEST_IMAGE}..."
    docker push ${LATEST_IMAGE} || error "Failed to push ${LATEST_IMAGE}"
    
    log "✅ Images pushed successfully!"
else
    echo ""
    log "Images built locally (use --push to push to Docker Hub)"
fi

##############################################################################
# Summary
##############################################################################

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Build Complete!${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
log "Tagged Images:"
log "  ${FULL_IMAGE}"
log "  ${LATEST_IMAGE}"
echo ""

if [ "$PUSH" = true ]; then
    log "Images available at:"
    log "  https://hub.docker.com/r/${DOCKER_REPO}/tags"
    echo ""
    log "To use in RunPod, set container image to:"
    log "  ${FULL_IMAGE}"
else
    log "To push these images to Docker Hub, run:"
    log "  $0 --push"
    echo ""
    log "To test locally, run:"
    log "  docker run --gpus all -p 8000:8000 -p 8001:8001 ${FULL_IMAGE}"
fi

echo ""
log "🎉 Done!"
echo ""