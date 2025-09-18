#!/bin/bash

# Render deployment start script for Warp2Api
set -e

echo "🚀 Starting Warp2Api on Render..."

# Set default port from Render environment
PORT=${PORT:-10000}

# Export environment variables
export API_TOKEN=${API_TOKEN:-0000}
export WARP_REFRESH_TOKEN=${WARP_REFRESH_TOKEN}
export WARP_JWT=${WARP_JWT}
export NO_PROXY="127.0.0.1,localhost"

echo "📍 Starting Bridge Server on port 28888..."
# Start bridge server in background
python3 server.py --port 28888 &
BRIDGE_PID=$!

# Wait for bridge server to be ready
sleep 5

echo "📍 Starting OpenAI Compatible API Server on port $PORT..."
# Start OpenAI compatible server on Render's port
python3 openai_compat.py --port $PORT