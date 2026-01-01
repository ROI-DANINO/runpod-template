#!/bin/bash
# ComfyUI Model Download Template
# This script shows how to download models to persistent storage
# Total models size: ~36GB

set -e

MODELS_DIR="/workspace/ComfyUI/models"
echo "================================================"
echo "ComfyUI Model Download Script"
echo "================================================"
echo "This will download ~36GB of models"
echo "Models directory: $MODELS_DIR"
echo ""

# ========================================
# Helper Functions
# ========================================

# Download from Hugging Face
download_hf() {
    local repo=$1
    local filename=$2
    local dest_dir=$3

    echo "Downloading: $filename"
    echo "  From: $repo"
    echo "  To: $dest_dir"

    mkdir -p "$dest_dir"

    # Using huggingface-cli (recommended)
    if command -v huggingface-cli &> /dev/null; then
        huggingface-cli download "$repo" "$filename" --local-dir "$dest_dir" --local-dir-use-symlinks False
    else
        # Fallback to wget with HF URL
        wget -O "$dest_dir/$filename" "https://huggingface.co/$repo/resolve/main/$filename"
    fi
}

# Download from direct URL
download_url() {
    local url=$1
    local dest_path=$2

    echo "Downloading: $(basename $dest_path)"
    echo "  From: $url"

    mkdir -p "$(dirname $dest_path)"
    wget -c "$url" -O "$dest_path"
}

# ========================================
# Text Encoders (~7.5GB)
# ========================================
echo ""
echo "=== Text Encoders (7.5GB) ==="

# Qwen 3 4B Text Encoder (7.49GB)
# TODO: Replace with actual Hugging Face repo
# download_hf "Qwen/Qwen-3-4B" "qwen_3_4b.safetensors" "$MODELS_DIR/text_encoders"

# Example alternative:
# wget -O "$MODELS_DIR/text_encoders/qwen_3_4b.safetensors" "YOUR_URL_HERE"

echo "  ⚠ Manual download required for qwen_3_4b.safetensors (7.49GB)"
echo "     Place in: $MODELS_DIR/text_encoders/"

# ========================================
# UNet Models (~12GB)
# ========================================
echo ""
echo "=== UNet Models (12GB) ==="

# Z-Image Turbo BF16 (11.46GB)
# TODO: Replace with actual source
# download_hf "YOUR_REPO/z-image-turbo" "z_image_turbo_bf16.safetensors" "$MODELS_DIR/unet"

echo "  ⚠ Manual download required for z_image_turbo_bf16.safetensors (11.46GB)"
echo "     Place in: $MODELS_DIR/unet/"

# ========================================
# Model Patches / ControlNet (~16GB)
# ========================================
echo ""
echo "=== Model Patches / ControlNet (16GB) ==="

# Z-Image Turbo Fun ControlNet models
# These appear to be custom or private models

echo "  ⚠ Manual download required:"
echo "     - Z-Image-Turbo-Fun-Controlnet-Tile-2.1-8steps.safetensors (6.25GB)"
echo "     - Z-Image-Turbo-Fun-Controlnet-Union-2.1-8steps.safetensors (6.25GB)"
echo "     - Z-Image-Turbo-Fun-Controlnet-Union.safetensors (2.89GB)"
echo "     Place in: $MODELS_DIR/model_patches/"

# ========================================
# VAE Models (~322MB)
# ========================================
echo ""
echo "=== VAE Models (322MB) ==="

# Autoencoder
# download_hf "YOUR_REPO/vae" "ae.safetensors" "$MODELS_DIR/vae"

echo "  ⚠ Manual download required for ae.safetensors (319.77MB)"
echo "     Place in: $MODELS_DIR/vae/"

# ========================================
# LoRA Models (~84MB)
# ========================================
echo ""
echo "=== LoRA Models (84MB) ==="

# LYR1 Z-Image V1
# download_hf "YOUR_REPO/loras" "LYR1_z-image_v1.safetensors" "$MODELS_DIR/loras"

echo "  ⚠ Manual download required for LYR1_z-image_v1.safetensors (81.15MB)"
echo "     Place in: $MODELS_DIR/loras/"

# ========================================
# Standard Models (Optional)
# ========================================
echo ""
echo "=== Optional Standard Models ==="
echo "You may want to download these common models:"

# CLIP Models
echo ""
echo "CLIP Text Encoders (for Stable Diffusion):"
echo "  Download from: https://huggingface.co/openai/clip-vit-large-patch14"
# download_hf "openai/clip-vit-large-patch14" "pytorch_model.bin" "$MODELS_DIR/clip"

# CLIP Vision
echo "  Download CLIP Vision from: https://huggingface.co/openai/clip-vit-large-patch14"
# download_hf "openai/clip-vit-large-patch14" "pytorch_model.bin" "$MODELS_DIR/clip_vision"

# Upscale Models
echo ""
echo "Upscale Models:"
echo "  RealESRGAN: https://github.com/xinntao/Real-ESRGAN/releases"
# download_url "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth" "$MODELS_DIR/upscale_models/RealESRGAN_x4plus.pth"

# ControlNet Models
echo ""
echo "ControlNet Models:"
echo "  Download from: https://huggingface.co/lllyasviel/ControlNet-v1-1"
# download_hf "lllyasviel/ControlNet-v1-1" "control_v11p_sd15_openpose.pth" "$MODELS_DIR/controlnet"

# ========================================
# Summary
# ========================================
echo ""
echo "================================================"
echo "Model Download Summary"
echo "================================================"
echo ""
echo "Required models (~36GB):"
echo "  ✓ text_encoders: 7.5GB"
echo "  ✓ unet: 12GB"
echo "  ✓ model_patches: 16GB"
echo "  ✓ vae: 322MB"
echo "  ✓ loras: 84MB"
echo ""
echo "⚠ IMPORTANT:"
echo "The models in this setup appear to be custom/private."
echo "You need to:"
echo "  1. Identify the source of each model"
echo "  2. Update this script with correct URLs/repos"
echo "  3. Run the script to download to persistent storage"
echo ""
echo "For RunPod:"
echo "  - Attach network storage volume to your pod"
echo "  - Mount to /workspace/ComfyUI/models"
echo "  - Download models once to the volume"
echo "  - They'll persist across pod restarts"
echo ""

# ========================================
# Alternative: Copy from existing setup
# ========================================
echo "================================================"
echo "Alternative: Copy from Existing Setup"
echo "================================================"
echo ""
echo "If you have models in another location:"
echo ""
echo "  rsync -avP /source/models/ $MODELS_DIR/"
echo ""
echo "Or use network storage:"
echo "  1. Upload models to RunPod Network Volume"
echo "  2. Mount volume to /workspace/ComfyUI/models"
echo "  3. No copying needed!"
echo ""

# ========================================
# Install huggingface-cli if needed
# ========================================
if ! command -v huggingface-cli &> /dev/null; then
    echo "Installing huggingface-cli for downloads..."
    pip install -U "huggingface_hub[cli]"
fi

echo ""
echo "Script complete!"
echo "Update URLs above and uncomment download commands to use."
