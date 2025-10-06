#!/bin/bash
##############################################################################
# Display API Key Script
# Shows the current API key for the llama.cpp server
##############################################################################

echo "═══════════════════════════════════════════════════════════════"
echo "  llama.cpp Server - API Key"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# Check if API_KEY environment variable is set
if [ ! -z "${API_KEY}" ]; then
    echo "API Key (from environment): ${API_KEY}"
    echo ""
    echo "This key is set via the API_KEY environment variable."
elif [ -f "/workspace/API_KEY.txt" ]; then
    API_KEY=$(cat /workspace/API_KEY.txt)
    echo "API Key (auto-generated): ${API_KEY}"
    echo ""
    echo "This key was auto-generated at startup."
    echo "Location: /workspace/API_KEY.txt"
else
    echo "❌ No API key found!"
    echo ""
    echo "The server may not have started yet, or there was an error."
    echo "Check: /workspace/logs/server.log"
    exit 1
fi

echo ""
echo "─────────────────────────────────────────────────────────────────"
echo "Usage Examples:"
echo "─────────────────────────────────────────────────────────────────"
echo ""

if [ ! -z "$RUNPOD_POD_ID" ]; then
    SERVER_URL="https://${RUNPOD_POD_ID}-${SERVER_PORT:-8000}.proxy.runpod.net"
else
    SERVER_URL="http://localhost:${SERVER_PORT:-8000}"
fi

echo "Test connection:"
echo "  curl ${SERVER_URL}/v1/models \\"
echo "    -H \"Authorization: Bearer ${API_KEY}\""
echo ""
echo "Chat completion:"
echo "  curl -X POST ${SERVER_URL}/v1/chat/completions \\"
echo "    -H \"Content-Type: application/json\" \\"
echo "    -H \"Authorization: Bearer ${API_KEY}\" \\"
echo "    -d '{\"model\":\"qwen3-coder\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello!\"}]}'"
echo ""
echo "═══════════════════════════════════════════════════════════════"
