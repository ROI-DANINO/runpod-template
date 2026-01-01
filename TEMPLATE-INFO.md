# ComfyUI RunPod Template - Template Information

## Template Overview

**Name:** ComfyUI AI Video Generation Template
**Version:** 1.0.0
**Created:** 2026-01-01
**Base Image:** nvidia/cuda:12.8.0-devel-ubuntu22.04
**ComfyUI Version:** v0.7.0 (commit: f59f71cf34067d46713f6243312f7f0b360d061f)

## Template Specifications

### Software Stack
- **OS:** Ubuntu 22.04 LTS
- **CUDA:** 12.8.0
- **Python:** 3.12.12
- **PyTorch:** 2.9.1+cu128
- **ComfyUI:** 0.7.0

### Image Size
- **Estimated Size:** 8-10GB (without models)
- **Build Time:** 15-30 minutes (first build)
- **Rebuild Time:** 2-5 minutes (with cache)

### GPU Support
- **Optimized For:** RTX 5090 (Compute Capability 8.9+)
- **Also Supports:** RTX 4090, RTX 4080, A100, H100, and newer NVIDIA GPUs
- **Minimum VRAM:** 8GB (16GB+ recommended)

## Pre-installed Custom Nodes (13)

1. **ComfyUI-Manager** - Node package management
   - Repo: https://github.com/ltdrdata/ComfyUI-Manager.git

2. **ComfyUI-KJNodes** - Advanced video/image nodes
   - Repo: https://github.com/kijai/ComfyUI-KJNodes.git

3. **Civicomfy** - Civitai integration
   - Repo: https://github.com/MoonGoblinDev/Civicomfy

4. **ComfyUI-RunpodDirect** - RunPod integration
   - Repo: https://github.com/MadiatorLabs/ComfyUI-RunpodDirect

5. **ComfyUI-eesahesNodes** - Diffusers integration
   - Repo: https://github.com/EeroHeikkinen/ComfyUI-eesahesNodes

6. **anynode** - Multi-model/API support
   - Repo: https://github.com/lks-ai/anynode

7. **comfyui-videohelpersuite** - Video processing (includes RIFE)
   - Repo: https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git

8. **comfyui_controlnet_aux** - ControlNet preprocessors
   - Repo: https://github.com/Fannovel16/comfyui_controlnet_aux.git

9. **comfyui-hunyuanvideowrapper** - Hunyuan Video support
   - Repo: https://github.com/kijai/ComfyUI-HunyuanVideoWrapper.git

10. **comfyui_llm_party** - LLM integration
    - Repo: https://github.com/heshengtao/comfyui_LLM_party.git

11. **ComfyUI-Crystools** - Crystal utilities
    - Repo: https://github.com/crystian/ComfyUI-Crystools.git

12. **ComfyUI-JoyCaption** - Image captioning
    - Repo: https://github.com/MNeMoNiCuZ/ComfyUI-JoyCaption.git

13. **comfyui-multigpu** - Multi-GPU support
    - Install via ComfyUI-Manager after first startup

## Key Features

### Video Generation Support
- **MoCha:** Character replacement in videos
- **RIFE:** Frame interpolation for smooth video
- **Hunyuan Video:** Advanced video generation models
- **Video Helper Suite:** Comprehensive video I/O and processing

### Optimization
- RTX 5090 specific optimizations
- FP8 precision support (fp8_e4m3fn)
- CUDA 12.8 latest features
- Compute capability 8.9+ support
- Optional SageAttention (install separately)

### Storage Management
- Models excluded from image (persistent storage)
- Network volume support for RunPod
- Automatic directory creation
- Smart caching for dependencies

## Exposed Ports

- **8188** - ComfyUI Web Interface (HTTP)

## Volume Mounts

Recommended mount points:

| Mount Point | Purpose | Size | Persistent |
|-------------|---------|------|------------|
| `/workspace/ComfyUI/models` | Model files | 50-100GB | Yes |
| `/workspace/ComfyUI/output` | Generated outputs | Variable | Yes |
| `/workspace/ComfyUI/input` | Input files | Variable | Optional |
| `/workspace/ComfyUI/user` | Workflows/settings | <1GB | Yes |

## Environment Variables

Default environment variables set in image:

```bash
CUDA_HOME=/usr/local/cuda-12.8
PATH=/usr/local/cuda-12.8/bin:$PATH
LD_LIBRARY_PATH=/usr/local/cuda-12.8/lib64
PYTHONUNBUFFERED=1
TORCH_CUDA_ARCH_LIST=8.9
```

## Health Check

Built-in health check:
- **Endpoint:** http://localhost:8188/
- **Interval:** 30 seconds
- **Timeout:** 10 seconds
- **Start Period:** 60 seconds
- **Retries:** 3

## Startup Command

Default startup script at `/workspace/start.sh`:
```bash
cd /workspace/ComfyUI
python3 main.py --listen 0.0.0.0 --port 8188
```

## File Inventory

### Core Files
- `Dockerfile` - Main build configuration
- `requirements.txt` - Python dependencies (pinned versions)
- `docker-compose.yml` - Local testing configuration
- `.dockerignore` - Build context optimization

### Scripts
- `build.sh` - Build and deployment helper
- `setup-custom-nodes.sh` - Custom node installation
- `model-download-template.sh` - Model download template

### Documentation
- `README.md` - Complete documentation
- `QUICKSTART.md` - Quick start guide
- `TEMPLATE-INFO.md` - This file

## Dependencies Summary

### System Packages (~100)
Key system dependencies:
- Python 3.12.12 + dev tools
- CUDA Toolkit 12.8
- FFmpeg, OpenCV, media codecs
- Audio libraries (portaudio, libsndfile)
- Build tools (gcc, cmake, pkg-config)

### Python Packages (~200+)
Key Python packages:
- torch==2.9.1+cu128
- torchvision==0.24.1+cu128
- transformers==4.57.3
- diffusers (latest)
- All custom node dependencies

See `requirements.txt` for complete list with pinned versions.

## Known Limitations

1. **Models Not Included**
   - ~36GB of models must be downloaded separately
   - Use network volume or manual upload

2. **SageAttention Optional**
   - Not pre-installed (optional optimization)
   - Install manually if needed for RTX 5090

3. **Custom Models**
   - Template models appear to be custom/private
   - URLs need to be updated in `model-download-template.sh`

## Recommended Pod Configuration

### Minimum
- **GPU:** RTX 4090 or better
- **VRAM:** 16GB
- **RAM:** 16GB
- **Storage:** 100GB network volume

### Recommended
- **GPU:** RTX 5090
- **VRAM:** 24GB
- **RAM:** 32GB
- **Storage:** 200GB network volume
- **Instance Type:** Spot (cheaper) or On-Demand (guaranteed)

### Optimal
- **GPU:** RTX 5090 or H100
- **VRAM:** 24GB+
- **RAM:** 64GB
- **Storage:** 500GB network volume
- **Instance Type:** On-Demand with auto-scaling

## Cost Estimates (RunPod - USD)

**Instance Costs (per hour):**
- RTX 4090: $0.50-1.00 (spot) / $1.00-1.50 (on-demand)
- RTX 5090: $0.75-1.25 (spot) / $1.50-2.00 (on-demand)

**Storage Costs (per month):**
- Network Volume: $0.10/GB/month
- 100GB: ~$10/month
- 200GB: ~$20/month

**Example Monthly Cost:**
- Spot RTX 5090 + 200GB storage: ~$540-900 + $20 = $560-920/month
- On-demand RTX 5090 + 200GB storage: ~$1080-1440 + $20 = $1100-1460/month

## Performance Benchmarks

Expected performance on RTX 5090:

**Image Generation:**
- 512x512: 1-2 seconds
- 1024x1024: 3-5 seconds
- 2048x2048: 10-15 seconds

**Video Generation:**
- 24 frames (512x512): 30-60 seconds
- 120 frames (512x512): 2-5 minutes
- 24 frames (1024x1024): 2-5 minutes

*Actual performance depends on model, settings, and optimizations

## Maintenance

### Updating ComfyUI
```bash
cd /workspace/ComfyUI
git pull
# Rebuild image
```

### Updating Custom Nodes
```bash
cd /workspace/ComfyUI/custom_nodes/NODE_NAME
git pull
pip install -r requirements.txt
```

### Updating System Packages
Edit Dockerfile and rebuild:
```bash
docker build -t comfyui-runpod:v2 .
```

## Security Considerations

1. **No Secrets in Image** - API keys/tokens should be environment variables
2. **Non-root User** - Consider adding non-root user in production
3. **Network Exposure** - Use RunPod proxy or configure firewall
4. **Model Validation** - Verify model sources before downloading
5. **Regular Updates** - Keep system packages and Python dependencies updated

## Support and Issues

### Template Issues
- Check build logs
- Verify GPU access
- Review QUICKSTART.md troubleshooting

### ComfyUI Issues
- ComfyUI GitHub: https://github.com/comfyanonymous/ComfyUI/issues
- ComfyUI Discord: https://discord.gg/comfyui

### RunPod Issues
- RunPod Docs: https://docs.runpod.io/
- RunPod Discord: https://discord.gg/runpod

## License

This template configuration is provided as-is under MIT License.
Component licenses:
- ComfyUI: GPL-3.0
- Custom nodes: See individual repositories
- CUDA/PyTorch: See NVIDIA and PyTorch licenses

## Version History

**v1.0.0** (2026-01-01)
- Initial release
- Based on production pod analysis
- 13 custom nodes pre-installed
- RTX 5090 optimized

---

**Template created from analysis of production RunPod instance**
**Analysis date: 2026-01-01**
