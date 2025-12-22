#!/usr/bin/env bash
#
# Strix Halo Setup Verification
# Checks that your system is ready for local LLM inference
#
# Usage:
#   ./verify-setup.sh

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

PASS=0
FAIL=0
WARN=0

check_pass() {
    echo -e "  ${GREEN}✓${NC} $1"
    ((PASS++))
}

check_fail() {
    echo -e "  ${RED}✗${NC} $1"
    ((FAIL++))
}

check_warn() {
    echo -e "  ${YELLOW}!${NC} $1"
    ((WARN++))
}

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Strix Halo Setup Verification                             ${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking Hardware...${NC}"
# ─────────────────────────────────────────────────────────────

# Check for AMD GPU
if lspci | grep -qi "AMD.*VGA\|Radeon"; then
    GPU_NAME=$(lspci | grep -i "VGA\|Display" | grep -i AMD | head -1 | sed 's/.*: //')
    check_pass "AMD GPU detected: $GPU_NAME"
else
    check_fail "AMD GPU not detected"
fi

# Check memory
TOTAL_MEM_GB=$(free -g | awk '/^Mem:/ {print $2}')
if [[ $TOTAL_MEM_GB -ge 96 ]]; then
    check_pass "Memory: ${TOTAL_MEM_GB}GB (sufficient for large models)"
elif [[ $TOTAL_MEM_GB -ge 64 ]]; then
    check_warn "Memory: ${TOTAL_MEM_GB}GB (limited to smaller models)"
else
    check_fail "Memory: ${TOTAL_MEM_GB}GB (insufficient for most models)"
fi

echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking Kernel...${NC}"
# ─────────────────────────────────────────────────────────────

KERNEL_VERSION=$(uname -r)
KERNEL_MAJOR=$(echo "$KERNEL_VERSION" | cut -d. -f1)
KERNEL_MINOR=$(echo "$KERNEL_VERSION" | cut -d. -f2)

if [[ $KERNEL_MAJOR -gt 6 ]] || [[ $KERNEL_MAJOR -eq 6 && $KERNEL_MINOR -ge 16 ]]; then
    check_pass "Kernel $KERNEL_VERSION (6.16+ required for RDNA 3.5)"
elif [[ $KERNEL_MAJOR -eq 6 && $KERNEL_MINOR -ge 10 ]]; then
    check_warn "Kernel $KERNEL_VERSION (works, but 6.16+ recommended)"
else
    check_fail "Kernel $KERNEL_VERSION (need 6.10+ for RDNA 3.5 support)"
fi

echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking Vulkan...${NC}"
# ─────────────────────────────────────────────────────────────

if command -v vulkaninfo &> /dev/null; then
    if vulkaninfo 2>/dev/null | grep -q "deviceName"; then
        VULKAN_DEVICE=$(vulkaninfo 2>/dev/null | grep "deviceName" | head -1 | sed 's/.*= //')
        check_pass "Vulkan working: $VULKAN_DEVICE"
    else
        check_fail "Vulkan installed but not detecting GPU"
    fi
else
    check_fail "vulkaninfo not found (install vulkan-tools)"
fi

# Check for RADV driver
if vulkaninfo 2>/dev/null | grep -qi "radv"; then
    check_pass "RADV driver detected (recommended for AMD)"
elif vulkaninfo 2>/dev/null | grep -qi "amdvlk"; then
    check_warn "AMDVLK driver detected (RADV recommended)"
fi

echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking Docker...${NC}"
# ─────────────────────────────────────────────────────────────

if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version | cut -d' ' -f3 | tr -d ',')
    check_pass "Docker installed: $DOCKER_VERSION"
    
    # Check if user can run docker without sudo
    if docker ps &> /dev/null; then
        check_pass "Docker accessible without sudo"
    else
        check_warn "Docker requires sudo (add user to docker group)"
    fi
    
    # Check for compose
    if docker compose version &> /dev/null; then
        COMPOSE_VERSION=$(docker compose version --short 2>/dev/null || echo "unknown")
        check_pass "Docker Compose: $COMPOSE_VERSION"
    else
        check_fail "Docker Compose not found"
    fi
else
    check_fail "Docker not installed"
fi

echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking /dev/dri (GPU Passthrough)...${NC}"
# ─────────────────────────────────────────────────────────────

if [[ -d /dev/dri ]]; then
    check_pass "/dev/dri exists"
    
    # Check permissions
    if [[ -r /dev/dri/renderD128 ]]; then
        check_pass "/dev/dri/renderD128 is readable"
    else
        check_warn "/dev/dri/renderD128 not readable (may need to add user to render/video group)"
    fi
else
    check_fail "/dev/dri not found (GPU passthrough won't work)"
fi

echo ""

# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Checking Model Directory...${NC}"
# ─────────────────────────────────────────────────────────────

MODEL_DIR="$HOME/models"
if [[ -d "$MODEL_DIR" ]]; then
    MODEL_COUNT=$(find "$MODEL_DIR" -name "*.gguf" 2>/dev/null | wc -l)
    if [[ $MODEL_COUNT -gt 0 ]]; then
        check_pass "Found $MODEL_COUNT GGUF model(s) in $MODEL_DIR"
    else
        check_warn "No GGUF models found in $MODEL_DIR"
    fi
else
    check_warn "Model directory $MODEL_DIR does not exist (will be created)"
fi

echo ""

# ─────────────────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────────────────
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Summary                                                   ${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  ${GREEN}Passed:${NC}   $PASS"
echo -e "  ${YELLOW}Warnings:${NC} $WARN"
echo -e "  ${RED}Failed:${NC}   $FAIL"
echo ""

if [[ $FAIL -eq 0 ]]; then
    echo -e "${GREEN}Your system is ready for local LLM inference!${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Download a model to ~/models/"
    echo "  2. Start the Chat Stack: cd chat-stack && docker compose up -d"
    echo "  3. Access OpenWebUI at http://localhost:3000"
else
    echo -e "${RED}Please address the failed checks before proceeding.${NC}"
    exit 1
fi
