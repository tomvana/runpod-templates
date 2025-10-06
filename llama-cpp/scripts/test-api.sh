#!/bin/bash
echo "Testing llama.cpp API on port ${SERVER_PORT}..."
echo ""
echo "1. Testing /v1/models endpoint:"
curl -s http://localhost:${SERVER_PORT}/v1/models \
  -H "Authorization: Bearer ${API_KEY}" | python3 -m json.tool || echo "❌ Models endpoint failed"

echo ""
echo "2. Testing /v1/chat/completions endpoint:"
curl -s -X POST http://localhost:${SERVER_PORT}/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${API_KEY}" \
  -d '{
    "model": "qwen3-coder",
    "messages": [{"role": "user", "content": "Say hello in Python"}],
    "max_tokens": 50,
    "temperature": 0.7
  }' | python3 -m json.tool || echo "❌ Chat completions failed"

echo ""
echo "3. Testing /v1/completions endpoint (for autocomplete):"
curl -s -X POST http://localhost:${SERVER_PORT}/v1/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${API_KEY}" \
  -d '{
    "model": "qwen3-coder",
    "prompt": "def hello():",
    "max_tokens": 50,
    "temperature": 0.1
  }' | python3 -m json.tool || echo "❌ Completions failed"
