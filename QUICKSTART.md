# ComfyUI RunPod Template - Quick Start Guide

## One-Command Test (Local)

Test the entire build locally before pushing to RunPod:

```bash
cd /workspace/runpod-template && chmod +x build.sh && ./build.sh test
```

This will:
1. Build the Docker image (~15-30 minutes)
2. Create necessary directories
3. Start ComfyUI on http://localhost:8188
4. Mount local directories for models/output

Press `Ctrl+C` to stop.

## Quick Commands

### Build Only
```bash
./build.sh build
```

### Test with Docker Compose
```bash
./build.sh run
```

### Push to Docker Hub
```bash
# Login first
docker login

# Push
./build.sh push
```

### Clean Up
```bash
./build.sh clean
```

## Manual Docker Commands

### Build
```bash
docker build -t comfyui-runpod:latest .
```

### Run
```bash
docker run --gpus all \
  -p 8188:8188 \
  -v $(pwd)/models:/workspace/ComfyUI/models \
  -v $(pwd)/output:/workspace/ComfyUI/output \
  comfyui-runpod:latest
```

### Push to Docker Hub
```bash
# Replace YOUR_USERNAME with your Docker Hub username
docker tag comfyui-runpod:latest YOUR_USERNAME/comfyui-runpod:latest
docker push YOUR_USERNAME/comfyui-runpod:latest
```

## Using Docker Compose

```bash
# Start
docker-compose up -d

# View logs
docker-compose logs -f

# Stop
docker-compose down
```

## Verify GPU Access

```bash
# After starting the container
docker exec -it comfyui-dev nvidia-smi

# Check PyTorch CUDA
docker exec -it comfyui-dev python3 -c "import torch; print(f'CUDA Available: {torch.cuda.is_available()}'); print(f'CUDA Version: {torch.version.cuda}')"
```

## Access ComfyUI

- **Local:** http://localhost:8188
- **RunPod:** https://YOUR_POD_ID-8188.proxy.runpod.net

## Next Steps

1. **Test locally** - Ensure everything works
2. **Download models** - Use `model-download-template.sh` as reference
3. **Push to Docker Hub** - Make it available for RunPod
4. **Create RunPod Template** - Use your pushed image
5. **Deploy Pod** - Select GPU and start generating!

## Troubleshooting Quick Checks

```bash
# Check if image built successfully
docker images | grep comfyui-runpod

# Check if NVIDIA runtime works
docker run --rm --gpus all nvidia/cuda:12.8.0-base-ubuntu22.04 nvidia-smi

# View container logs
docker logs comfyui-dev

# Interactive shell in container
docker exec -it comfyui-dev bash
```

## File Structure After Build

```
/workspace/runpod-template/
├── Dockerfile
├── requirements.txt
├── setup-custom-nodes.sh
├── model-download-template.sh
├── docker-compose.yml
├── build.sh
├── .dockerignore
├── README.md
├── QUICKSTART.md
├── models/          (created by build.sh)
├── output/          (created by build.sh)
├── input/           (created by build.sh)
└── user/            (created by build.sh)
```

## Estimated Times

- **Initial build:** 15-30 minutes
- **Rebuild (with cache):** 2-5 minutes
- **First startup:** 30-60 seconds
- **Subsequent startups:** 10-20 seconds

## System Requirements for Local Testing

- Docker 20.10+
- NVIDIA GPU with compute capability 8.9+ (RTX 5090 or similar)
- NVIDIA drivers 525.60.13+
- NVIDIA Container Toolkit installed
- 32GB+ RAM recommended
- 50GB+ free disk space

## For RunPod Deployment

After successful local test:

1. Push to Docker Hub: `./build.sh push`
2. Go to RunPod Templates
3. Create new template with your image
4. Deploy pod with RTX 5090
5. Attach network volume for models
6. Access via RunPod proxy URL

See full README.md for detailed RunPod deployment instructions.
