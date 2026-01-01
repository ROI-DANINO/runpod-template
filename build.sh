#!/bin/bash
# Quick build and test script for ComfyUI RunPod Template

set -e

echo "================================================"
echo "ComfyUI RunPod Template - Build Script"
echo "================================================"
echo ""

# Configuration
IMAGE_NAME="comfyui-runpod"
IMAGE_TAG="latest"
FULL_IMAGE="${IMAGE_NAME}:${IMAGE_TAG}"

# Parse arguments
ACTION=${1:-build}

show_help() {
    echo "Usage: ./build.sh [ACTION]"
    echo ""
    echo "Actions:"
    echo "  build          - Build the Docker image (default)"
    echo "  test           - Build and run a test container"
    echo "  run            - Run the image with docker-compose"
    echo "  push           - Push to Docker Hub (requires login)"
    echo "  clean          - Remove built images and containers"
    echo "  help           - Show this help message"
    echo ""
    echo "Examples:"
    echo "  ./build.sh build"
    echo "  ./build.sh test"
    echo "  ./build.sh push"
}

build_image() {
    echo "Building Docker image: $FULL_IMAGE"
    echo ""

    # Create necessary directories
    mkdir -p models output input user

    # Build the image
    docker build -t "$FULL_IMAGE" .

    echo ""
    echo "✓ Build complete!"
    echo "Image: $FULL_IMAGE"
    docker images | grep "$IMAGE_NAME"
}

test_image() {
    echo "Testing Docker image: $FULL_IMAGE"
    echo ""

    # Check if image exists
    if ! docker images | grep -q "$IMAGE_NAME"; then
        echo "Image not found. Building first..."
        build_image
    fi

    # Create test directories
    mkdir -p models output input user

    echo "Starting test container..."
    echo "Access ComfyUI at: http://localhost:8188"
    echo "Press Ctrl+C to stop"
    echo ""

    # Run test container
    docker run --rm -it \
        --gpus all \
        -p 8188:8188 \
        -v "$(pwd)/models:/workspace/ComfyUI/models" \
        -v "$(pwd)/output:/workspace/ComfyUI/output" \
        -v "$(pwd)/input:/workspace/ComfyUI/input" \
        -v "$(pwd)/user:/workspace/ComfyUI/user" \
        "$FULL_IMAGE"
}

run_compose() {
    echo "Starting with docker-compose..."
    echo ""

    # Create directories
    mkdir -p models output input user

    echo "Access ComfyUI at: http://localhost:8188"
    echo "Press Ctrl+C to stop"
    echo ""

    docker-compose up
}

push_image() {
    echo "Pushing to Docker Hub"
    echo ""

    # Check if logged in
    if ! docker info | grep -q "Username"; then
        echo "⚠ Not logged in to Docker Hub"
        echo "Run: docker login"
        exit 1
    fi

    # Get username
    DOCKER_USER=$(docker info | grep "Username" | awk '{print $2}')

    if [ -z "$DOCKER_USER" ]; then
        echo "Enter your Docker Hub username:"
        read DOCKER_USER
    fi

    # Tag with username
    USER_IMAGE="${DOCKER_USER}/${IMAGE_NAME}:${IMAGE_TAG}"

    echo "Tagging: $FULL_IMAGE -> $USER_IMAGE"
    docker tag "$FULL_IMAGE" "$USER_IMAGE"

    echo "Pushing: $USER_IMAGE"
    docker push "$USER_IMAGE"

    echo ""
    echo "✓ Push complete!"
    echo "Image: $USER_IMAGE"
    echo ""
    echo "Use in RunPod template: $USER_IMAGE"
}

clean_all() {
    echo "Cleaning up..."
    echo ""

    # Stop and remove containers
    docker-compose down 2>/dev/null || true

    # Remove images
    docker rmi "$FULL_IMAGE" 2>/dev/null || echo "Image not found"

    # Remove dangling images
    docker image prune -f

    echo "✓ Cleanup complete!"
}

# Main
case "$ACTION" in
    build)
        build_image
        ;;
    test)
        test_image
        ;;
    run)
        run_compose
        ;;
    push)
        push_image
        ;;
    clean)
        clean_all
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo "Unknown action: $ACTION"
        echo ""
        show_help
        exit 1
        ;;
esac

echo ""
echo "Done!"
