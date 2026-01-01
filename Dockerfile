# ComfyUI RunPod Template for AI Video Generation
# Optimized for RTX 5090 (Compute Capability 8.9+)
# CUDA 12.8, PyTorch 2.9.1

FROM nvidia/cuda:12.8.0-devel-ubuntu22.04

# Prevent interactive prompts during build
ENV DEBIAN_FRONTEND=noninteractive

# Set environment variables
ENV CUDA_HOME=/usr/local/cuda-12.8
ENV PATH="${CUDA_HOME}/bin:${PATH}"
ENV LD_LIBRARY_PATH="${CUDA_HOME}/lib64:${LD_LIBRARY_PATH}"
ENV PYTHONUNBUFFERED=1
ENV TORCH_CUDA_ARCH_LIST="8.9"

# Install system dependencies
RUN apt-get update && apt-get install -y \
    # Python 3.12
    software-properties-common \
    && add-apt-repository ppa:deadsnakes/ppa \
    && apt-get update \
    && apt-get install -y \
    python3.12 \
    python3.12-venv \
    python3.12-dev \
    python3-pip \
    # Build tools
    build-essential \
    cmake \
    pkg-config \
    # Version control
    git \
    git-lfs \
    # Media libraries
    ffmpeg \
    libsm6 \
    libxext6 \
    libxrender-dev \
    libgomp1 \
    libglib2.0-0 \
    # Audio libraries (for comfyui_llm_party)
    libportaudio2 \
    libportaudiocpp0 \
    portaudio19-dev \
    libasound-dev \
    libsndfile1 \
    libsndfile1-dev \
    # Image libraries
    libjpeg-dev \
    libpng-dev \
    libtiff-dev \
    libwebp-dev \
    # Video codecs
    libx264-dev \
    libx265-dev \
    libvpx-dev \
    # OpenCV dependencies
    libopencv-dev \
    python3-opencv \
    # Network tools
    wget \
    curl \
    net-tools \
    # Other utilities
    vim \
    nano \
    htop \
    rsync \
    unzip \
    && rm -rf /var/lib/apt/lists/*

# Set Python 3.12 as default python3
RUN update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.12 1 \
    && update-alternatives --install /usr/bin/python python /usr/bin/python3.12 1

# Upgrade pip
RUN python3.12 -m pip install --no-cache-dir --upgrade pip setuptools wheel

# Create workspace directory
WORKDIR /workspace

# Copy requirements file
COPY requirements.txt /tmp/requirements.txt

# Install PyTorch with CUDA 12.8 support (must be before other packages)
RUN pip install --no-cache-dir \
    torch==2.9.1 \
    torchvision==0.24.1 \
    torchaudio==2.9.1 \
    --index-url https://download.pytorch.org/whl/cu128

# Install Python dependencies
RUN pip install --no-cache-dir -r /tmp/requirements.txt

# Clone ComfyUI at specific version
RUN git clone https://github.com/comfyanonymous/ComfyUI.git /workspace/ComfyUI \
    && cd /workspace/ComfyUI \
    && git checkout f59f71cf34067d46713f6243312f7f0b360d061f

# Install ComfyUI requirements
RUN pip install --no-cache-dir -r /workspace/ComfyUI/requirements.txt

# Copy custom node setup script
COPY setup-custom-nodes.sh /tmp/setup-custom-nodes.sh
RUN chmod +x /tmp/setup-custom-nodes.sh \
    && /tmp/setup-custom-nodes.sh

# Create model directories
RUN mkdir -p /workspace/ComfyUI/models/{checkpoints,clip,clip_vision,configs,controlnet,diffusers,diffusion_models,embeddings,gligen,hypernetworks,loras,upscale_models,vae,unet,text_encoders,style_models,photomaker,vae_approx,latent_upscale_models,model_patches,motion_models,audio_encoders,other,poses,wildcards}

# Create input/output directories
RUN mkdir -p /workspace/ComfyUI/{input,output,temp}

# Copy model sync script and inventory
COPY sync-models.sh /workspace/sync-models.sh
COPY model-inventory.json /workspace/model-inventory.json
RUN chmod +x /workspace/sync-models.sh

# Copy model download template (for documentation)
COPY model-download-template.sh /workspace/model-download-template.sh
RUN chmod +x /workspace/model-download-template.sh

# Copy automated startup script
COPY startup.sh /workspace/startup.sh
RUN chmod +x /workspace/startup.sh

# Set permissions
RUN chmod -R 777 /workspace/ComfyUI

# Health check (extended start-period for model downloads on first run)
HEALTHCHECK --interval=30s --timeout=10s --start-period=1800s --retries=3 \
    CMD curl -f http://localhost:8188/ || exit 1

# Expose ComfyUI port
EXPOSE 8188

# Set working directory
WORKDIR /workspace/ComfyUI

# Default command - runs startup script that auto-downloads models on first run
CMD ["/workspace/startup.sh"]
