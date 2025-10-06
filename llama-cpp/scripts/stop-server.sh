#!/bin/bash
echo "🛑 Stopping llama.cpp server..."
pkill -f "llama-server" || true
sleep 2
if pgrep -f "llama-server" > /dev/null; then
    pkill -9 -f "llama-server" || true
fi
echo "✓ Server stopped"
