#!/bin/bash
# ComfyUI RunPod Startup Script
# Automatically downloads essential models on first run, then starts ComfyUI

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Configuration
LOG_FILE="/workspace/startup.log"
MODELS_BASE_DIR="/workspace/ComfyUI/models"
SCRIPT_DIR="/workspace"
MAX_RETRIES=3
RETRY_DELAY=10

# Essential models required for basic operation
ESSENTIAL_MODELS=(
    "text_encoders/qwen_3_4b.safetensors"
    "unet/z_image_turbo_bf16.safetensors"
    "vae/ae.safetensors"
)

# Log function - writes to both stdout and log file
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    case "$level" in
        INFO)
            echo -e "${CYAN}[INFO]${NC} $message" | tee -a "$LOG_FILE"
            ;;
        SUCCESS)
            echo -e "${GREEN}[SUCCESS]${NC} $message" | tee -a "$LOG_FILE"
            ;;
        WARNING)
            echo -e "${YELLOW}[WARNING]${NC} $message" | tee -a "$LOG_FILE"
            ;;
        ERROR)
            echo -e "${RED}[ERROR]${NC} $message" | tee -a "$LOG_FILE"
            ;;
        HEADER)
            echo -e "${BOLD}${BLUE}$message${NC}" | tee -a "$LOG_FILE"
            ;;
        *)
            echo "$message" | tee -a "$LOG_FILE"
            ;;
    esac
}

# Print banner
print_banner() {
    log HEADER "============================================="
    log HEADER "  ComfyUI RunPod Instance Starting"
    log HEADER "============================================="
    echo "" | tee -a "$LOG_FILE"
}

# Display system information
show_system_info() {
    log INFO "System Information:"
    echo "" | tee -a "$LOG_FILE"

    log INFO "GPU Information:"
    nvidia-smi --query-gpu=name,memory.total,compute_cap --format=csv,noheader | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"

    log INFO "CUDA Version:"
    nvcc --version | grep "release" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"

    log INFO "PyTorch Information:"
    local cuda_available=$(python3 -c "import torch; print(torch.cuda.is_available())")
    local torch_version=$(python3 -c "import torch; print(torch.__version__)")
    echo "  CUDA Available: $cuda_available" | tee -a "$LOG_FILE"
    echo "  PyTorch Version: $torch_version" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
}

# Check if a model file exists
check_model_exists() {
    local model_path=$1
    local full_path="${MODELS_BASE_DIR}/${model_path}"

    if [ -f "$full_path" ]; then
        local size=$(stat -c%s "$full_path" 2>/dev/null || stat -f%z "$full_path" 2>/dev/null)
        if [ "$size" -gt 0 ]; then
            return 0  # Model exists and has size > 0
        fi
    fi
    return 1  # Model missing or empty
}

# Check if all essential models exist
check_essential_models() {
    log INFO "Checking for essential models..."

    local missing_models=()
    local found_count=0

    for model in "${ESSENTIAL_MODELS[@]}"; do
        if check_model_exists "$model"; then
            log SUCCESS "Found: $model"
            ((found_count++))
        else
            log WARNING "Missing: $model"
            missing_models+=("$model")
        fi
    done

    echo "" | tee -a "$LOG_FILE"

    if [ ${#missing_models[@]} -eq 0 ]; then
        log SUCCESS "All essential models are present! (${found_count}/${#ESSENTIAL_MODELS[@]})"
        return 0
    else
        log WARNING "Missing ${#missing_models[@]} of ${#ESSENTIAL_MODELS[@]} essential models"
        return 1
    fi
}

# Download essential models with retry logic
download_essential_models() {
    log HEADER "---------------------------------------------"
    log HEADER "  Downloading Essential Models (~19GB)"
    log HEADER "---------------------------------------------"
    echo "" | tee -a "$LOG_FILE"

    log INFO "This is the first run - downloading required models..."
    log INFO "Download size: approximately 19GB"
    log INFO "This may take 10-30 minutes depending on your connection"
    echo "" | tee -a "$LOG_FILE"

    local attempt=1
    local success=false

    while [ $attempt -le $MAX_RETRIES ] && [ "$success" = false ]; do
        if [ $attempt -gt 1 ]; then
            log WARNING "Retry attempt $attempt of $MAX_RETRIES"
            log INFO "Waiting ${RETRY_DELAY} seconds before retry..."
            sleep $RETRY_DELAY
        else
            log INFO "Starting download (attempt $attempt of $MAX_RETRIES)..."
        fi

        echo "" | tee -a "$LOG_FILE"

        # Run sync-models.sh script
        if [ -f "${SCRIPT_DIR}/sync-models.sh" ]; then
            # Make sure it's executable
            chmod +x "${SCRIPT_DIR}/sync-models.sh"

            # Run the download script and capture output
            if "${SCRIPT_DIR}/sync-models.sh" essential 2>&1 | tee -a "$LOG_FILE"; then
                success=true
                log SUCCESS "Model download completed successfully!"
            else
                local exit_code=$?
                log ERROR "Model download failed with exit code: $exit_code"

                if [ $attempt -lt $MAX_RETRIES ]; then
                    log WARNING "Will retry download..."
                fi
            fi
        else
            log ERROR "sync-models.sh not found at ${SCRIPT_DIR}/sync-models.sh"
            log ERROR "Cannot download models automatically"
            return 1
        fi

        ((attempt++))
    done

    echo "" | tee -a "$LOG_FILE"

    if [ "$success" = false ]; then
        log ERROR "Failed to download models after $MAX_RETRIES attempts"
        log ERROR "Please check your network connection and try again"
        return 1
    fi

    # Verify models were downloaded
    log INFO "Verifying downloaded models..."
    if check_essential_models; then
        log SUCCESS "Model verification passed!"
        return 0
    else
        log ERROR "Model verification failed - some models are still missing"
        return 1
    fi
}

# Start ComfyUI
start_comfyui() {
    log HEADER "---------------------------------------------"
    log HEADER "  Starting ComfyUI"
    log HEADER "---------------------------------------------"
    echo "" | tee -a "$LOG_FILE"

    log INFO "ComfyUI will be available at: http://localhost:8188"
    log INFO "Starting ComfyUI server..."
    echo "" | tee -a "$LOG_FILE"

    cd /workspace/ComfyUI

    # Start ComfyUI and log output
    exec python3 main.py --listen 0.0.0.0 --port 8188 2>&1 | tee -a "$LOG_FILE"
}

# Cleanup function for graceful shutdown
cleanup() {
    log WARNING "Received shutdown signal"
    log INFO "Cleaning up..."

    # Kill ComfyUI if running
    pkill -f "python3 main.py" || true

    log INFO "Shutdown complete"
    exit 0
}

# Set up signal handlers
trap cleanup SIGTERM SIGINT

# Main execution
main() {
    # Initialize log file
    echo "=== ComfyUI RunPod Startup Log ===" > "$LOG_FILE"
    echo "Started at: $(date)" >> "$LOG_FILE"
    echo "" >> "$LOG_FILE"

    # Print startup banner
    print_banner

    # Show system information
    show_system_info

    # Check if essential models exist
    if ! check_essential_models; then
        log INFO "Essential models not found - initiating first-time setup"
        echo "" | tee -a "$LOG_FILE"

        # Download essential models
        if ! download_essential_models; then
            log ERROR "Failed to download essential models"
            log ERROR "Pod startup failed - please check logs at: $LOG_FILE"
            exit 1
        fi

        echo "" | tee -a "$LOG_FILE"
        log SUCCESS "First-time setup completed successfully!"
    else
        log INFO "Skipping model download - all essential models present"
    fi

    echo "" | tee -a "$LOG_FILE"

    # Start ComfyUI
    start_comfyui
}

# Run main function
main
