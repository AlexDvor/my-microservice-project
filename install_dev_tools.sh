#!/bin/bash

# Stop if a command fails.
set -e
export LC_ALL=C

# Check the operating system.
if [ ! -f /etc/os-release ]; then
    echo "This script supports Ubuntu and Debian only."
    exit 1
fi

source /etc/os-release
if [ "$ID" != "ubuntu" ] && [ "$ID" != "debian" ]; then
    echo "This script supports Ubuntu and Debian only."
    exit 1
fi

# Use sudo when the script is not running as root.
SUDO=""
if [ "$EUID" -ne 0 ]; then
    if ! command -v sudo > /dev/null 2>&1; then
        echo "Please install sudo or run this script as root."
        exit 1
    fi
    SUDO="sudo"
fi

$SUDO apt-get update

# Install Docker if it is missing.
if docker --version > /dev/null 2>&1; then
    echo "Docker is already installed."
else
    $SUDO apt-get install -y docker.io
fi

# Compose can be a Docker plugin or a separate command.
if docker compose version > /dev/null 2>&1; then
    echo "Docker Compose is already installed."
elif docker-compose --version > /dev/null 2>&1; then
    echo "Docker Compose is already installed."
elif apt-cache policy docker-compose-v2 | grep -q 'Candidate: [0-9]'; then
    $SUDO apt-get install -y docker-compose-v2
else
    $SUDO apt-get install -y docker-compose
fi

# Install Python if it is missing or older than 3.9.
if python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' > /dev/null 2>&1; then
    echo "Python 3.9 or newer is already installed."
else
    $SUDO apt-get install -y python3
fi

if ! python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))'; then
    echo "Python 3.9 or newer is required. Please use a newer Ubuntu / Debian release."
    exit 1
fi

# Install Django through pip in a virtual environment.
PYTHON="python3"
VENV="$HOME/.venvs/dev-tools"

if python3 -m django --version > /dev/null 2>&1; then
    echo "Django is already installed."
else
    if [ ! -x "$VENV/bin/python" ]; then
        $SUDO apt-get install -y python3-venv
        python3 -m venv "$VENV"
    fi

    PYTHON="$VENV/bin/python"
    if ! "$PYTHON" -c 'import sys; sys.exit(sys.version_info < (3, 9))'; then
        echo "The existing virtual environment needs Python 3.9 or newer."
        exit 1
    fi

    if "$PYTHON" -m django --version > /dev/null 2>&1; then
        echo "Django is already installed in $VENV."
    else
        if ! "$PYTHON" -m pip --version > /dev/null 2>&1; then
            "$PYTHON" -m ensurepip
        fi
        "$PYTHON" -m pip install Django
    fi

    echo "To use Django: source \"$VENV/bin/activate\""
fi

# Show installed versions.
echo "Installed versions:"
docker --version
if docker compose version > /dev/null 2>&1; then
    docker compose version
else
    docker-compose --version
fi
python3 --version
"$PYTHON" -m django --version
