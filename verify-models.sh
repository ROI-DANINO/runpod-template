#!/bin/bash
# ComfyUI Model Verification Script
# Checks which models are present and verifies their integrity

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Symbols
CHECK="${GREEN}✓${NC}"
CROSS="${RED}✗${NC}"
WARN="${YELLOW}⚠${NC}"
INFO="${BLUE}ℹ${NC}"

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INVENTORY_FILE="${SCRIPT_DIR}/model-inventory.json"
MODELS_BASE_DIR="${MODELS_BASE_DIR:-/workspace/ComfyUI/models}"

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo -e "${YELLOW}Installing jq for JSON parsing...${NC}"
    apt-get update && apt-get install -y jq > /dev/null 2>&1 || {
        echo -e "${RED}Error: jq is required but could not be installed${NC}"
        exit 1
    }
fi

# Help message
show_help() {
    cat << EOF
${BOLD}ComfyUI Model Verification Script${NC}

Usage: $0 [OPTIONS] [GROUP]

${BOLD}GROUPS:${NC}
  essential      Verify essential models
  recommended    Verify essential + recommended models
  all            Verify all models in inventory
  [category]     Verify specific category (e.g., vae, loras, controlnet)

${BOLD}OPTIONS:${NC}
  -h, --help          Show this help message
  -d, --dir DIR       Set models base directory (default: $MODELS_BASE_DIR)
  -q, --quiet         Quiet mode (only show errors)
  -s, --summary       Show only summary
  -j, --json          Output results as JSON
  --check-sha256      Verify SHA256 checksums (slower)
  --list-missing      List only missing models
  --list-mismatched   List only size-mismatched models

${BOLD}EXAMPLES:${NC}
  $0 essential                    # Verify essential models
  $0 all                          # Verify all models
  $0 --list-missing all           # Show only missing models
  $0 --summary recommended        # Show summary only
  $0 --json all > report.json     # Save report as JSON

${BOLD}EXIT CODES:${NC}
  0    All models verified successfully
  1    Some models are missing or mismatched
  2    Script error

EOF
}

# Get models list for a group
get_models_list() {
    local group=$1
    local models=()

    case "$group" in
        essential|recommended|complete)
            if [ "$group" = "complete" ]; then
                local categories=$(jq -r '.models | keys[]' "$INVENTORY_FILE")
                for category in $categories; do
                    local model_names=$(jq -r ".models.${category}[].name" "$INVENTORY_FILE" 2>/dev/null || echo "")
                    for name in $model_names; do
                        models+=("${category}/${name}")
                    done
                done
            else
                local group_models=$(jq -r ".download_groups.${group}.models[]" "$INVENTORY_FILE" 2>/dev/null || echo "")
                for model in $group_models; do
                    models+=("$model")
                done
            fi
            ;;
        all)
            local categories=$(jq -r '.models | keys[]' "$INVENTORY_FILE")
            for category in $categories; do
                local model_names=$(jq -r ".models.${category}[].name" "$INVENTORY_FILE" 2>/dev/null || echo "")
                for name in $model_names; do
                    models+=("${category}/${name}")
                done
            done
            ;;
        *)
            # Treat as category
            local model_names=$(jq -r ".models.${group}[].name" "$INVENTORY_FILE" 2>/dev/null || echo "")
            if [ -z "$model_names" ]; then
                echo -e "${RED}Error: Unknown group or category: $group${NC}"
                exit 2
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

# Verify a single model
verify_model() {
    local model_path=$1
    local check_sha256=$2

    local category=$(dirname "$model_path")
    local filename=$(basename "$model_path")
    local model_info=$(get_model_info "$model_path")

    if [ -z "$model_info" ]; then
        echo "ERROR|Model not found in inventory|$model_path"
        return 2
    fi

    local size_bytes=$(echo "$model_info" | jq -r '.size_bytes')
    local size_human=$(echo "$model_info" | jq -r '.size_human')
    local sha256_expected=$(echo "$model_info" | jq -r '.sha256 // ""')
    local optional=$(echo "$model_info" | jq -r '.optional')

    local dest_file="${MODELS_BASE_DIR}/${model_path}"

    # Check if file exists
    if [ ! -f "$dest_file" ]; then
        echo "MISSING|$size_human|$optional|$model_path"
        return 1
    fi

    # Check file size
    local actual_size=$(stat -f%z "$dest_file" 2>/dev/null || stat -c%s "$dest_file" 2>/dev/null)
    local actual_size_human=$(numfmt --to=iec-i --suffix=B $actual_size 2>/dev/null || echo "${actual_size}B")

    if [ "$actual_size" != "$size_bytes" ]; then
        echo "MISMATCH|Expected: $size_human, Got: $actual_size_human|$optional|$model_path"
        return 1
    fi

    # Check SHA256 if requested and available
    if [ "$check_sha256" = "true" ] && [ -n "$sha256_expected" ] && [ "$sha256_expected" != "null" ]; then
        local sha256_actual=$(sha256sum "$dest_file" | awk '{print $1}')
        if [ "$sha256_actual" != "$sha256_expected" ]; then
            echo "SHA256|Checksum mismatch|$optional|$model_path"
            return 1
        fi
    fi

    echo "OK|$size_human|$optional|$model_path"
    return 0
}

# Format and display results
display_results() {
    local quiet=$1
    local summary_only=$2
    local list_missing=$3
    local list_mismatched=$4

    local total=0
    local ok=0
    local missing=0
    local mismatch=0
    local error=0
    local missing_required=0
    local missing_optional=0

    local missing_models=()
    local mismatched_models=()
    local ok_models=()

    while IFS='|' read -r status info optional path; do
        total=$((total + 1))

        case "$status" in
            OK)
                ok=$((ok + 1))
                ok_models+=("$path")
                if [ "$quiet" != "true" ] && [ "$summary_only" != "true" ] && [ "$list_missing" != "true" ] && [ "$list_mismatched" != "true" ]; then
                    echo -e "  $CHECK ${GREEN}$path${NC} ($info)"
                fi
                ;;
            MISSING)
                missing=$((missing + 1))
                missing_models+=("$path|$info|$optional")
                if [ "$optional" = "false" ]; then
                    missing_required=$((missing_required + 1))
                else
                    missing_optional=$((missing_optional + 1))
                fi
                if [ "$summary_only" != "true" ] && [ "$list_mismatched" != "true" ]; then
                    local opt_text=""
                    [ "$optional" = "true" ] && opt_text=" ${YELLOW}(optional)${NC}" || opt_text=" ${RED}(required)${NC}"
                    echo -e "  $CROSS ${RED}$path${NC} - Missing ($info)$opt_text"
                fi
                ;;
            MISMATCH|SHA256)
                mismatch=$((mismatch + 1))
                mismatched_models+=("$path|$info")
                if [ "$summary_only" != "true" ] && [ "$list_missing" != "true" ]; then
                    echo -e "  $WARN ${YELLOW}$path${NC} - $info"
                fi
                ;;
            ERROR)
                error=$((error + 1))
                if [ "$quiet" != "true" ] && [ "$summary_only" != "true" ]; then
                    echo -e "  $CROSS ${RED}$path${NC} - $info"
                fi
                ;;
        esac
    done

    # Show summary
    if [ "$list_missing" != "true" ] && [ "$list_mismatched" != "true" ]; then
        echo ""
        echo -e "${BOLD}${CYAN}═══════════════════════════════════${NC}"
        echo -e "${BOLD}${CYAN}Verification Summary${NC}"
        echo -e "${BOLD}${CYAN}═══════════════════════════════════${NC}"
        echo -e "${BOLD}Total models checked:${NC} $total"
        echo -e "${GREEN}$CHECK OK:${NC} $ok"

        if [ $missing -gt 0 ]; then
            echo -e "${RED}$CROSS Missing:${NC} $missing"
            if [ $missing_required -gt 0 ]; then
                echo -e "  ${RED}Required:${NC} $missing_required"
            fi
            if [ $missing_optional -gt 0 ]; then
                echo -e "  ${YELLOW}Optional:${NC} $missing_optional"
            fi
        fi

        if [ $mismatch -gt 0 ]; then
            echo -e "${YELLOW}$WARN Size/checksum mismatch:${NC} $mismatch"
        fi

        if [ $error -gt 0 ]; then
            echo -e "${RED}$CROSS Errors:${NC} $error"
        fi

        # Storage info
        echo ""
        echo -e "${BOLD}Storage Information:${NC}"
        echo -e "Models directory: ${CYAN}$MODELS_BASE_DIR${NC}"
        if [ -d "$MODELS_BASE_DIR" ]; then
            local total_size=$(du -sh "$MODELS_BASE_DIR" 2>/dev/null | cut -f1 || echo "N/A")
            echo -e "Current size: ${CYAN}$total_size${NC}"
        fi

        # Recommendations
        if [ $missing_required -gt 0 ]; then
            echo ""
            echo -e "${RED}${BOLD}⚠ WARNING: Required models are missing!${NC}"
            echo -e "Run: ${CYAN}./sync-models.sh essential${NC} to download required models"
        elif [ $missing_optional -gt 0 ]; then
            echo ""
            echo -e "${YELLOW}${BOLD}ℹ INFO: Some optional models are missing${NC}"
            echo -e "Run: ${CYAN}./sync-models.sh recommended${NC} to download recommended models"
        fi

        if [ $mismatch -gt 0 ]; then
            echo ""
            echo -e "${YELLOW}${BOLD}ℹ INFO: Some models have size/checksum mismatches${NC}"
            echo -e "Run: ${CYAN}./sync-models.sh --force [group]${NC} to redownload"
        fi
    fi

    # Return exit code
    if [ $missing_required -gt 0 ] || [ $mismatch -gt 0 ]; then
        return 1
    elif [ $missing_optional -gt 0 ]; then
        return 0
    else
        return 0
    fi
}

# Output as JSON
output_json() {
    local results=()

    while IFS='|' read -r status info optional path; do
        local json_obj=$(jq -n \
            --arg status "$status" \
            --arg info "$info" \
            --arg optional "$optional" \
            --arg path "$path" \
            '{status: $status, info: $info, optional: $optional, path: $path}')
        results+=("$json_obj")
    done

    # Combine into JSON array
    local json_array="["
    local first=true
    for result in "${results[@]}"; do
        if [ "$first" = true ]; then
            json_array+="$result"
            first=false
        else
            json_array+=", $result"
        fi
    done
    json_array+="]"

    echo "$json_array" | jq '.'
}

# Main verification function
verify_models() {
    local group=$1
    local check_sha256=$2
    local quiet=$3
    local summary_only=$4
    local json_output=$5
    local list_missing=$6
    local list_mismatched=$7

    if [ "$quiet" != "true" ] && [ "$json_output" != "true" ]; then
        echo -e "${BOLD}${CYAN}ComfyUI Model Verification${NC}"
        echo -e "${BOLD}============================${NC}\n"
        echo -e "${BOLD}Group:${NC} $group"
        echo -e "${BOLD}Directory:${NC} $MODELS_BASE_DIR"
        if [ "$check_sha256" = "true" ]; then
            echo -e "${BOLD}SHA256 Check:${NC} Enabled"
        fi
        echo ""
    fi

    # Get models list
    local models=($(get_models_list "$group"))

    if [ ${#models[@]} -eq 0 ]; then
        echo -e "${RED}No models found for group: $group${NC}"
        exit 2
    fi

    # Verify each model
    local results=""
    for model_path in "${models[@]}"; do
        local result=$(verify_model "$model_path" "$check_sha256")
        results+="$result"$'\n'
    done

    # Display or output results
    if [ "$json_output" = "true" ]; then
        echo "$results" | output_json
    else
        echo "$results" | display_results "$quiet" "$summary_only" "$list_missing" "$list_mismatched"
    fi
}

# Parse arguments
CHECK_SHA256=false
QUIET=false
SUMMARY_ONLY=false
JSON_OUTPUT=false
LIST_MISSING=false
LIST_MISMATCHED=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -d|--dir)
            MODELS_BASE_DIR="$2"
            shift 2
            ;;
        --check-sha256)
            CHECK_SHA256=true
            shift
            ;;
        -q|--quiet)
            QUIET=true
            shift
            ;;
        -s|--summary)
            SUMMARY_ONLY=true
            shift
            ;;
        -j|--json)
            JSON_OUTPUT=true
            shift
            ;;
        --list-missing)
            LIST_MISSING=true
            shift
            ;;
        --list-mismatched)
            LIST_MISMATCHED=true
            shift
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
    exit 2
fi

# If no group specified, default to 'all'
if [ -z "$GROUP" ]; then
    GROUP="all"
fi

# Run verification
verify_models "$GROUP" "$CHECK_SHA256" "$QUIET" "$SUMMARY_ONLY" "$JSON_OUTPUT" "$LIST_MISSING" "$LIST_MISMATCHED"
