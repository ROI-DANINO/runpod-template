# ComfyUI RunPod Template for AI Video Generation

A production-ready Docker template for running ComfyUI on RunPod with support for AI video generation workflows including MoCha (character replacement), RIFE (frame interpolation), and optimizations for RTX 5090 GPUs.

## Features

- **ComfyUI v0.7.0** with all custom nodes pre-installed
- **PyTorch 2.9.1** with CUDA 12.8 support
- **Python 3.12.12** for latest compatibility
- **RTX 5090 Optimized** (Compute Capability 8.9+)
- **13 Custom Nodes** including Manager, KJNodes, VideoHelperSuite, and more
- **Persistent Storage** support for models and outputs
- **Fast Startup** - No model downloads in image (<10GB)
- **Health Checks** built-in

## Contents

- `Dockerfile` - Multi-stage Docker build configuration
- `requirements.txt` - All Python dependencies with pinned versions
- `setup-custom-nodes.sh` - Automated custom node installation
- `model-download-template.sh` - Template for downloading models
- `.dockerignore` - Optimized build context
- `README.md` - This file

## System Requirements

### Hardware
- **GPU:** NVIDIA RTX 5090 (or compatible with Compute Capability 8.9+)
- **VRAM:** 24GB+ recommended
- **RAM:** 32GB+ recommended
- **Storage:**
  - Docker image: ~10GB
  - Persistent volume: 50-100GB (for models and outputs)

### Software
- Docker 20.10+
- NVIDIA Container Toolkit
- RunPod account (for cloud deployment)

## Quick Start

### 1. Build the Docker Image Locally

```bash
# Clone or download this template
cd /workspace/runpod-template

# Build the image
docker build -t comfyui-runpod:latest .

# This will take 15-30 minutes depending on your connection
```

### 2. Test Locally

```bash
# Run with GPU support
docker run --gpus all \
  -p 8188:8188 \
  -v $(pwd)/models:/workspace/ComfyUI/models \
  -v $(pwd)/output:/workspace/ComfyUI/output \
  comfyui-runpod:latest

# Access ComfyUI at: http://localhost:8188
```

### 3. Push to Docker Hub

```bash
# Login to Docker Hub
docker login

# Tag the image
docker tag comfyui-runpod:latest YOUR_DOCKERHUB_USERNAME/comfyui-runpod:latest

# Push to Docker Hub
docker push YOUR_DOCKERHUB_USERNAME/comfyui-runpod:latest
```

## RunPod Deployment

### Method 1: Create RunPod Template (Recommended)

1. **Upload Image to Docker Hub**
   - Follow step 3 above to push your image

2. **Create RunPod Template**
   - Go to [RunPod Templates](https://www.runpod.io/console/user/templates)
   - Click "New Template"
   - Fill in:
     - **Template Name:** ComfyUI Video Generation
     - **Container Image:** `YOUR_DOCKERHUB_USERNAME/comfyui-runpod:latest`
     - **Container Disk:** 15 GB
     - **Expose HTTP Ports:** `8188`
     - **Expose TCP Ports:** (leave empty)
     - **Environment Variables:** (optional, see below)

3. **Configure Storage**
   - **Network Volume:** Recommended for models (attach to `/workspace/ComfyUI/models`)
   - **Container Disk:** For outputs and temp files

4. **Deploy Pod**
   - Select template
   - Choose GPU (RTX 5090 or compatible)
   - Attach network volume
   - Start pod

### Method 2: Direct Docker Image on RunPod

```bash
# On RunPod pod terminal
docker pull YOUR_DOCKERHUB_USERNAME/comfyui-runpod:latest
docker run --gpus all -p 8188:8188 YOUR_DOCKERHUB_USERNAME/comfyui-runpod:latest
```

## Environment Variables

Optional environment variables you can set:

```bash
# Custom ComfyUI arguments
COMFYUI_ARGS="--listen 0.0.0.0 --port 8188"

# CUDA settings
CUDA_VISIBLE_DEVICES=0
TORCH_CUDA_ARCH_LIST=8.9

# Python optimizations
PYTHONUNBUFFERED=1
```

## Model Setup

### Option 1: Network Volume (Recommended for RunPod)

1. Create a RunPod Network Volume
2. Attach to your pod at `/workspace/ComfyUI/models`
3. Download models once using the template script:

```bash
# On your pod
cd /workspace
chmod +x model-download-template.sh
./model-download-template.sh
```

4. Models persist across pod restarts

### Option 2: Manual Model Upload

Required models (~36GB total):

| Directory | File | Size | Source |
|-----------|------|------|--------|
| `text_encoders/` | qwen_3_4b.safetensors | 7.49GB | [Update with source] |
| `unet/` | z_image_turbo_bf16.safetensors | 11.46GB | [Update with source] |
| `model_patches/` | Z-Image-Turbo-Fun-Controlnet-Tile-2.1-8steps.safetensors | 6.25GB | [Update with source] |
| `model_patches/` | Z-Image-Turbo-Fun-Controlnet-Union-2.1-8steps.safetensors | 6.25GB | [Update with source] |
| `model_patches/` | Z-Image-Turbo-Fun-Controlnet-Union.safetensors | 2.89GB | [Update with source] |
| `vae/` | ae.safetensors | 319.77MB | [Update with source] |
| `loras/` | LYR1_z-image_v1.safetensors | 81.15MB | [Update with source] |

**Note:** These appear to be custom models. Update the sources with actual URLs/repositories.

### Option 3: Copy from Existing Setup

```bash
# Using rsync
rsync -avP /source/models/ /workspace/ComfyUI/models/

# Or using RunPod CLI
runpod upload /local/models/ pod-id:/workspace/ComfyUI/models/
```

## Installed Custom Nodes

The following custom nodes are pre-installed:

1. **ComfyUI-Manager** - Node package manager
2. **ComfyUI-KJNodes** - Video and image utilities
3. **Civicomfy** - Civitai integration
4. **ComfyUI-RunpodDirect** - RunPod integration
5. **ComfyUI-eesahesNodes** - Diffusers support
6. **anynode** - Multi-model support
7. **comfyui-videohelpersuite** - Video processing (RIFE integration)
8. **comfyui_controlnet_aux** - ControlNet preprocessors
9. **comfyui-hunyuanvideowrapper** - Hunyuan video model support
10. **comfyui_llm_party** - LLM integration
11. **ComfyUI-Crystools** - Crystal tools
12. **ComfyUI-JoyCaption** - Image captioning

## Accessing ComfyUI

### Local
- **URL:** http://localhost:8188
- **API:** http://localhost:8188/api

### RunPod
- **URL:** https://YOUR_POD_ID-8188.proxy.runpod.net
- Find the URL in your pod's "Connect" section

## Troubleshooting

### GPU Not Detected

```bash
# Check NVIDIA driver
nvidia-smi

# Check PyTorch CUDA
python3 -c "import torch; print(torch.cuda.is_available())"
```

### Out of Memory Errors

- Reduce batch size
- Use lower precision models (bf16/fp16)
- Close other GPU processes
- Increase swap space

### Custom Node Errors

```bash
# Reinstall custom nodes
cd /workspace/ComfyUI/custom_nodes
rm -rf NODE_NAME
/tmp/setup-custom-nodes.sh
```

### Port Already in Use

```bash
# Change port in startup
docker run -p 8189:8188 ...  # Use 8189 instead
```

## Performance Optimization

### For RTX 5090

The image is optimized for compute capability 8.9+:
- FP8 precision support (fp8_e4m3fn)
- Tensor cores optimized
- CUDA 12.8 for latest features

### Memory Management

```bash
# Enable unified memory
export PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True

# Use CPU offloading for large models
# Configure in ComfyUI settings
```

### SageAttention (Optional)

For additional optimization, install SageAttention:

```bash
# After starting the container
pip install sageattention
```

**Note:** Requires CUDA 12.8 and compute capability 8.9+

## Volume Mounts

Recommended volume structure:

```bash
docker run --gpus all \
  -p 8188:8188 \
  -v /path/to/models:/workspace/ComfyUI/models \      # Persistent models
  -v /path/to/output:/workspace/ComfyUI/output \      # Outputs
  -v /path/to/input:/workspace/ComfyUI/input \        # Input files
  -v /path/to/user:/workspace/ComfyUI/user \          # User workflows/settings
  comfyui-runpod:latest
```

## Building from Source

### Prerequisites

```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Install NVIDIA Container Toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | \
  sudo tee /etc/apt/sources.list.d/nvidia-docker.list
sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
sudo systemctl restart docker
```

### Build Options

```bash
# Standard build
docker build -t comfyui-runpod:latest .

# Build with specific CUDA architecture
docker build --build-arg TORCH_CUDA_ARCH_LIST="8.9" -t comfyui-runpod:latest .

# Build with cache from previous build
docker build --cache-from comfyui-runpod:latest -t comfyui-runpod:v2 .
```

## Development

### Modify Custom Nodes

Edit `setup-custom-nodes.sh` to add/remove nodes:

```bash
# Add new node
install_node "CustomNodeName" "https://github.com/user/repo.git"

# Rebuild image
docker build -t comfyui-runpod:dev .
```

### Update Dependencies

Edit `requirements.txt` and rebuild:

```bash
# Add new package
echo "new-package==1.0.0" >> requirements.txt

# Rebuild
docker build -t comfyui-runpod:dev .
```

## Cost Estimation (RunPod)

Approximate costs for RTX 5090 pod:

- **On-Demand:** ~$1.50-2.00/hour
- **Spot:** ~$0.50-1.00/hour (cheaper but can be interrupted)
- **Network Storage:** ~$0.10/GB/month

**Monthly cost estimate for 24/7 usage:**
- Spot instance: ~$360-720/month
- Storage (100GB): ~$10/month

**Recommended:** Use spot instances for development, on-demand for production.

## Support

### Resources
- [ComfyUI Documentation](https://github.com/comfyanonymous/ComfyUI)
- [RunPod Documentation](https://docs.runpod.io/)
- [CUDA 12.8 Release Notes](https://docs.nvidia.com/cuda/cuda-toolkit-release-notes/)

### Issues
- ComfyUI issues: https://github.com/comfyanonymous/ComfyUI/issues
- Custom node issues: Check individual node repositories
- RunPod issues: https://discord.gg/runpod

## License

This template follows the licenses of its components:
- ComfyUI: GPL-3.0
- Custom nodes: See individual repositories
- Docker configuration: MIT (this template)

## Changelog

### Version 1.0.0 (2026-01-01)
- Initial release
- ComfyUI v0.7.0
- PyTorch 2.9.1 + CUDA 12.8
- Python 3.12.12
- 13 pre-installed custom nodes
- RTX 5090 optimizations

## Credits

- **ComfyUI:** https://github.com/comfyanonymous/ComfyUI
- **Custom Node Developers:** See individual repositories
- **Analysis Source:** Pod analysis from 2026-01-01

---

**Built with analysis from a production RunPod instance**
