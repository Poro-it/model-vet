#!/usr/bin/env bash
# Installs what model-vet needs on Ubuntu/Debian (native or WSL2) and builds the tools image.
# Run as your normal user; it calls sudo for packages. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")"

need() { command -v "$1" >/dev/null 2>&1; }

echo "== packages: podman, python3, curl"
if ! need podman || ! need python3 || ! need curl; then
  sudo apt-get update
  sudo apt-get install -y podman python3 curl
fi
podman --version
python3 --version

echo "== Ollama (the run test serves the model with your own Ollama binary)"
if ! need ollama; then
  echo "Ollama is not installed. Installing with the official script (https://ollama.com/install.sh)."
  curl -fsSL https://ollama.com/install.sh | sh
fi
ollama --version || true

echo "== GPU"
if [ -e /dev/dxg ]; then
  echo "WSL2 GPU found (/dev/dxg): nothing more to install."
elif need nvidia-smi; then
  if [ -e /etc/cdi/nvidia.yaml ] || [ -e /var/run/cdi/nvidia.yaml ]; then
    echo "NVIDIA GPU with a CDI spec: Podman can use it."
  else
    echo "NVIDIA GPU found but no CDI spec, so the run test would use the CPU."
    echo "To give Podman the GPU, install nvidia-container-toolkit, then:"
    echo "  sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml"
  fi
else
  echo "No NVIDIA GPU found: the run test will use the CPU (slow for big models, fine for small ones)."
fi

echo "== tools image"
podman build -t localhost/model-vet:1 -f Containerfile .

echo "== self-test (no network)"
podman run --rm --network none -v "$PWD":/src:ro localhost/model-vet:1 python /src/tests/test_inspect.py

echo
echo "Ready. Try: python3 vet.py hf Qwen/Qwen2.5-0.5B-Instruct-GGUF qwen2.5-0.5b-instruct-q4_k_m.gguf"
