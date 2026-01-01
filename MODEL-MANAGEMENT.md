# ComfyUI Model Management System

A comprehensive system for managing, downloading, and verifying models for ComfyUI.

## Overview

The model management system consists of three components:

1. **model-inventory.json** - Central database of all models with metadata
2. **sync-models.sh** - Download models based on inventory
3. **verify-models.sh** - Verify model presence and integrity

## Quick Start

### 1. Verify Current Models

Check which models you have:

```bash
./verify-models.sh all
```

### 2. Download Essential Models

Download only the required models for basic operation (19.3GB):

```bash
./sync-models.sh essential
```

### 3. Download Recommended Models

Download essential + commonly used models (22.3GB):

```bash
./sync-models.sh recommended
```

### 4. Download All Models

Download everything (51.8GB):

```bash
./sync-models.sh all
```

## Model Inventory Structure

### Download Groups

The inventory defines three download groups:

| Group | Description | Size | Models |
|-------|-------------|------|--------|
| **essential** | Minimum for basic operation | 19.3GB | 3 models |
| **recommended** | Essential + common optional | 22.3GB | 6 models |
| **complete** | All models | 51.8GB | 18 models |

### Model Categories

Models are organized by type:

- **text_encoders** - Text encoding models (Qwen, CLIP, T5)
- **unet** - Main generation models
- **vae** - Variational autoencoders
- **loras** - LoRA adapters
- **model_patches** - ControlNet and model patches
- **clip** - CLIP text encoders
- **clip_vision** - CLIP vision encoders
- **upscale_models** - Image upscalers
- **controlnet** - ControlNet models
- **checkpoints** - Full model checkpoints
- **embeddings** - Text embeddings

## Using sync-models.sh

### Basic Usage

```bash
# Download by group
./sync-models.sh essential
./sync-models.sh recommended
./sync-models.sh all

# Download by category
./sync-models.sh vae
./sync-models.sh loras
./sync-models.sh controlnet
```

### Advanced Options

```bash
# Dry run (show what would be downloaded)
./sync-models.sh --dry-run all

# Force redownload
./sync-models.sh --force essential

# Verify before downloading
./sync-models.sh --verify recommended

# Skip models without URLs (custom models)
./sync-models.sh --skip-custom all

# Custom models directory
./sync-models.sh --dir /custom/path all

# List all models in inventory
./sync-models.sh --list

# List categories
./sync-models.sh --categories

# Show help
./sync-models.sh --help
```

### Features

- **Resume Downloads** - Interrupted downloads can be resumed
- **Size Verification** - Checks file size after download
- **SHA256 Verification** - Verifies checksums when available
- **Progress Bars** - Visual download progress
- **Parallel Downloads** - Download multiple files concurrently
- **Alternate URLs** - Falls back to alternate sources if primary fails

## Using verify-models.sh

### Basic Usage

```bash
# Verify all models
./verify-models.sh all

# Verify specific group
./verify-models.sh essential
./verify-models.sh recommended

# Verify specific category
./verify-models.sh vae
./verify-models.sh controlnet
```

### Advanced Options

```bash
# Show only summary
./verify-models.sh --summary all

# Quiet mode (errors only)
./verify-models.sh --quiet all

# Check SHA256 checksums (slower)
./verify-models.sh --check-sha256 all

# List only missing models
./verify-models.sh --list-missing all

# List only mismatched models
./verify-models.sh --list-mismatched all

# Output as JSON
./verify-models.sh --json all > report.json

# Custom directory
./verify-models.sh --dir /custom/path all
```

### Output Colors

- 🟢 **Green (✓)** - Model OK (present with correct size)
- 🔴 **Red (✗)** - Model missing or required model absent
- 🟡 **Yellow (⚠)** - Size mismatch or checksum error

### Exit Codes

- `0` - All required models verified successfully
- `1` - Some models missing or mismatched
- `2` - Script error

## Model Inventory Format

### Model Entry Structure

```json
{
  "name": "model_name.safetensors",
  "type": "vae",
  "category": "vae",
  "size_bytes": 319770000,
  "size_human": "319.77MB",
  "source": "huggingface",
  "url": "https://huggingface.co/...",
  "alternate_url": "",
  "sha256": "abc123...",
  "required_for": ["workflow-name"],
  "optional": false,
  "notes": "Description"
}
```

### Adding Custom Models

Edit `model-inventory.json` and add your model to the appropriate category:

```json
{
  "models": {
    "vae": [
      {
        "name": "my-custom-vae.safetensors",
        "type": "vae",
        "category": "vae",
        "size_bytes": 500000000,
        "size_human": "500MB",
        "source": "custom",
        "url": "https://example.com/my-custom-vae.safetensors",
        "alternate_url": "",
        "sha256": "",
        "required_for": ["my-workflow"],
        "optional": true,
        "notes": "My custom VAE"
      }
    ]
  }
}
```

Then sync:

```bash
./sync-models.sh vae
```

## Workflow-Specific Models

### Z-Image Turbo Workflow

Required models (19.3GB):
```bash
./sync-models.sh essential
```

Models:
- `text_encoders/qwen_3_4b.safetensors` (7.49GB)
- `unet/z_image_turbo_bf16.safetensors` (11.46GB)
- `vae/ae.safetensors` (319.77MB)

Optional:
- `loras/LYR1_z-image_v1.safetensors` (81.15MB)
- `model_patches/Z-Image-Turbo-Fun-Controlnet-Union.safetensors` (2.89GB)

### Video Generation with RIFE

Required models (same as Z-Image Turbo):
```bash
./sync-models.sh essential
```

Optional upscaler:
```bash
./sync-models.sh upscale_models
```

### Character Replacement (MoCha)

Required:
```bash
./sync-models.sh essential
```

Optional for better control:
```bash
./sync-models.sh controlnet
./sync-models.sh clip_vision
```

## Common Workflows

### First-Time Setup

```bash
# 1. Check what you need
./verify-models.sh essential

# 2. Download required models
./sync-models.sh essential

# 3. Verify download
./verify-models.sh essential

# 4. Optional: Download additional models
./sync-models.sh --skip-custom all
```

### Adding New Models

```bash
# 1. Add model to model-inventory.json

# 2. Verify it's recognized
./sync-models.sh --list

# 3. Download
./sync-models.sh [category]

# 4. Verify
./verify-models.sh [category]
```

### Migrating to New Pod

```bash
# Option 1: Use network volume (recommended)
# - Attach same network volume to new pod
# - Models are already there!

# Option 2: Download on new pod
./sync-models.sh recommended

# Option 3: Copy from another location
rsync -avP /old/location/models/ /workspace/ComfyUI/models/
./verify-models.sh all
```

### Troubleshooting Downloads

```bash
# Check what's missing
./verify-models.sh --list-missing all

# Download with verification
./sync-models.sh --verify essential

# Force redownload of corrupted files
./verify-models.sh --list-mismatched all
./sync-models.sh --force [category]

# Skip custom models (no URLs)
./sync-models.sh --skip-custom all
```

## Custom Models (No URLs)

Some models in the inventory don't have public URLs:

- `text_encoders/qwen_3_4b.safetensors`
- `unet/z_image_turbo_bf16.safetensors`
- `model_patches/Z-Image-Turbo-Fun-*`
- `vae/ae.safetensors`
- `loras/LYR1_z-image_v1.safetensors`

These are custom or private models. To use them:

1. **Obtain the models** from your source
2. **Update URLs** in `model-inventory.json`
3. **Run sync** to download

Or manually place them in the correct directories:

```bash
# Manual placement
cp qwen_3_4b.safetensors /workspace/ComfyUI/models/text_encoders/
cp z_image_turbo_bf16.safetensors /workspace/ComfyUI/models/unet/
# ... etc

# Verify placement
./verify-models.sh essential
```

## Storage Recommendations

### Local Development

```bash
# Minimum (essential only)
./sync-models.sh essential
# Space needed: 20GB

# Recommended
./sync-models.sh recommended
# Space needed: 25GB
```

### RunPod Deployment

**Option 1: Network Volume (Recommended)**
- Create 100GB+ network volume
- Mount to `/workspace/ComfyUI/models`
- Download once, use across pods
- Persistent across pod restarts

**Option 2: Container Disk**
- Download models after pod start
- Lost on pod termination
- Faster local access
- Use for temporary/test pods

## Performance Tips

### Download Speed

```bash
# Use parallel downloads (default: 3)
./sync-models.sh --parallel 5 all

# Download specific categories first
./sync-models.sh vae          # Small, quick
./sync-models.sh upscale_models
./sync-models.sh loras
# Then large models
./sync-models.sh text_encoders
./sync-models.sh unet
```

### Storage Optimization

```bash
# Download only what you need
./sync-models.sh essential

# Skip optional models
./sync-models.sh --skip-custom recommended

# Verify before downloading to avoid duplicates
./verify-models.sh all
./sync-models.sh essential  # Only downloads missing
```

## Integration with Docker

### In Dockerfile

```dockerfile
# Copy model management scripts
COPY model-inventory.json /workspace/
COPY sync-models.sh /workspace/
COPY verify-models.sh /workspace/

# Make executable
RUN chmod +x /workspace/*.sh

# Optionally download essential models (increases image size)
# RUN /workspace/sync-models.sh --skip-custom essential
```

### At Runtime

```bash
# Start container
docker run -d \
  -v models:/workspace/ComfyUI/models \
  comfyui-runpod:latest

# Download models in running container
docker exec -it comfyui bash -c "cd /workspace && ./sync-models.sh essential"

# Verify
docker exec -it comfyui bash -c "cd /workspace && ./verify-models.sh all"
```

### In RunPod Template

Add to startup script:

```bash
#!/bin/bash
cd /workspace

# Verify models on startup
./verify-models.sh --summary essential

# Download missing essential models
./sync-models.sh essential

# Start ComfyUI
cd /workspace/ComfyUI
python3 main.py --listen 0.0.0.0 --port 8188
```

## Maintenance

### Update Inventory

1. Edit `model-inventory.json`
2. Update version in metadata
3. Run verification:

```bash
./verify-models.sh --list
```

### Check for New Models

```bash
# List what's in inventory but not downloaded
./verify-models.sh --list-missing all

# Download new models
./sync-models.sh [category]
```

### Clean Up Old Models

```bash
# Find models not in inventory
cd /workspace/ComfyUI/models
find . -name "*.safetensors" -o -name "*.pth" | while read file; do
    # Check if in inventory
    grep -q "$(basename $file)" /workspace/model-inventory.json || echo "Not in inventory: $file"
done
```

## Troubleshooting

### "jq: command not found"

The scripts will auto-install jq, but if it fails:

```bash
apt-get update && apt-get install -y jq
```

### Download Fails

```bash
# Check URL in inventory
./sync-models.sh --list | grep model-name

# Try manual download
wget -c URL -O /workspace/ComfyUI/models/category/filename

# Verify
./verify-models.sh category
```

### Size Mismatch

```bash
# List mismatched
./verify-models.sh --list-mismatched all

# Force redownload
./sync-models.sh --force [category]
```

### Permission Denied

```bash
# Make scripts executable
chmod +x *.sh

# Fix model directory permissions
chmod -R 755 /workspace/ComfyUI/models
```

## Environment Variables

```bash
# Models directory
export MODELS_BASE_DIR=/custom/path/to/models

# Temporary download directory
export TEMP_DIR=/custom/tmp

# Use in scripts
./sync-models.sh essential
./verify-models.sh all
```

## See Also

- [README.md](README.md) - Main documentation
- [QUICKSTART.md](QUICKSTART.md) - Quick start guide
- [model-download-template.sh](model-download-template.sh) - Manual download template

---

**Model management system for ComfyUI RunPod Template v1.0.0**
