# Strix Halo AI Stack

**Production-ready configurations for running local LLMs on AMD Ryzen AI Max 395 (Strix Halo) with 128GB unified memory.**

[![Framework Desktop](https://img.shields.io/badge/Hardware-Framework%20Desktop-purple)](https://frame.work)
[![Fedora 43](https://img.shields.io/badge/OS-Fedora%2043-blue)](https://fedoraproject.org)
[![Vulkan](https://img.shields.io/badge/Backend-Vulkan%20(RADV)-red)](https://www.vulkan.org/)

## Overview

This repository contains the complete, reproducible configuration for running large language models locally on the Framework Desktop with AMD Strix Halo. It accompanies the article:

> **[The Strix Halo Starter Pack: Configuring Ryzen AI Max 395 for Local LLMs](https://dev.to/lowcoordination/the-strix-halo-starter-pack-configuring-ryzen-ai-max-395-for-local-llms-2597-temp-slug-4837674?preview=495fc6a5a7e798f0bec09a822c71662839ae5e6e07fd4b34a1c62d78d5b7194d77e46a1923a67b2b2c1f1e4cb48b65a658facef78d3257a1ab832ce5)**

The key insight: **Use Vulkan, not ROCm.** The current ROCm stack has synchronization issues with Strix Halo's unified memory architecture. Vulkan (RADV) handles it natively.

## Quick Start

```bash
# Clone the repo
git clone https://github.com/yourusername/strix-halo-ai-stack.git
cd strix-halo-ai-stack

# Verify your system is ready
./scripts/verify-setup.sh

# Start the Chat Stack (Ollama + OpenWebUI)
cd chat-stack && docker compose up -d

# Access the UI at http://localhost:3000
```

## Architecture

This setup uses a **Dual Stack Architecture** to maximize the 128GB unified memory:

| Stack | Purpose | Engine | Model | Port |
|-------|---------|--------|-------|------|
| **Chat Stack** | Brainstorming, creative writing | Ollama (Vulkan) | gpt-oss:120b | 3000, 11434 |
| **Code Stack** | Agentic coding, tool calling | llama-server (Vulkan) | Qwen3-Next-80B-A3B | 8000 |

Run one at a time for maximum performance. Use `scripts/brain-transplant.sh` to switch between them.

## Repository Structure

```
strix-halo-ai-stack/
├── chat-stack/
│   └── docker-compose.yml     # Ollama + OpenWebUI with Vulkan
├── code-stack/
│   └── launch.sh              # llama-server with Vulkan backend
├── toolbox/
│   └── Dockerfile             # Ephemeral container for model downloads
├── scripts/
│   ├── brain-transplant.sh    # Switch between Chat and Code stacks
│   └── verify-setup.sh        # System verification checks
├── docs/
│   └── RUNBOOK.md             # Operational runbook
└── benchmarks/
    └── qwen3-next-results.md  # Performance benchmarks
```

## Requirements

| Component | Requirement |
|-----------|-------------|
| **Hardware** | Framework Desktop (AMD Ryzen AI Max 395) or equivalent Strix Halo system |
| **Memory** | 128GB unified (96GB GPU-addressable) |
| **OS** | Fedora 43+ / Kernel 6.16+ |
| **Software** | Docker, Vulkan drivers (mesa-vulkan-drivers) |

### Why These Requirements?

- **Kernel 6.16+**: RDNA 3.5 memory mapping support wasn't added until kernel 6.10, and stability improvements continued through 6.16.
- **Vulkan (RADV)**: ROCm has synchronization issues with unified memory on APUs. Vulkan handles shared CPU/GPU memory natively.
- **Fedora 43**: Ships with the required kernel and Mesa versions out of the box.

## Models

| Model | Use Case | Size | Link |
|-------|----------|------|------|
| gpt-oss-120b | Chat, Reasoning | ~65GB | [Hugging Face](https://huggingface.co/openai/gpt-oss-120b) |
| gpt-oss-20b | Lightweight Chat | ~16GB | [Hugging Face](https://huggingface.co/openai/gpt-oss-20b) |
| Qwen3-Next-80B-A3B-Instruct | Coding, Agentic | ~48GB | [Hugging Face](https://huggingface.co/Qwen/Qwen3-Next-80B-A3B-Instruct) |

### Downloading Models

Use the toolbox container to avoid polluting your host system:

```bash
cd toolbox
docker build -t framework-toolbox .

# Download with aria2 (16 parallel connections)
docker run -it --rm -v ~/models:/data framework-toolbox
aria2c -x 16 -s 16 "https://huggingface.co/..." -o model.gguf
```

For Ollama models:
```bash
docker exec ollama ollama pull gpt-oss:120b
```

## Performance

**Hardware:** AMD Strix Halo (Ryzen AI Max 395)  
**Backend:** Vulkan (RADV) via llama-server  
**Model:** Qwen3-Next-80B-A3B-Instruct (Q4_K_M)

| Metric | Result | Notes |
|--------|--------|-------|
| Prefill Speed | **281 t/s** | Hybrid linear attention (Gated DeltaNet) accelerates context ingestion |
| Generation Speed | **38 t/s** | Faster than reading speed, feels snappy |
| VRAM Usage | ~54GB | Fits comfortably in 96GB addressable memory |

See [benchmarks/qwen3-next-results.md](benchmarks/qwen3-next-results.md) for detailed results.

## Environment Variables

| Variable | Purpose |
|----------|---------|
| `OLLAMA_VULKAN=1` | Enable Vulkan backend in Ollama |
| `GGML_VULKAN=1` | Force Vulkan when building llama.cpp from source |
| `HSA_ENABLE_SDMA=0` | Disable SDMA (fixes visual artifacting) |
| `HSA_OVERRIDE_GFX_VERSION=11.5.1` | GFX version override (only for ROCm attempts) |

## Contributing

This configuration works, but it's not optimal. There's likely a flag I missed, a kernel patch I overlooked, or a Docker optimization that could squeeze another 5 t/s out of this chip.

**I'm asking you to tear this apart.**

- Found a better configuration? Open a PR.
- Know why ROCm fails on unified memory? Open an issue.
- Have a cleaner way to handle tool calling? Share it.

The Strix Halo has the potential to be the ultimate local AI platform, but it's going to take a community of obsessives to unlock it.

## License

MIT License - See [LICENSE](LICENSE) for details.

## Acknowledgments

- [Framework](https://frame.work) for building hardware that respects users
- [llama.cpp](https://github.com/ggerganov/llama.cpp) for making local inference possible
- [Ollama](https://ollama.ai) for making it accessible
- The Framework Desktop community for early testing and feedback
