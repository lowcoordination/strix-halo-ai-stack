# Strix Halo AI Workstation: Operational Runbook

This document outlines the architecture, operation, and maintenance of the distributed AI system deployed on the Framework Desktop (AMD Strix Halo).

## 1. System Architecture

The system is split into two distinct stacks to manage the 128GB Unified Memory efficiently. While they can theoretically run simultaneously, running one at a time ensures maximum performance.

- **Host:** `framework` (configure your IP in `/etc/hosts` or use actual IP)
- **Driver:** Vulkan (RADV) - Optimized for stability on Kernel 6.17+

| Feature | **Chat Stack** (Browser) | **Code Stack** (CLI Agent) |
| :--- | :--- | :--- |
| **Interface** | OpenWebUI | Nanocoder / Claude Code / Cursor |
| **Backend** | Ollama (Vulkan) | llama-server (Vulkan) |
| **Model** | `gpt-oss:120b` (~65GB) | `Qwen3-Next-80B-A3B` (~48GB) |
| **Port** | `3000` (Web), `11434` (API) | `8000` (OpenAI API) |
| **Best For** | Interactive chat, brainstorming | Agentic coding, tool calling |

---

## 2. The Chat Stack (Ollama + OpenWebUI)

Use this for general purpose chat, brainstorming, and web searching via the browser.

### Launching

```bash
cd ~/strix-halo-ai-stack/chat-stack
docker compose up -d
```

Or use the brain transplant script:
```bash
./scripts/brain-transplant.sh chat
```

### Accessing

- **URL:** http://localhost:3000 (or http://framework:3000)
- **API:** http://localhost:11434/v1
- **Backend Status:** `docker logs -f ollama`

### Loading Models

```bash
# Pull a model
docker exec ollama ollama pull gpt-oss:120b

# List available models
docker exec ollama ollama list

# Check what's loaded
docker exec ollama ollama ps
```

### Stopping

```bash
cd ~/strix-halo-ai-stack/chat-stack
docker compose down
```

---

## 3. The Code Stack (llama-server + Agent)

Use this for autonomous coding, file editing, and project management directly in your terminal.

### Phase A: Start the Backend (Framework)

```bash
cd ~/strix-halo-ai-stack
./code-stack/launch.sh
```

Or with custom model/context:
```bash
./code-stack/launch.sh ~/models/custom-model.gguf 16384
```

**Check Status:**
```bash
docker logs codestack_backend --tail 20
# Look for: "server is listening on http://0.0.0.0:8000"

# Health check
curl http://localhost:8000/health
```

### Phase B: Run the Agent (Local PC)

Configure your agent to point to the Framework:

```bash
# For Nanocoder
export OPENAI_API_BASE="http://framework:8000/v1"
export OPENAI_API_KEY="not-needed"
nanocoder

# For Claude Code / Cursor / etc.
# Set the API base URL to http://framework:8000/v1
```

### Stopping

```bash
docker stop codestack_backend
```

---

## 4. Switching Between Stacks

Use the brain transplant script for clean transitions:

```bash
# Switch to Chat Stack
./scripts/brain-transplant.sh chat

# Switch to Code Stack  
./scripts/brain-transplant.sh code

# Check current status
./scripts/brain-transplant.sh status

# Stop everything
./scripts/brain-transplant.sh stop
```

The script automatically:
1. Stops the current stack
2. Flushes the page cache (`echo 3 > /proc/sys/vm/drop_caches`)
3. Starts the new stack

---

## 5. Model Management

### Downloading New Models (Reliably)

Use the toolbox container to avoid polluting your host:

```bash
cd ~/strix-halo-ai-stack/toolbox
docker build -t framework-toolbox .

# Interactive download session
docker run -it --rm -v ~/models:/data framework-toolbox

# Inside container: download with aria2 (fast, resumable)
aria2c -x 16 -s 16 -c \
  "https://huggingface.co/TheBloke/model/resolve/main/model.Q4_K_M.gguf" \
  -o model.Q4_K_M.gguf
```

### Model Paths

| Stack | Location | Management |
|-------|----------|------------|
| Chat Stack | `~/ollama_data` | Managed by Ollama (`ollama pull/rm`) |
| Code Stack | `~/models` | Manual (download GGUFs directly) |

### Recommended Models

| Model | Size | Use Case | Link |
|-------|------|----------|------|
| gpt-oss-120b | ~65GB | Chat, reasoning | [HuggingFace](https://huggingface.co/openai/gpt-oss-120b) |
| gpt-oss-20b | ~16GB | Lightweight chat | [HuggingFace](https://huggingface.co/openai/gpt-oss-20b) |
| Qwen3-Next-80B-A3B | ~48GB | Coding, agentic | [HuggingFace](https://huggingface.co/Qwen/Qwen3-Next-80B-A3B-Instruct) |

---

## 6. Performance Benchmarks

**Hardware:** AMD Strix Halo (Ryzen AI Max 395)  
**Backend:** Vulkan (RADV) via llama-server  
**Model:** Qwen3-Next-80B-A3B-Instruct (Q4_K_M)

| Metric | Result | Notes |
| :--- | :--- | :--- |
| **Prompt Processing** | **281.0 t/s** | Hybrid linear attention (Gated DeltaNet) accelerates prefill |
| **Generation** | **37.7 t/s** | Faster than reading speed |
| **VRAM Usage** | ~54GB | Fits comfortably in 96GB addressable |
| **Context Switching** | Instant | 45GB model fits entirely in VRAM |

---

## 7. Troubleshooting

### Ollama shows CPU instead of GPU

Check that Vulkan is enabled:
```bash
docker exec ollama env | grep VULKAN
# Should show: OLLAMA_VULKAN=1

docker exec ollama ollama ps
# Should show: 100% GPU
```

If not, verify `/dev/dri` is passed through in docker-compose.yml.

### "Memory access fault" errors

This is ROCm, not Vulkan. Ensure you're using:
- `ghcr.io/ggml-org/llama.cpp:server-vulkan` for Code Stack
- `OLLAMA_VULKAN=1` for Chat Stack

### Slow performance after stack switch

The page cache may still hold old model data:
```bash
sync
echo 3 | sudo tee /proc/sys/vm/drop_caches
```

### Container won't start

Check if the port is already in use:
```bash
lsof -i :8000
lsof -i :11434
```

---

## 8. Maintenance

### Regular Tasks

```bash
# Prune unused Docker images
docker system prune -a

# Check disk usage
du -sh ~/models ~/ollama_data

# Update containers
docker pull ollama/ollama:latest
docker pull ghcr.io/open-webui/open-webui:main
docker pull ghcr.io/ggml-org/llama.cpp:server-vulkan
```

### Backup

```bash
# Backup Ollama models and config
tar -czvf ollama-backup.tar.gz ~/ollama_data

# Backup OpenWebUI data
tar -czvf openwebui-backup.tar.gz ~/openwebui_data
```

---

## 9. Quick Reference

```bash
# Start Chat Stack
./scripts/brain-transplant.sh chat

# Start Code Stack
./scripts/brain-transplant.sh code

# Check status
./scripts/brain-transplant.sh status

# Stop everything
./scripts/brain-transplant.sh stop

# Verify system setup
./scripts/verify-setup.sh

# View Ollama logs
docker logs -f ollama

# View Code Stack logs
docker logs -f codestack_backend

# Check loaded models
docker exec ollama ollama ps

# Health check Code Stack
curl http://localhost:8000/health
```
