#!/bin/bash
set -e  # Exit on error

echo "================================================"
echo "Setting up ComfyUI Custom Nodes"
echo "================================================"

CUSTOM_NODES_DIR="/workspace/ComfyUI/custom_nodes"
cd "$CUSTOM_NODES_DIR"

# Function to clone and install a custom node
install_node() {
    local name=$1
    local repo=$2
    local commit=$3  # Optional commit hash

    echo ""
    echo "Installing: $name"
    echo "Repository: $repo"

    if [ -d "$name" ]; then
        echo "  -> Already exists, skipping..."
        return 0
    fi

    git clone "$repo" "$name"
    cd "$name"

    if [ -n "$commit" ]; then
        echo "  -> Checking out commit: $commit"
        git checkout "$commit"
    fi

    # Install requirements if present
    if [ -f "requirements.txt" ]; then
        echo "  -> Installing requirements.txt"
        pip install --no-cache-dir -r requirements.txt
    fi

    # Run install script if present
    if [ -f "install.py" ]; then
        echo "  -> Running install.py"
        python install.py
    fi

    cd "$CUSTOM_NODES_DIR"
    echo "  -> ✓ Installed successfully"
}

# ========================================
# Install Custom Nodes with Git Repos
# ========================================

# ComfyUI-Manager (Install first - it can manage other nodes)
install_node "ComfyUI-Manager" "https://github.com/ltdrdata/ComfyUI-Manager.git"

# ComfyUI-KJNodes (Video and image utilities)
install_node "ComfyUI-KJNodes" "https://github.com/kijai/ComfyUI-KJNodes.git"

# Civicomfy
install_node "Civicomfy" "https://github.com/MoonGoblinDev/Civicomfy"

# ComfyUI-RunpodDirect
install_node "ComfyUI-RunpodDirect" "https://github.com/MadiatorLabs/ComfyUI-RunpodDirect"

# ComfyUI-eesahesNodes (Diffusers integration)
install_node "ComfyUI-eesahesNodes" "https://github.com/EeroHeikkinen/ComfyUI-eesahesNodes"

# anynode (Multi-model support)
install_node "anynode" "https://github.com/lks-ai/anynode"

# ========================================
# Install Nodes via ComfyUI-Manager API
# ========================================
# These nodes don't have accessible git repos in analysis
# They should be installed via ComfyUI-Manager after first startup
# OR add their repos here if you can find them

echo ""
echo "================================================"
echo "Nodes to install via ComfyUI-Manager:"
echo "================================================"
echo "  - ComfyUI-Crystools"
echo "  - ComfyUI-JoyCaption"
echo "  - comfyui-hunyuanvideowrapper"
echo "  - comfyui-multigpu"
echo "  - comfyui-videohelpersuite"
echo "  - comfyui_controlnet_aux"
echo "  - comfyui_llm_party"
echo ""
echo "To install these:"
echo "1. Start ComfyUI"
echo "2. Open ComfyUI-Manager"
echo "3. Search and install each node"
echo "4. OR restore from snapshot (if you have one)"
echo ""

# ========================================
# Alternative: Install known repos
# ========================================
# If you find the actual repos, uncomment and update:

# ComfyUI-Crystools
# install_node "ComfyUI-Crystools" "https://github.com/crystian/ComfyUI-Crystools"

# ComfyUI-JoyCaption
# install_node "ComfyUI-JoyCaption" "https://github.com/YOUR_USERNAME/ComfyUI-JoyCaption"

# Video Helper Suite
install_node "comfyui-videohelpersuite" "https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git"

# ControlNet Auxiliary Preprocessors
install_node "comfyui_controlnet_aux" "https://github.com/Fannovel16/comfyui_controlnet_aux.git"

# Hunyuan Video Wrapper
install_node "comfyui-hunyuanvideowrapper" "https://github.com/kijai/ComfyUI-HunyuanVideoWrapper.git"

# LLM Party
install_node "comfyui_llm_party" "https://github.com/heshengtao/comfyui_LLM_party.git"

# Crystools
install_node "ComfyUI-Crystools" "https://github.com/crystian/ComfyUI-Crystools.git"

# JoyCaption
install_node "ComfyUI-JoyCaption" "https://github.com/MNeMoNiCuZ/ComfyUI-JoyCaption.git"

echo ""
echo "================================================"
echo "Custom Nodes Setup Complete!"
echo "================================================"
echo ""
echo "Installed nodes in: $CUSTOM_NODES_DIR"
ls -1 "$CUSTOM_NODES_DIR" | grep -v "^example" | grep -v "^websocket" | grep -v "^__pycache__"
echo ""
