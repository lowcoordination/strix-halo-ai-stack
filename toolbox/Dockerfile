# Strix Halo Model Toolbox
# Ephemeral container for downloading large model files
#
# Build:
#   docker build -t framework-toolbox .
#
# Usage:
#   docker run -it --rm -v ~/models:/data framework-toolbox
#
# Inside the container:
#   # Download with aria2 (16 parallel connections, resumable)
#   aria2c -x 16 -s 16 -c "https://huggingface.co/..." -o model.gguf
#
#   # Or use huggingface-cli for authenticated downloads
#   huggingface-cli download Qwen/Qwen3-Next-80B-A3B-Instruct --local-dir /data

FROM alpine:latest

# Install download tools
RUN apk add --no-cache \
    git \
    git-lfs \
    aria2 \
    curl \
    wget \
    python3 \
    py3-pip \
    && pip3 install --break-system-packages \
        huggingface-hub \
        hf-transfer

# Enable fast HuggingFace transfers
ENV HF_HUB_ENABLE_HF_TRANSFER=1

# Working directory is the mounted volume
WORKDIR /data

# Default to interactive shell
ENTRYPOINT ["/bin/sh"]

# Example commands (run interactively):
#
# Download GGUF with aria2 (fastest, resumable):
#   aria2c -x 16 -s 16 -c \
#     "https://huggingface.co/TheBloke/model/resolve/main/model.Q4_K_M.gguf" \
#     -o model.Q4_K_M.gguf
#
# Download from HuggingFace Hub:
#   huggingface-cli download Qwen/Qwen3-Next-80B-A3B-Instruct \
#     --include "*.gguf" \
#     --local-dir /data
#
# Login to HuggingFace (for gated models):
#   huggingface-cli login
