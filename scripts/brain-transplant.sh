#!/usr/bin/env bash
#
# Brain Transplant: Switch between Chat and Code stacks
# 
# Usage:
#   ./brain-transplant.sh chat    # Switch to Chat Stack (Ollama + OpenWebUI)
#   ./brain-transplant.sh code    # Switch to Code Stack (llama-server)
#   ./brain-transplant.sh status  # Show current state
#   ./brain-transplant.sh stop    # Stop everything
#
# The script flushes RAM between switches to ensure the new model
# gets maximum available memory.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$SCRIPT_DIR")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Container names
CHAT_CONTAINERS=("ollama" "open-webui")
CODE_CONTAINER="codestack_backend"

show_status() {
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  Strix Halo Stack Status                                   ${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    
    # Check Chat Stack
    local chat_running=false
    for container in "${CHAT_CONTAINERS[@]}"; do
        if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
            chat_running=true
            break
        fi
    done
    
    if $chat_running; then
        echo -e "Chat Stack:  ${GREEN}● Running${NC}"
        echo -e "             http://localhost:3000 (OpenWebUI)"
        echo -e "             http://localhost:11434 (Ollama API)"
    else
        echo -e "Chat Stack:  ${RED}○ Stopped${NC}"
    fi
    
    echo ""
    
    # Check Code Stack
    if docker ps --format '{{.Names}}' | grep -q "^${CODE_CONTAINER}$"; then
        echo -e "Code Stack:  ${GREEN}● Running${NC}"
        echo -e "             http://localhost:8000 (OpenAI API)"
    else
        echo -e "Code Stack:  ${RED}○ Stopped${NC}"
    fi
    
    echo ""
    
    # Memory info
    echo -e "${YELLOW}Memory Usage:${NC}"
    free -h | grep -E "^Mem:" | awk '{print "  Total: " $2 "  Used: " $3 "  Available: " $7}'
    echo ""
}

flush_memory() {
    echo -e "${YELLOW}Flushing page cache...${NC}"
    sync
    echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null
    sleep 2
    echo -e "${GREEN}✓ Memory flushed${NC}"
}

stop_chat_stack() {
    echo -e "${YELLOW}Stopping Chat Stack...${NC}"
    cd "$REPO_DIR/chat-stack"
    docker compose down 2>/dev/null || true
    echo -e "${GREEN}✓ Chat Stack stopped${NC}"
}

stop_code_stack() {
    echo -e "${YELLOW}Stopping Code Stack...${NC}"
    docker stop "$CODE_CONTAINER" 2>/dev/null || true
    echo -e "${GREEN}✓ Code Stack stopped${NC}"
}

start_chat_stack() {
    echo -e "${GREEN}Starting Chat Stack...${NC}"
    cd "$REPO_DIR/chat-stack"
    docker compose up -d
    echo ""
    echo -e "${GREEN}✓ Chat Stack is running${NC}"
    echo -e "  OpenWebUI: ${YELLOW}http://localhost:3000${NC}"
    echo -e "  Ollama:    ${YELLOW}http://localhost:11434${NC}"
}

start_code_stack() {
    echo -e "${GREEN}Starting Code Stack...${NC}"
    "$REPO_DIR/code-stack/launch.sh"
}

case "${1:-status}" in
    chat)
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo -e "${BLUE}  Switching to Chat Stack (The Philosopher)                 ${NC}"
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo ""
        stop_code_stack
        flush_memory
        start_chat_stack
        echo ""
        ;;
    
    code)
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo -e "${BLUE}  Switching to Code Stack (The Builder)                     ${NC}"
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo ""
        stop_chat_stack
        flush_memory
        start_code_stack
        echo ""
        ;;
    
    stop)
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo -e "${BLUE}  Stopping All Stacks                                       ${NC}"
        echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
        echo ""
        stop_chat_stack
        stop_code_stack
        flush_memory
        echo ""
        echo -e "${GREEN}✓ All stacks stopped${NC}"
        echo ""
        ;;
    
    status)
        show_status
        ;;
    
    *)
        echo "Usage: $0 {chat|code|status|stop}"
        echo ""
        echo "Commands:"
        echo "  chat    Switch to Chat Stack (Ollama + OpenWebUI)"
        echo "  code    Switch to Code Stack (llama-server)"
        echo "  status  Show current state"
        echo "  stop    Stop everything"
        exit 1
        ;;
esac
