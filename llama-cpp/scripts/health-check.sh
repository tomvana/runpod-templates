#!/bin/bash
##############################################################################
# Health Check Script for Docker
# Returns 0 if server is healthy, 1 if not
##############################################################################

# Check if server is running
if ! pgrep -f "llama-server.*${SERVER_PORT:-8000}" > /dev/null; then
    echo "Server not running"
    exit 1
fi

# Try to hit the health endpoint
if ! curl -sf http://localhost:${SERVER_PORT:-8000}/health > /dev/null 2>&1; then
    # If /health doesn't exist, try /v1/models
    if ! curl -sf http://localhost:${SERVER_PORT:-8000}/v1/models > /dev/null 2>&1; then
        echo "Server not responding"
        exit 1
    fi
fi

# If we get here, the server is healthy
exit 0

