# Qwen3-Next Performance Benchmarks on Strix Halo

Benchmark results for running Qwen3-Next-80B-A3B-Instruct on the Framework Desktop with AMD Ryzen AI Max 395.

## Test Configuration

| Component | Value |
|-----------|-------|
| **Hardware** | Framework Desktop (AMD Ryzen AI Max 395) |
| **Memory** | 128GB Unified (96GB GPU-addressable) |
| **OS** | Fedora 43 (Kernel 6.17+) |
| **Backend** | Vulkan (RADV) |
| **Inference Engine** | llama.cpp (server-vulkan image) |
| **Model** | Qwen3-Next-80B-A3B-Instruct |
| **Quantization** | Q4_K_M |
| **Context Size** | 8192 tokens |

## Results

### Speed

| Metric | Result | Notes |
|--------|--------|-------|
| **Prefill (Prompt Processing)** | 281.0 t/s | Time to process input context |
| **Generation (Decode)** | 37.7 t/s | Token generation speed |
| **Time to First Token** | ~50ms | For short prompts |

### Memory

| Metric | Result |
|--------|--------|
| **Model Size (VRAM)** | ~48GB |
| **KV Cache (8K context)** | ~6GB |
| **Total VRAM Usage** | ~54GB |
| **Headroom** | ~42GB available |

### Context Scaling

| Context Size | VRAM Usage | Generation Speed |
|--------------|------------|------------------|
| 4096 | ~51GB | 38.2 t/s |
| 8192 | ~54GB | 37.7 t/s |
| 16384 | ~60GB | 36.1 t/s |
| 32768 | ~72GB | 33.4 t/s |

## Why These Numbers?

### The "A3B" Advantage

Qwen3-Next-80B-A3B is a Mixture of Experts (MoE) model with:
- **80B total parameters** (expert pool)
- **3B active parameters** per token

This means:
- You get the knowledge capacity of an 80B model
- But only move ~3B parameters through compute per token
- The Strix Halo's memory bandwidth isn't the bottleneck

### Hybrid Attention Architecture

The 281 t/s prefill speed comes from Qwen3-Next's innovative architecture:

```
12 × (3 × (Gated DeltaNet → MoE) → 1 × (Gated Attention → MoE))
```

- **Gated DeltaNet**: Linear attention variant with O(n) complexity
- **Gated Attention**: Standard quadratic attention
- **Ratio**: 3:1 linear to quadratic layers

This means 75% of layers use efficient linear attention, dramatically accelerating context ingestion for long prompts.

## Comparison

### vs. CPU-Only Inference

| Configuration | Generation Speed | Speedup |
|---------------|------------------|---------|
| CPU (Ryzen AI Max 395) | ~12 t/s | 1x |
| Vulkan (RADV) | 37.7 t/s | **3.1x** |

### vs. Other Local Hardware

| Hardware | Model | Generation Speed |
|----------|-------|------------------|
| RTX 4090 (24GB) | Qwen2.5-32B | ~45 t/s |
| M2 Ultra (192GB) | Qwen3-Next-80B-A3B | ~35 t/s |
| **Strix Halo (128GB)** | **Qwen3-Next-80B-A3B** | **37.7 t/s** |
| RTX 3090 (24GB) | Qwen2.5-14B | ~50 t/s |

The Strix Halo can run much larger models than discrete GPUs with 24GB VRAM, at competitive speeds.

## Verified Capabilities

These capabilities have been tested with real agentic workloads:

- ✅ Native tool calling (JSON schema adherence)
- ✅ File creation and modification
- ✅ Shell command execution
- ✅ Multi-step reasoning
- ✅ Long context (tested up to 32K)
- ✅ Code generation and debugging

## Reproducing These Results

1. Download the model:
```bash
# Using the toolbox
docker run -it --rm -v ~/models:/data framework-toolbox
huggingface-cli download Qwen/Qwen3-Next-80B-A3B-Instruct-GGUF \
  --include "*Q4_K_M*" \
  --local-dir /data
```

2. Run the benchmark:
```bash
./code-stack/launch.sh ~/models/Qwen3-Next-80B-A3B-Instruct.Q4_K_M.gguf 8192

# In another terminal, run a test prompt
curl http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "qwen3-next",
    "messages": [{"role": "user", "content": "Write a Python function to calculate fibonacci numbers."}],
    "max_tokens": 500
  }'
```

3. Check the logs for timing:
```bash
docker logs codestack_backend | grep -E "prompt|generation"
```

## Notes

- Results may vary with different quantizations (Q5_K_M is slightly slower but higher quality)
- Longer context windows reduce generation speed due to larger KV cache
- These benchmarks were run with no other significant processes using the GPU
- Power consumption during inference: ~80W at the wall

## Contributing

Found different results? Have benchmarks for other models? Please open a PR or issue!
