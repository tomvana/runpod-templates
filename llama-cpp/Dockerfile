##############################################################################
# llama.cpp + CUDA (RunPod-Optimized, dual-arch 86/89)
#
# - Builds llama.cpp with CUDA support for both Ampere (86) and Ada (89)
# - Uses Ninja, ccache, Release mode
# - Compatible with RunPod base image and your startup scripts
# - FIXED: Handles RunPod's non-standard GPU device numbering (/dev/nvidia[0-9])
##############################################################################

FROM runpod/pytorch:2.4.0-py3.11-cuda12.4.1-devel-ubuntu22.04

# -----------------------------
# Build arguments
# -----------------------------
ARG LLAMA_CPP_VERSION=b6680
ARG CUDA_ARCH="86;89"
ARG DEBIAN_FRONTEND=noninteractive

# -----------------------------
# Labels
# -----------------------------
LABEL maintainer="tomvana"
LABEL description="llama.cpp server with CUDA support for both Ampere (86) and Ada (89)"
LABEL llama.cpp.version="${LLAMA_CPP_VERSION}"
LABEL llama.cpp.repo="https://github.com/ggml-org/llama.cpp"
LABEL cuda.version="12.4.1"
LABEL pytorch.version="2.4.0"
LABEL runpod.gpu_fix="Handles nvidia device numbering via symlinks"

# -----------------------------
# Environment
# -----------------------------
ENV LLAMA_CPP_VERSION=${LLAMA_CPP_VERSION}
ENV CUDA_ARCH=${CUDA_ARCH}
ENV MODEL_DIR=/workspace/models
ENV LLAMACPP_DIR=/workspace/llama.cpp
ENV PYTHONUNBUFFERED=1
ENV DEBIAN_FRONTEND=noninteractive

# Default model configuration (override at runtime if needed)
ENV MODEL_REPO="BasedBase/Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2"
ENV MODEL_FILE="Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2-Q4_K_M.gguf"

# Server config
ENV SERVER_PORT=8000
ENV API_KEY=""

# Performance tuning
ENV CUDA_VISIBLE_DEVICES=all
ENV OMP_NUM_THREADS=8

# ccache config (for faster rebuilds)
ENV CCACHE_DIR=/root/.ccache
ENV CCACHE_MAXSIZE=5G

# CRITICAL: Add CUDA library paths to LD_LIBRARY_PATH
# Base image only has /usr/local/nvidia/lib*, we need to add CUDA toolkit libs
# NOTE: Do NOT include stubs directory here - it will be added only during build
ENV CUDA_HOME=/usr/local/cuda
ENV PATH=${CUDA_HOME}/bin:${PATH}
ENV LD_LIBRARY_PATH=${CUDA_HOME}/lib64:/usr/local/nvidia/lib:/usr/local/nvidia/lib64:${LD_LIBRARY_PATH}

# -----------------------------
# System dependencies
# -----------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      build-essential \
      git \
      ninja-build \
      cmake \
      ccache \
      libcurl4-openssl-dev \
      ca-certificates \
    ; \
    rm -rf /var/lib/apt/lists/*; \
    apt-get clean

# -----------------------------
# Python dependencies
# -----------------------------
RUN pip install --no-cache-dir --upgrade \
      huggingface-hub[cli] \
      requests \
      aiohttp

# -----------------------------
# Build llama.cpp (CUDA 86+89)
# -----------------------------
RUN set -eux; \
    echo "================================="; \
    echo "Building llama.cpp ${LLAMA_CPP_VERSION}"; \
    echo "CUDA Version: 12.4.1"; \
    echo "CUDA Home: ${CUDA_HOME}"; \
    echo "CUDA Architectures: ${CUDA_ARCH}"; \
    echo "Build System: Ninja + ccache"; \
    echo "Repo: https://github.com/ggml-org/llama.cpp"; \
    echo "================================="; \
    \
    # Verify CUDA is accessible
    echo "Verifying CUDA installation..."; \
    nvcc --version; \
    ls -la ${CUDA_HOME}/lib64/libcudart* || echo "WARNING: libcudart not found"; \
    \
    # CRITICAL: Create libcuda.so.1 symlink in stubs directory
    # The stub library has SONAME=libcuda.so.1, but only libcuda.so exists
    # This causes linker errors when linking executables against CUDA libraries
    echo "Creating libcuda.so.1 symlink for build-time linking..."; \
    ln -sf libcuda.so ${CUDA_HOME}/lib64/stubs/libcuda.so.1; \
    ls -la ${CUDA_HOME}/lib64/stubs/libcuda*; \
    \
    git clone https://github.com/ggml-org/llama.cpp "${LLAMACPP_DIR}"; \
    cd "${LLAMACPP_DIR}"; \
    if [ "${LLAMA_CPP_VERSION}" != "main" ]; then git checkout "${LLAMA_CPP_VERSION}"; fi; \
    \
    mkdir -p build && cd build; \
    \
    # Add stubs to library path ONLY for the build process
    export LD_LIBRARY_PATH=${CUDA_HOME}/lib64/stubs:${LD_LIBRARY_PATH}; \
    \
    cmake -G Ninja .. \
      -DGGML_CUDA=ON \
      -DCMAKE_CUDA_ARCHITECTURES="${CUDA_ARCH}" \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_C_COMPILER_LAUNCHER=ccache \
      -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
      -DGGML_NATIVE=OFF \
      -DCMAKE_CUDA_FLAGS="-allow-unsupported-compiler" \
    ; \
    \
    ninja llama-server llama-cli; \
    \
    test -f bin/llama-server || (echo "ERROR: llama-server not found!" && exit 1); \
    test -f bin/llama-cli    || (echo "ERROR: llama-cli not found!" && exit 1); \
    \
    echo "================================="; \
    echo "Verifying CUDA linkage..."; \
    ldd bin/llama-server | grep -E "(cuda|nvidia)" || echo "WARNING: No CUDA libraries linked"; \
    echo "================================="; \
    echo "✅ llama.cpp build successful!"; \
    echo "================================="

# -----------------------------
# Directory structure
# -----------------------------
RUN set -eux; \
    mkdir -p \
      "${MODEL_DIR}" \
      /workspace/logs \
      /workspace/scripts \
      /workspace/config

# -----------------------------
# Copy scripts (if provided)
# -----------------------------
COPY scripts/ /workspace/scripts/
RUN set -eux; chmod +x /workspace/scripts/*.sh || true

# -----------------------------
# RunPod GPU Device Fix
# -----------------------------
# NOTE: RunPod pods may have GPU at /dev/nvidia[1-9] instead of nvidia0
# CUDA/PyTorch expect /dev/nvidia0, so startup scripts create symlinks automatically
# This is handled in start-server.sh and start-servers.sh at runtime

# -----------------------------
# Healthcheck
# -----------------------------
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
  CMD /workspace/scripts/health-check.sh || exit 1

# -----------------------------
# Expose ports
# -----------------------------
EXPOSE 8000 8888 22

# -----------------------------
# Working directory
# -----------------------------
WORKDIR /workspace

# -----------------------------
# Startup (delegated to RunPod start.sh)
# -----------------------------
# NOTE: Do NOT override CMD - RunPod needs its default startup script
# The llama.cpp server is started by /workspace/scripts/start-servers.sh
# which is called from RunPod's handler or can be run manually