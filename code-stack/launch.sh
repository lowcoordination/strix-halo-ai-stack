#!/usr/bin/env bash
#
# Strix Halo Code Stack Launcher
# Runs llama-server with Vulkan backend for agentic workloads
#
# Usage:
#   ./launch.sh [model_path] [context_size]
#
# Examples:
#   ./launch.sh                                    # Use defaults
#   ./launch.sh ~/models/my-model.gguf            # Custom model
#   ./launch.sh ~/models/my-model.gguf 16384      # Custom model + context

set -euo pipefail

# Configuration
MODEL_PATH="${1:-$HOME/models/Qwen3-Next-80B-A3B-Instruct.Q4_K_M.gguf}"
CTX_SIZE="${2:-8192}"
PORT="${PORT:-8000}"
CONTAINER_NAME="${CONTAINER_NAME:-codestack_backend}"
IMAGE="ghcr.io/ggml-org/llama.cpp:server-vulkan"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}  Strix Halo Code Stack                                     ${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Check if model exists
if [[ ! -f "$MODEL_PATH" ]]; then
    echo -e "${RED}Error: Model not found at $MODEL_PATH${NC}"
    echo "Download a model first using the toolbox container."
    exit 1
fi

# Check if container is already running
if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo -e "${YELLOW}Container '$CONTAINER_NAME' is already running.${NC}"
    echo "Stop it first with: docker stop $CONTAINER_NAME"
    exit 1
fi

# Get model directory and filename
MODEL_DIR=$(dirname "$MODEL_PATH")
MODEL_FILE=$(basename "$MODEL_PATH")

echo -e "Model:    ${YELLOW}$MODEL_FILE${NC}"
echo -e "Context:  ${YELLOW}$CTX_SIZE tokens${NC}"
echo -e "Port:     ${YELLOW}$PORT${NC}"
echo ""

# Launch the container
echo -e "${GREEN}Starting llama-server with Vulkan backend...${NC}"
echo ""

docker run -d --rm \
    --device /dev/dri \
    -v "$MODEL_DIR":/models:ro \
    -p "$PORT":8000 \
    --name "$CONTAINER_NAME" \
    "$IMAGE" \
    -m "/models/$MODEL_FILE" \
    --host 0.0.0.0 \
    --port 8000 \
    -ngl 99 \
    --ctx-size "$CTX_SIZE"

# Wait for server to be ready
echo -e "${YELLOW}Waiting for server to initialize...${NC}"
sleep 3

# Check if it's running
if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
    echo ""
    echo -e "${GREEN}✓ Server is running!${NC}"
    echo ""
    echo -e "API Endpoint:  ${YELLOW}http://localhost:$PORT/v1${NC}"
    echo -e "Health Check:  ${YELLOW}curl http://localhost:$PORT/health${NC}"
    echo ""
    echo "View logs:     docker logs -f $CONTAINER_NAME"
    echo "Stop server:   docker stop $CONTAINER_NAME"
    echo ""
    
    # Show initial logs
    echo -e "${GREEN}─── Recent Logs ───${NC}"
    docker logs "$CONTAINER_NAME" --tail 15 2>&1 | head -15
else
    echo -e "${RED}✗ Failed to start server. Check logs:${NC}"
    docker logs "$CONTAINER_NAME" 2>&1 || true
    exit 1
fi
