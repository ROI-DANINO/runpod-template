#!/bin/bash
# ComfyUI Model Sync Script
# Downloads models from model-inventory.json to ComfyUI models directory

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
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INVENTORY_FILE="${SCRIPT_DIR}/model-inventory.json"
MODELS_BASE_DIR="${MODELS_BASE_DIR:-/workspace/ComfyUI/models}"
TEMP_DIR="${TEMP_DIR:-/tmp/comfyui-downloads}"
PARALLEL_DOWNLOADS=3

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo -e "${YELLOW}Installing jq for JSON parsing...${NC}"
    apt-get update && apt-get install -y jq > /dev/null 2>&1 || {
        echo -e "${RED}Error: jq is required but could not be installed${NC}"
        echo "Please install jq: apt-get install jq"
        exit 1
    }
fi

# Create temp directory
mkdir -p "$TEMP_DIR"

# Help message
show_help() {
    cat << EOF
${BOLD}ComfyUI Model Sync Script${NC}

Usage: $0 [OPTIONS] [GROUP]

${BOLD}GROUPS:${NC}
  essential      Download only essential models (19.3GB)
  recommended    Download essential + recommended models (22.3GB)
  all            Download all models (51.8GB)
  [category]     Download specific category (e.g., vae, loras, controlnet)

${BOLD}OPTIONS:${NC}
  -h, --help          Show this help message
  -l, --list          List all available models
  -c, --categories    List all categories
  -w, --workflows     List workflows and their models
  -d, --dir DIR       Set models base directory (default: $MODELS_BASE_DIR)
  -v, --verify        Verify existing models before downloading
  -f, --force         Force redownload even if file exists
  -n, --dry-run       Show what would be downloaded without downloading
  --skip-custom       Skip models without URLs (custom models)
  --parallel N        Number of parallel downloads (default: $PARALLEL_DOWNLOADS)

${BOLD}EXAMPLES:${NC}
  $0 essential                    # Download essential models
  $0 recommended                  # Download recommended models
  $0 vae                          # Download all VAE models
  $0 --list                       # List all models in inventory
  $0 --verify recommended         # Verify then download recommended
  $0 --dry-run all                # Show what would be downloaded

${BOLD}ENVIRONMENT VARIABLES:${NC}
  MODELS_BASE_DIR    Base directory for models (default: /workspace/ComfyUI/models)
  TEMP_DIR           Temporary download directory (default: /tmp/comfyui-downloads)

EOF
}

# List all models
list_models() {
    echo -e "${BOLD}${CYAN}Model Inventory${NC}"
    echo -e "${BOLD}===============${NC}\n"

    local categories=$(jq -r '.models | keys[]' "$INVENTORY_FILE")
    local total_models=0
    local total_size=0

    for category in $categories; do
        local count=$(jq -r ".models.${category} | length" "$INVENTORY_FILE")
        if [ "$count" -gt 0 ]; then
            total_models=$((total_models + count))
            echo -e "${BOLD}${BLUE}$category:${NC}"

            jq -r ".models.${category}[] | \"  ${GREEN}✓${NC} \(.name) - \(.size_human) - Required: \(if .optional then \"No\" else \"Yes\" end)\"" "$INVENTORY_FILE" | while read line; do
                echo -e "$line"
            done
            echo ""
        fi
    done

    echo -e "${BOLD}Total Models: ${total_models}${NC}"
    echo -e "${BOLD}Total Size: $(jq -r '.metadata.total_size_gb' "$INVENTORY_FILE")GB${NC}"
}

# List categories
list_categories() {
    echo -e "${BOLD}${CYAN}Model Categories${NC}"
    echo -e "${BOLD}=================${NC}\n"

    jq -r '.categories | to_entries[] | "\(.key): \(.value.total_count) models, \(.value.total_size_gb)GB (\(.value.required) required, \(.value.optional) optional)"' "$INVENTORY_FILE" | while read line; do
        echo -e "  ${GREEN}•${NC} $line"
    done
}

# List workflows
list_workflows() {
    echo -e "${BOLD}${CYAN}Available Workflows${NC}"
    echo -e "${BOLD}===================${NC}\n"

    jq -r '.workflows | to_entries[] | "\(.key):\n  Name: \(.value.name)\n  Description: \(.value.description)\n  Required Models: \(.value.required_models | length)\n  Optional Models: \(.value.optional_models | length)\n"' "$INVENTORY_FILE"
}

# Get models for a group or category
get_models_list() {
    local group=$1
    local models=()

    case "$group" in
        essential|recommended|complete)
            if [ "$group" = "complete" ]; then
                # Get all models
                local categories=$(jq -r '.models | keys[]' "$INVENTORY_FILE")
                for category in $categories; do
                    local model_names=$(jq -r ".models.${category}[].name" "$INVENTORY_FILE" 2>/dev/null || echo "")
                    for name in $model_names; do
                        models+=("${category}/${name}")
                    done
                done
            else
                # Get models from download group
                local group_models=$(jq -r ".download_groups.${group}.models[]" "$INVENTORY_FILE" 2>/dev/null || echo "")
                for model in $group_models; do
                    models+=("$model")
                done
            fi
            ;;
        *)
            # Treat as category
            local model_names=$(jq -r ".models.${group}[].name" "$INVENTORY_FILE" 2>/dev/null || echo "")
            if [ -z "$model_names" ]; then
                echo -e "${RED}Error: Unknown group or category: $group${NC}"
                echo "Use --list or --categories to see available options"
                exit 1
            fi
            for name in $model_names; do
                models+=("${group}/${name}")
            done
            ;;
    esac

    printf '%s\n' "${models[@]}"
}

# Get model info from inventory
get_model_info() {
    local model_path=$1
    local category=$(dirname "$model_path")
    local filename=$(basename "$model_path")

    jq -r ".models.${category}[] | select(.name == \"${filename}\")" "$INVENTORY_FILE"
}

# Download a single model
download_model() {
    local model_path=$1
    local force=$2
    local dry_run=$3
    local skip_custom=$4

    local category=$(dirname "$model_path")
    local filename=$(basename "$model_path")
    local model_info=$(get_model_info "$model_path")

    if [ -z "$model_info" ]; then
        echo -e "${RED}Error: Model not found in inventory: $model_path${NC}"
        return 1
    fi

    local url=$(echo "$model_info" | jq -r '.url')
    local alt_url=$(echo "$model_info" | jq -r '.alternate_url')
    local size_bytes=$(echo "$model_info" | jq -r '.size_bytes')
    local size_human=$(echo "$model_info" | jq -r '.size_human')
    local sha256=$(echo "$model_info" | jq -r '.sha256 // ""')

    # Check if URL is available
    if [ -z "$url" ] || [ "$url" = "null" ] || [ "$url" = "" ]; then
        if [ "$skip_custom" = "true" ]; then
            echo -e "${YELLOW}⊘ Skipping (no URL): $filename${NC}"
            return 0
        else
            echo -e "${YELLOW}⚠ No URL available for: $filename${NC}"
            echo -e "  ${CYAN}Size: $size_human${NC}"
            echo -e "  ${YELLOW}This is a custom model - please download manually${NC}"
            return 2
        fi
    fi

    local dest_dir="${MODELS_BASE_DIR}/${category}"
    local dest_file="${dest_dir}/${filename}"
    local temp_file="${TEMP_DIR}/${filename}"

    # Create destination directory
    mkdir -p "$dest_dir"

    # Check if file exists
    if [ -f "$dest_file" ] && [ "$force" != "true" ]; then
        local existing_size=$(stat -f%z "$dest_file" 2>/dev/null || stat -c%s "$dest_file" 2>/dev/null)
        if [ "$existing_size" = "$size_bytes" ]; then
            echo -e "${GREEN}✓ Already downloaded: $filename ($size_human)${NC}"
            return 0
        else
            echo -e "${YELLOW}⚠ Size mismatch: $filename (expected: $size_human, got: $(numfmt --to=iec-i --suffix=B $existing_size))${NC}"
            if [ "$dry_run" != "true" ]; then
                echo -e "  ${CYAN}Will redownload...${NC}"
            fi
        fi
    fi

    if [ "$dry_run" = "true" ]; then
        echo -e "${BLUE}➜ Would download: $filename ($size_human)${NC}"
        echo -e "  ${CYAN}From: $url${NC}"
        return 0
    fi

    echo -e "${BOLD}${CYAN}Downloading: $filename ($size_human)${NC}"
    echo -e "  ${CYAN}From: $url${NC}"

    # Download with wget (supports resume)
    if command -v wget &> /dev/null; then
        wget -c -O "$temp_file" --progress=bar:force "$url" 2>&1 | \
            grep --line-buffered "%" | \
            sed -u -e "s,.*\([0-9]\+\)%.*,  Progress: \1%," || {
            echo -e "${RED}✗ Download failed: $filename${NC}"
            # Try alternate URL if available
            if [ -n "$alt_url" ] && [ "$alt_url" != "null" ]; then
                echo -e "${YELLOW}Trying alternate URL...${NC}"
                wget -c -O "$temp_file" --progress=bar:force "$alt_url" || return 1
            else
                return 1
            fi
        }
    else
        # Fallback to curl
        curl -L -C - -o "$temp_file" --progress-bar "$url" || {
            echo -e "${RED}✗ Download failed: $filename${NC}"
            return 1
        }
    fi

    # Verify size
    local downloaded_size=$(stat -f%z "$temp_file" 2>/dev/null || stat -c%s "$temp_file" 2>/dev/null)
    if [ "$downloaded_size" != "$size_bytes" ]; then
        echo -e "${YELLOW}⚠ Warning: Size mismatch after download${NC}"
        echo -e "  Expected: $size_human ($size_bytes bytes)"
        echo -e "  Got: $(numfmt --to=iec-i --suffix=B $downloaded_size) ($downloaded_size bytes)"
    fi

    # Verify SHA256 if available
    if [ -n "$sha256" ] && [ "$sha256" != "null" ] && [ "$sha256" != "" ]; then
        echo -e "  ${CYAN}Verifying checksum...${NC}"
        local file_sha256=$(sha256sum "$temp_file" | awk '{print $1}')
        if [ "$file_sha256" != "$sha256" ]; then
            echo -e "${RED}✗ Checksum mismatch!${NC}"
            echo -e "  Expected: $sha256"
            echo -e "  Got: $file_sha256"
            rm -f "$temp_file"
            return 1
        fi
        echo -e "  ${GREEN}✓ Checksum verified${NC}"
    fi

    # Move to destination
    mv "$temp_file" "$dest_file"
    echo -e "${GREEN}✓ Downloaded: $filename${NC}\n"

    return 0
}

# Main sync function
sync_models() {
    local group=$1
    local force=$2
    local dry_run=$3
    local verify=$4
    local skip_custom=$5

    echo -e "${BOLD}${CYAN}ComfyUI Model Sync${NC}"
    echo -e "${BOLD}==================${NC}\n"

    # Get list of models
    local models=($(get_models_list "$group"))

    if [ ${#models[@]} -eq 0 ]; then
        echo -e "${RED}No models found for group: $group${NC}"
        exit 1
    fi

    # Calculate total size
    local total_size=0
    local download_count=0

    for model_path in "${models[@]}"; do
        local model_info=$(get_model_info "$model_path")
        local size_bytes=$(echo "$model_info" | jq -r '.size_bytes')
        local url=$(echo "$model_info" | jq -r '.url // ""')

        if [ -n "$url" ] && [ "$url" != "null" ]; then
            total_size=$((total_size + size_bytes))
            download_count=$((download_count + 1))
        fi
    done

    echo -e "${BOLD}Group: ${CYAN}$group${NC}"
    echo -e "${BOLD}Models to process: ${#models[@]}${NC}"
    echo -e "${BOLD}Models with URLs: $download_count${NC}"
    echo -e "${BOLD}Total size: $(numfmt --to=iec-i --suffix=B $total_size)${NC}"
    echo -e "${BOLD}Destination: $MODELS_BASE_DIR${NC}\n"

    if [ "$dry_run" = "true" ]; then
        echo -e "${YELLOW}DRY RUN MODE - No files will be downloaded${NC}\n"
    fi

    # Verify existing models if requested
    if [ "$verify" = "true" ]; then
        echo -e "${CYAN}Verifying existing models...${NC}\n"
        bash "${SCRIPT_DIR}/verify-models.sh" --quiet "$group" || true
        echo ""
    fi

    # Download models
    local success=0
    local failed=0
    local skipped=0

    for model_path in "${models[@]}"; do
        download_model "$model_path" "$force" "$dry_run" "$skip_custom"
        local status=$?

        if [ $status -eq 0 ]; then
            success=$((success + 1))
        elif [ $status -eq 2 ]; then
            skipped=$((skipped + 1))
        else
            failed=$((failed + 1))
        fi
    done

    # Summary
    echo -e "\n${BOLD}${CYAN}═══════════════════════════════════${NC}"
    echo -e "${BOLD}${CYAN}Sync Complete${NC}"
    echo -e "${BOLD}${CYAN}═══════════════════════════════════${NC}"
    echo -e "${GREEN}✓ Success: $success${NC}"
    if [ $skipped -gt 0 ]; then
        echo -e "${YELLOW}⊘ Skipped: $skipped (no URL)${NC}"
    fi
    if [ $failed -gt 0 ]; then
        echo -e "${RED}✗ Failed: $failed${NC}"
    fi
    echo ""

    if [ $failed -gt 0 ]; then
        exit 1
    fi
}

# Parse arguments
FORCE=false
DRY_RUN=false
VERIFY=false
SKIP_CUSTOM=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -l|--list)
            list_models
            exit 0
            ;;
        -c|--categories)
            list_categories
            exit 0
            ;;
        -w|--workflows)
            list_workflows
            exit 0
            ;;
        -d|--dir)
            MODELS_BASE_DIR="$2"
            shift 2
            ;;
        -f|--force)
            FORCE=true
            shift
            ;;
        -n|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verify)
            VERIFY=true
            shift
            ;;
        --skip-custom)
            SKIP_CUSTOM=true
            shift
            ;;
        --parallel)
            PARALLEL_DOWNLOADS="$2"
            shift 2
            ;;
        *)
            GROUP="$1"
            shift
            ;;
    esac
done

# Check if inventory file exists
if [ ! -f "$INVENTORY_FILE" ]; then
    echo -e "${RED}Error: Model inventory file not found: $INVENTORY_FILE${NC}"
    exit 1
fi

# If no group specified, show help
if [ -z "$GROUP" ]; then
    echo -e "${YELLOW}No group specified${NC}\n"
    show_help
    exit 1
fi

# Run sync
sync_models "$GROUP" "$FORCE" "$DRY_RUN" "$VERIFY" "$SKIP_CUSTOM"
