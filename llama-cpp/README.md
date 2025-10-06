# llama.cpp RunPod Template

Pre-configured Docker template for running llama.cpp with CUDA acceleration on RunPod.

## 🚀 Features

- **CUDA 12.4.1 Support** - Optimized for RTX 4090 and modern NVIDIA GPUs
- **PyTorch 2.4.0** - Built on RunPod's official PyTorch base image
- **Single Server Instance** - One llama.cpp server handles both chat and autocomplete
- **Auto Model Download** - Automatically downloads GGUF model from HuggingFace
- **RunPod Integration** - Pre-configured with SSH, JupyterLab, and nginx
- **OpenAI Compatible API** - Drop-in replacement for OpenAI API

## 📦 What's Included

- **llama.cpp** (build b6680) compiled with CUDA support
- **Python 3.11** with HuggingFace Hub CLI
- **Ubuntu 22.04** base system
- **Helper Scripts** for server management
- **Health Checks** for Docker monitoring

## 🎯 Quick Start

### On RunPod

1. **Deploy Pod**
   - Go to RunPod Dashboard → Deploy
   - Select GPU (RTX 3090/4090 recommended)
   - Set container image: `tomvana/runpod-templates:llamacppb6680-cuda12.4-20251003`

2. **Configure Environment Variables** (Optional)
   ```
   MODEL_REPO=BasedBase/Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2
   MODEL_FILE=Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2-Q4_K_M.gguf
   ```

3. **Connect**
   - Server starts automatically on first boot
   - API: `https://{POD_ID}-8000.proxy.runpod.net/v1`
   - Both chat and autocomplete use the same endpoint

### Local Testing

```bash
docker run -d \
  --gpus all \
  --name llama-test \
  -p 8000:8000 \
  tomvana/runpod-templates:llamacppb6680-cuda12.4-20251003

# Check logs
docker logs -f llama-test

# Test API
curl http://localhost:8000/v1/models
```

## 🔧 Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `MODEL_REPO` | BasedBase/Qwen3-Coder-30B-... | HuggingFace repo for model |
| `MODEL_FILE` | ...Q4_K_M.gguf | Model filename |
| `SERVER_PORT` | 8000 | Server port |
| `API_KEY` | sk-local-llama | API key for authentication |
| `OMP_NUM_THREADS` | 8 | OpenMP threads for inference |

### Default Model

**Qwen3-Coder-30B**
- Repository: `BasedBase/Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2`
- File: `Qwen3-Coder-30B-A3B-Instruct-480B-Distill-V2-Q4_K_M.gguf`
- Size: ~20GB
- Context: 32,768 tokens
- Concurrent Slots: 8
- Threads: 8

**Single Server Configuration:**
- One llama.cpp server instance handles all requests
- `/v1/chat/completions` - For conversational AI (chat)
- `/v1/completions` - For code autocomplete
- `/v1/embeddings` - For text embeddings

## 📡 API Usage

### Chat Completion

```bash
curl -X POST https://{POD_ID}-8000.proxy.runpod.net/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer sk-local-llama" \
  -d '{
    "model": "qwen3-coder",
    "messages": [
      {"role": "user", "content": "Write a Python hello world function"}
    ],
    "temperature": 0.7,
    "max_tokens": 1000
  }'
```

### List Models

```bash
curl https://{POD_ID}-8000.proxy.runpod.net/v1/models \
  -H "Authorization: Bearer sk-local-llama"
```

### Autocomplete (Text Completion)

```bash
curl -X POST https://{POD_ID}-8000.proxy.runpod.net/v1/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer sk-local-llama" \
  -d '{
    "model": "qwen3-coder",
    "prompt": "def hello_world():",
    "max_tokens": 100,
    "temperature": 0.1
  }'
```

**Note:** Same server, same model - different endpoints for different use cases!

## 🛠️ Helper Scripts

All scripts are located in `/workspace/scripts/`:

### Check Server Status
```bash
/workspace/scripts/status.sh
```

### Download Model Manually
```bash
/workspace/scripts/download-models.sh
```

### Stop Server
```bash
/workspace/scripts/stop-server.sh
```

### Test API
```bash
/workspace/scripts/test-api.sh
```

### View Logs
```bash
tail -f /workspace/logs/server.log
```

## 🔍 Troubleshooting

### Model Not Downloading

**Check HuggingFace CLI:**
```bash
huggingface-cli whoami
```

**Manual Download:**
```bash
cd /workspace
/workspace/scripts/download-models.sh
```

### Server Not Starting

**Check GPU:**
```bash
nvidia-smi
```

**Check Logs:**
```bash
cat /workspace/logs/server.log
```

**Restart Server:**
```bash
/workspace/scripts/stop-server.sh
sleep 2
/workspace/scripts/start-server.sh
```

### Out of Memory

**For RTX 3090 (24GB):**
- Use Q4_K_M quantization (default)
- Reduce context length if needed

**For Smaller GPUs:**
- Use smaller models (7B or 13B)
- Reduce context length in server script

## 📊 Performance

### RTX 4090 (24GB VRAM)
- Chat (30B Q4): ~15-25 tokens/sec
- Autocomplete (same model, lower context): ~20-30 tokens/sec
- Concurrent requests: 8 slots

### RTX 3090 (24GB VRAM)
- Chat (30B Q4): ~12-20 tokens/sec
- Autocomplete (same model, lower context): ~15-25 tokens/sec
- Concurrent requests: 8 slots

**Note:** Single server instance, single model in VRAM - efficient memory usage!

## 🔐 Security

- API keys are set via environment variables
- Change default keys in production
- Use RunPod's network isolation
- Models are downloaded over HTTPS

## 📝 VS Code Integration

Use with Continue and Cline extensions:

**Continue (config.json):**
```json
{
  "models": [{
    "name": "qwen3-coder",
    "provider": "openai",
    "model": "qwen3-coder",
    "apiBase": "https://{POD_ID}-8000.proxy.runpod.net/v1",
    "apiKey": "sk-local-llama"
  }],
  "tabAutocompleteModel": {
    "name": "qwen3-coder-autocomplete",
    "provider": "openai",
    "model": "qwen3-coder",
    "apiBase": "https://{POD_ID}-8000.proxy.runpod.net/v1",
    "apiKey": "sk-local-llama"
  }
}
```

**Cline (VS Code settings):**
```json
{
  "cline.apiProvider": "openai-compatible",
  "cline.openAiCompatible.baseUrl": "https://{POD_ID}-8000.proxy.runpod.net/v1",
  "cline.openAiCompatible.apiKey": "sk-local-llama",
  "cline.openAiCompatible.modelId": "qwen3-coder"
}
```

## 🏗️ Building from Source

See `PROJECT_STRUCTURE.md` for complete build instructions.

Quick build:
```bash
git clone <repo>
cd runpod-llama-cpp
./build.sh --push
```

## 📚 Additional Resources

- [llama.cpp GitHub](https://github.com/ggml-org/llama.cpp)
- [RunPod Documentation](https://docs.runpod.io)
- [HuggingFace Hub](https://huggingface.co/models)
- [Continue Extension](https://continue.dev)
- [Cline Extension](https://github.com/cline/cline)

## 🐛 Issues & Support

- Report issues on GitHub
- Check RunPod community forums
- Review llama.cpp documentation

## 📄 License

This template is provided as-is. llama.cpp is licensed under MIT. Models have their own licenses.

## 🙏 Acknowledgments

- ggerganov and GGML team for llama.cpp
- RunPod for GPU infrastructure
- HuggingFace for model hosting
- Model creators and quantizers

---

**Version:** llama.cpp b6680 | CUDA 12.4.1 | PyTorch 2.4.0
**Updated:** October 3, 2025
**Repository:** https://github.com/ggml-org/llama.cpp
