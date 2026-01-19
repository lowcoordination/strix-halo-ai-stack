# LLM Logistics & Maintenance Container Context

## Purpose
This container is a specialized "Logistics & Maintenance" environment designed for managing Large Language Model (LLM) artifacts. It is **not** for inference. Its primary roles are:
1.  **High-Speed Ingestion:** Downloading heavy model weights (safetensors, GGUF) via multi-threaded tools.
2.  **Transformation:** converting, quantizing, and splitting model files.
3.  **Transport:** Efficiently moving artifacts to local NAS (QNAP) or cloud storage.

## System Environment
* **OS:** Debian-based (Python 3.11 Slim)
* **Shell:** `/bin/bash` (Default Entrypoint)
* **Key Env Vars:**
    * `HF_HUB_ENABLE_HF_TRANSFER=1`: Enables Rust-based high-speed downloads for `huggingface-cli`.

## Tool Inventory & Usage Guide

### 1. Model Downloading
**A. huggingface-cli (Preferred for HF)**
* **Status:** Pre-configured with `hf_transfer` for max bandwidth.
* **Authentication:** Run `huggingface-cli login` first (requires explicit token or volume-mounted `~/.cache/huggingface`).
* **Usage:**
    ```bash
    # Download specific file to current dir
    huggingface-cli download <repo_id> <filename> --local-dir . --local-dir-use-symlinks False

    # Download entire repo (use with caution for large repos)
    huggingface-cli download <repo_id> --local-dir .
    ```

**B. aria2c (Generic High-Speed)**
* **Use Case:** Direct links (URL) or heavily throttled servers.
* **Recommended Flags:** `-x 16` (16 connections), `-s 16` (split into 16 parts).
* **Usage:**
    ```bash
    aria2c -x 16 -s 16 <url>
    ```

### 2. Model Processing (llama.cpp)
*Binaries are located in `/usr/local/bin/` and are in the global PATH.*

**A. Quantization (Shrinking Models)**
* **Tool:** `llama-quantize`
* **Use Case:** Convert high-precision GGUF (F16/F32) to quantized GGUF (Q4_K_M, Q8_0, etc.) to save RAM.
* **Syntax:** `llama-quantize <input_f16.gguf> <output_quantized.gguf> <method>`
* **Example:**
    ```bash
    llama-quantize ./DeepSeek-70B.F16.gguf ./DeepSeek-70B.Q4_K_M.gguf Q4_K_M
    ```

**B. Splitting (Archival/Storage)**
* **Tool:** `llama-gguf-split`
* **Use Case:** Splitting large (>50GB) single files for FAT32 drives or specific NAS constraints.
* **Usage:**
    ```bash
    # Split a file
    llama-gguf-split --split --input <model.gguf> --output <model-split.gguf>

    # Merge split files back
    llama-gguf-split --merge --input <model-split.gguf> --output <model-merged.gguf>
    ```

### 3. Model Management (Ollama)
**A. Ollama CLI (Client Only)**
* **Status:** Client binary installed. Requires connection to an external Ollama server (host or network).
* **Environment:** Set `OLLAMA_HOST` if not running on localhost.
* **Usage:**
    ```bash
    # Create a model from a local GGUF
    # 1. Create a file named 'Modelfile' with content: FROM ./my-quantized-model.gguf
    # 2. Run create:
    ollama create my-custom-model -f Modelfile

    # Push to remote library (if authenticated)
    ollama push my-namespace/my-model
    ```

### 4. Storage & Logistics
**A. ncdu (Disk Usage)**
* **Usage:** `ncdu`
* **Note:** Use this to visualize storage consumption inside the container before exporting.

**B. rclone (Transport)**
* **Status:** Installed but requires configuration.
* **Best Practice:** Mount your host's rclone config:
    `-v ~/.config/rclone:/root/.config/rclone`
* **Usage:**
    ```bash
    # Copy from container to NAS alias
    rclone copy ./my-new-model.gguf mynas:/AI_Models/ --progress
    ```

### 5. Python Utilities
* **Libraries:** `numpy`, `sentencepiece`, `gguf` (package), `protobuf`.
* **Note:** These dependencies support conversion scripts (e.g., `convert_hf_to_gguf.py`). If you need the raw conversion script, curl it dynamically:
    ```bash
    wget [https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py](https://raw.githubusercontent.com/ggerganov/llama.cpp/master/convert_hf_to_gguf.py)
    python3 convert_hf_to_gguf.py ...
    ```
