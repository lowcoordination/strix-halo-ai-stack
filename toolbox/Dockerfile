FROM python:3.11-slim AS builder

# 1. Build Stage: Compile llama.cpp tools
# We use a separate stage so the final image doesn't keep all the heavy compilers (gcc, etc.)
RUN apt-get update && apt-get install -y \
    build-essential cmake git

WORKDIR /build
RUN git clone https://github.com/ggerganov/llama.cpp
WORKDIR /build/llama.cpp
# Build only the useful tools, not the full server, to keep it faster
RUN cmake -B build -DGGML_NATIVE=OFF && \
    cmake --build build --config Release -t llama-quantize llama-gguf-split llama-cli

# --- Final Stage ---
FROM python:3.11-slim

# 2. System Utilities
# aria2: Multi-connection downloader (essential for speed)
# ncdu: Visual disk usage (essential for cleaning up)
# rclone: Syncs with your QNAP or Cloud
# tmux: Keeps downloads alive if you disconnect
# vim/nano: For quick Modelfile edits
RUN apt-get update && apt-get install -y \
    curl wget git git-lfs \
    aria2 ncdu rclone tmux \
    vim procps \
    && rm -rf /var/lib/apt/lists/*

# 3. Install Ollama CLI (Client only)
# Useful for 'ollama create' and 'ollama push' operations
RUN curl -fsSL https://ollama.com/install.sh | sh

# 4. Python AI Tools
# hf_transfer: Enables max-bandwidth downloads for HuggingFace
# gguf/sentencepiece: Required for converting raw .safetensors to .gguf
RUN pip install --no-cache-dir 'huggingface_hub[cli,hf_transfer]' \
    numpy sentencepiece gguf protobuf

# 5. Copy compiled binaries from the builder stage
COPY --from=builder /build/llama.cpp/build/bin/llama-quantize /usr/local/bin/
COPY --from=builder /build/llama.cpp/build/bin/llama-gguf-split /usr/local/bin/
COPY --from=builder /build/llama.cpp/build/bin/llama-cli /usr/local/bin/

# 6. Configuration
ENV HF_HUB_ENABLE_HF_TRANSFER=1
WORKDIR /data

# Default to bash so you have full control
ENTRYPOINT ["/bin/bash"]
