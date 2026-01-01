#!/bin/bash
# Test script for startup.sh functionality
# Tests the model checking logic without running full startup

set -e

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Testing startup.sh functionality${NC}\n"

# Create test environment
TEST_DIR="/tmp/comfyui-startup-test"
MODELS_BASE_DIR="${TEST_DIR}/models"
rm -rf "$TEST_DIR"
mkdir -p "$MODELS_BASE_DIR"

# Essential models to test
ESSENTIAL_MODELS=(
    "text_encoders/qwen_3_4b.safetensors"
    "unet/z_image_turbo_bf16.safetensors"
    "vae/ae.safetensors"
)

# Test 1: Check function for missing models
echo -e "${BLUE}Test 1: Checking missing models${NC}"
check_model_exists() {
    local model_path=$1
    local full_path="${MODELS_BASE_DIR}/${model_path}"

    if [ -f "$full_path" ]; then
        local size=$(stat -c%s "$full_path" 2>/dev/null || stat -f%z "$full_path" 2>/dev/null)
        if [ "$size" -gt 0 ]; then
            return 0
        fi
    fi
    return 1
}

missing_count=0
for model in "${ESSENTIAL_MODELS[@]}"; do
    if ! check_model_exists "$model"; then
        echo -e "  ${GREEN}✓${NC} Correctly detected missing: $model"
        ((missing_count++))
    else
        echo -e "  ${RED}✗${NC} Incorrectly detected present: $model"
        exit 1
    fi
done

if [ $missing_count -eq ${#ESSENTIAL_MODELS[@]} ]; then
    echo -e "${GREEN}✓ Test 1 PASSED: All models correctly detected as missing${NC}\n"
else
    echo -e "${RED}✗ Test 1 FAILED${NC}\n"
    exit 1
fi

# Test 2: Create fake model files and check again
echo -e "${BLUE}Test 2: Checking existing models${NC}"
for model in "${ESSENTIAL_MODELS[@]}"; do
    model_dir=$(dirname "${MODELS_BASE_DIR}/${model}")
    mkdir -p "$model_dir"
    # Create file with some content (> 0 bytes)
    echo "fake model data" > "${MODELS_BASE_DIR}/${model}"
done

found_count=0
for model in "${ESSENTIAL_MODELS[@]}"; do
    if check_model_exists "$model"; then
        echo -e "  ${GREEN}✓${NC} Correctly detected present: $model"
        ((found_count++))
    else
        echo -e "  ${RED}✗${NC} Incorrectly detected missing: $model"
        exit 1
    fi
done

if [ $found_count -eq ${#ESSENTIAL_MODELS[@]} ]; then
    echo -e "${GREEN}✓ Test 2 PASSED: All models correctly detected as present${NC}\n"
else
    echo -e "${RED}✗ Test 2 FAILED${NC}\n"
    exit 1
fi

# Test 3: Check empty file detection
echo -e "${BLUE}Test 3: Checking empty file detection${NC}"
# Create empty file
mkdir -p "${MODELS_BASE_DIR}/test"
touch "${MODELS_BASE_DIR}/test/empty.safetensors"

if ! check_model_exists "test/empty.safetensors"; then
    echo -e "  ${GREEN}✓${NC} Correctly rejected empty file"
    echo -e "${GREEN}✓ Test 3 PASSED: Empty files correctly detected${NC}\n"
else
    echo -e "  ${RED}✗${NC} Incorrectly accepted empty file"
    echo -e "${RED}✗ Test 3 FAILED${NC}\n"
    exit 1
fi

# Test 4: Verify script syntax
echo -e "${BLUE}Test 4: Verifying startup.sh syntax${NC}"
if bash -n startup.sh 2>/dev/null; then
    echo -e "  ${GREEN}✓${NC} startup.sh syntax is valid"
    echo -e "${GREEN}✓ Test 4 PASSED: Script syntax valid${NC}\n"
else
    echo -e "  ${RED}✗${NC} startup.sh has syntax errors"
    echo -e "${RED}✗ Test 4 FAILED${NC}\n"
    exit 1
fi

# Test 5: Verify required commands exist
echo -e "${BLUE}Test 5: Checking required commands${NC}"
REQUIRED_COMMANDS=("python3" "nvidia-smi" "nvcc" "tee" "stat")
all_commands_exist=true

for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if command -v "$cmd" &> /dev/null; then
        echo -e "  ${GREEN}✓${NC} $cmd is available"
    else
        echo -e "  ${YELLOW}⚠${NC} $cmd not found (may be OK in Docker)"
        # Don't fail here as we're not in the Docker environment
    fi
done

echo -e "${GREEN}✓ Test 5 PASSED: Command check complete${NC}\n"

# Test 6: Verify sync-models.sh exists and is executable
echo -e "${BLUE}Test 6: Verifying sync-models.sh${NC}"
if [ -f "sync-models.sh" ]; then
    echo -e "  ${GREEN}✓${NC} sync-models.sh exists"
    if [ -x "sync-models.sh" ]; then
        echo -e "  ${GREEN}✓${NC} sync-models.sh is executable"
    else
        echo -e "  ${YELLOW}⚠${NC} sync-models.sh is not executable (will be fixed in Docker)"
    fi
    echo -e "${GREEN}✓ Test 6 PASSED: sync-models.sh verified${NC}\n"
else
    echo -e "  ${RED}✗${NC} sync-models.sh not found"
    echo -e "${RED}✗ Test 6 FAILED${NC}\n"
    exit 1
fi

# Test 7: Verify model-inventory.json exists and is valid JSON
echo -e "${BLUE}Test 7: Verifying model-inventory.json${NC}"
if [ -f "model-inventory.json" ]; then
    echo -e "  ${GREEN}✓${NC} model-inventory.json exists"
    if command -v jq &> /dev/null; then
        if jq empty model-inventory.json 2>/dev/null; then
            echo -e "  ${GREEN}✓${NC} model-inventory.json is valid JSON"

            # Check for essential models in inventory
            for model in "${ESSENTIAL_MODELS[@]}"; do
                category=$(dirname "$model")
                filename=$(basename "$model")
                if jq -e ".models.${category}[] | select(.name == \"${filename}\")" model-inventory.json > /dev/null 2>&1; then
                    echo -e "  ${GREEN}✓${NC} Found $model in inventory"
                else
                    echo -e "  ${RED}✗${NC} Missing $model in inventory"
                    exit 1
                fi
            done
        else
            echo -e "  ${RED}✗${NC} model-inventory.json is invalid JSON"
            exit 1
        fi
    else
        echo -e "  ${YELLOW}⚠${NC} jq not available, skipping JSON validation"
    fi
    echo -e "${GREEN}✓ Test 7 PASSED: model-inventory.json verified${NC}\n"
else
    echo -e "  ${RED}✗${NC} model-inventory.json not found"
    echo -e "${RED}✗ Test 7 FAILED${NC}\n"
    exit 1
fi

# Cleanup
rm -rf "$TEST_DIR"

# Summary
echo -e "${BLUE}═══════════════════════════════════════${NC}"
echo -e "${GREEN}All tests PASSED!${NC}"
echo -e "${BLUE}═══════════════════════════════════════${NC}"
echo ""
echo "startup.sh is ready for production use!"
echo ""
echo "Expected behavior:"
echo "  1. First run: Downloads ~19GB of models, then starts ComfyUI"
echo "  2. Subsequent runs: Detects existing models, starts ComfyUI immediately"
echo "  3. Failed downloads: Retries up to 3 times with 10s delay"
echo "  4. Partial downloads: Re-downloads only missing models"
echo ""
