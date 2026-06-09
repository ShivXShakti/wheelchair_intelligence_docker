#!/bin/bash
# Wrapper to run or attach to the interactive docker-compose session

# Get the absolute path to the directory containing this script
DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"

# Change to the docker directory (we are already in it)
cd "$DIR" || exit 1

CONTAINER_NAME="wheelchair_intelligence_v3.4_session"

# Check if the container exists
if docker ps -a --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}\$"; then
    # Check if the container is currently running
    if docker ps --format '{{.Names}}' | grep -Eq "^${CONTAINER_NAME}\$"; then
        echo "Container is already running. Attaching to it via exec..."
        docker exec -it "$CONTAINER_NAME" /bin/bash
    else
        echo "Container exists but is stopped. Starting and attaching..."
        docker start -ai "$CONTAINER_NAME"
    fi
else
    echo "Container does not exist. Creating a new persistent one..."
    
    echo ""
    read -p "Would you like to automatically build llama.cpp & whisper.cpp? (y/n) " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Building libraries inside the container before opening bash..."
        # We find the script dynamically in case your host folder structure is slightly different
        docker compose run --name "$CONTAINER_NAME" silica_node bash -c '
            echo "Searching for build_whisper_llama.sh..."
            SCRIPT_PATH=$(find /wheelchair_ws -name build_whisper_llama.sh 2>/dev/null | head -n 1)
            if [ -n "$SCRIPT_PATH" ]; then
                echo "Found script at $SCRIPT_PATH. Executing..."
                cd "$(dirname "$SCRIPT_PATH")" || exit
                bash "$(basename "$SCRIPT_PATH")"
            else
                echo "Could not find build_whisper_llama.sh inside /wheelchair_ws!"
            fi
            echo "Build process finished. Dropping into bash..."
            exec /bin/bash
        '
    else
        docker compose run --name "$CONTAINER_NAME" silica_node
    fi
fi
