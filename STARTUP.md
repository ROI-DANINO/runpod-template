# Automated Startup System

This RunPod template features an **automated startup system** that downloads essential models on first run and starts ComfyUI ready to use.

## How It Works

### First Run (No Models)
1. **Model Check**: Startup script checks for essential models in `/workspace/ComfyUI/models/`
2. **Auto-Download**: If models are missing, automatically downloads ~19GB of essential models
3. **Progress Logging**: Shows download progress in pod logs and saves to `/workspace/startup.log`
4. **Retry Logic**: Up to 3 retry attempts with 10-second delays if downloads fail
5. **Verification**: Verifies all models downloaded successfully
6. **ComfyUI Start**: Launches ComfyUI at `http://localhost:8188`

**Expected time**: 10-30 minutes depending on network speed

### Subsequent Runs (Models Exist)
1. **Quick Check**: Verifies essential models exist (~1 second)
2. **ComfyUI Start**: Immediately launches ComfyUI

**Expected time**: 5-10 seconds to start

### Failed Downloads
- Automatic retry up to 3 times
- 10-second delay between retries
- Detailed error logging to `/workspace/startup.log`
- Pod will fail to start if downloads fail after all retries

## Essential Models

The startup script automatically downloads these essential models (19.3GB total):

| Model | Size | Category | Purpose |
|-------|------|----------|---------|
| `qwen_3_4b.safetensors` | 7.49GB | text_encoders | Qwen 3 4B text encoder |
| `z_image_turbo_bf16.safetensors` | 11.46GB | unet | Z-Image Turbo UNet (main model) |
| `ae.safetensors` | 319MB | vae | Autoencoder for Z-Image |

These models provide the minimum functionality for:
- Z-Image Turbo image generation
- Basic video generation workflows
- Text-to-image processing

## Files

- **`startup.sh`**: Main startup script (runs automatically)
- **`sync-models.sh`**: Model download utility (called by startup.sh)
- **`model-inventory.json`**: Model inventory database
- **`/workspace/startup.log`**: Detailed startup and download logs

## Usage

### Normal Operation

Simply deploy the template - no manual intervention needed!

1. **Deploy** the RunPod template
2. **Wait** for models to download (first run only)
3. **Access** ComfyUI when ready

Monitor progress in the pod logs.

### Manual Model Downloads

If you want to download additional models manually:

```bash
# Download recommended models (22.3GB)
cd /workspace
./sync-models.sh recommended

# Download all models (51.8GB)
./sync-models.sh all

# Download specific category
./sync-models.sh vae
./sync-models.sh loras
./sync-models.sh upscale_models
```

See `sync-models.sh --help` for all options.

### Viewing Logs

```bash
# View startup log
cat /workspace/startup.log

# Follow startup log in real-time
tail -f /workspace/startup.log

# View pod logs (includes startup output)
# Use RunPod UI or kubectl logs
```

## Troubleshooting

### Models Not Downloading

**Check logs:**
```bash
cat /workspace/startup.log
```

**Common causes:**
- Network connectivity issues
- Insufficient disk space (need ~25GB free for essential models)
- Model URLs changed or unavailable

**Solution:**
- Check network connectivity
- Verify disk space: `df -h /workspace`
- Try manual download: `/workspace/sync-models.sh essential --force`

### ComfyUI Won't Start

**Check if models downloaded:**
```bash
ls -lh /workspace/ComfyUI/models/text_encoders/
ls -lh /workspace/ComfyUI/models/unet/
ls -lh /workspace/ComfyUI/models/vae/
```

**Verify essential models exist:**
- `text_encoders/qwen_3_4b.safetensors` (7.49GB)
- `unet/z_image_turbo_bf16.safetensors` (11.46GB)
- `vae/ae.safetensors` (319MB)

**Manual start:**
```bash
cd /workspace/ComfyUI
python3 main.py --listen 0.0.0.0 --port 8188
```

### Download Failed After Retries

**Check logs for specific error:**
```bash
grep ERROR /workspace/startup.log
```

**Force redownload:**
```bash
cd /workspace
./sync-models.sh essential --force
```

**Check specific model:**
```bash
# List models in inventory
./sync-models.sh --list

# Try downloading specific category
./sync-models.sh text_encoders
```

### Disk Space Issues

**Check available space:**
```bash
df -h /workspace
```

**Space requirements:**
- Essential models: ~20GB
- Recommended models: ~25GB
- All models: ~55GB
- Plus space for outputs and temp files

**Cleanup if needed:**
```bash
# Remove temp downloads
rm -rf /tmp/comfyui-downloads/*

# Remove old outputs
rm -rf /workspace/ComfyUI/output/*
```

## Health Check

The Docker container includes a health check that:
- Starts checking after 30 minutes (allows time for model downloads)
- Checks every 30 seconds
- Considers pod unhealthy after 3 failed checks
- Verifies ComfyUI is responding on port 8188

## Configuration

### Change Models Base Directory

Set environment variable before running:
```bash
export MODELS_BASE_DIR=/custom/path
./startup.sh
```

### Skip Model Download

If you want to manually manage models:

1. **Edit Dockerfile** and change CMD back to:
   ```dockerfile
   CMD ["python3", "main.py", "--listen", "0.0.0.0", "--port", "8188"]
   ```

2. **Or** pre-populate models before first run

### Customize Essential Models

Edit `startup.sh` and modify the `ESSENTIAL_MODELS` array:

```bash
ESSENTIAL_MODELS=(
    "text_encoders/qwen_3_4b.safetensors"
    "unet/z_image_turbo_bf16.safetensors"
    "vae/ae.safetensors"
    # Add more models here
)
```

## Technical Details

### Retry Logic
- **Max retries**: 3 attempts
- **Retry delay**: 10 seconds
- **Timeout**: None (downloads can take as long as needed)

### Model Verification
- Checks file exists
- Checks file size > 0 bytes
- Optionally verifies SHA256 checksums (if provided in inventory)

### Logging
- **stdout/stderr**: Colorized output with progress
- **startup.log**: Complete log with timestamps
- **Both**: All output written to both destinations

### Error Handling
- Missing sync-models.sh: Fatal error
- Download failure: Retry with backoff
- Verification failure: Retry download
- All retries failed: Exit with error code 1

## Performance

### First Run Timeline
```
0:00 - Container starts
0:01 - System info displayed
0:02 - Model check begins
0:03 - Download starts (~19GB)
10:00 - Downloads complete (typical)
10:30 - Model verification
10:31 - ComfyUI starts
10:40 - ComfyUI ready
```

### Subsequent Run Timeline
```
0:00 - Container starts
0:01 - System info displayed
0:02 - Model check (all found)
0:03 - ComfyUI starts
0:12 - ComfyUI ready
```

## Production Deployment

This startup system is designed for production use:

✅ **Fully automated** - No manual intervention
✅ **Idempotent** - Safe to restart multiple times
✅ **Resilient** - Automatic retries on failure
✅ **Verbose logging** - Easy troubleshooting
✅ **Fast restarts** - Quick startup when models exist
✅ **Health checks** - Kubernetes/RunPod compatible

Deploy and access - that's it!
