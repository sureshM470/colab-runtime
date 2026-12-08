#!/usr/bin/env bash
# Start the Colab local runtime and print the URL to paste into
# Colab -> Connect -> "Connect to a local runtime".
#
# Usage:
#   ./start-colab.sh          start, or if already running (e.g. after a reboot) print the current URL
#   ./start-colab.sh logs     follow container logs
#   ./start-colab.sh stop     stop and remove the container
#
# Your files: ~/colab-content on this PC, shown in Colab at /content/myfiles.
# GPU: used when this machine has a usable NVIDIA GPU, otherwise it runs on the CPU.
# Env overrides: COLAB_HOST_DIR (default ~/colab-content), COLAB_PORT (default 9000),
#                COLAB_GPU (1 = always use the GPU, 0 = never, unset = detect)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export COLAB_HOST_DIR="${COLAB_HOST_DIR:-$HOME/colab-content}"
# Made here as you, not by Docker (which would make it owned by root).
mkdir -p "$COLAB_HOST_DIR"
COLAB_HOST_DIR="$(cd "$COLAB_HOST_DIR" && pwd)"
export COLAB_PORT="${COLAB_PORT:-9000}"
compose=(docker compose -f "$SCRIPT_DIR/docker-compose.yml" -p colab-runtime)

case "${1:-start}" in
  start) ;;
  logs) exec "${compose[@]}" logs -f ;;
  stop) exec "${compose[@]}" down ;;
  *) echo "Usage: $0 [start|logs|stop]" >&2; exit 2 ;;
esac

# An NVIDIA GPU that containers can use: the driver works and Docker has the NVIDIA runtime.
gpu_usable() {
  command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi -L >/dev/null 2>&1 \
    && docker info --format '{{json .Runtimes}}' 2>/dev/null | grep -q nvidia
}

case "${COLAB_GPU:-}" in
  1) use_gpu=1 ;;
  0) use_gpu=0 ;;
  "") if gpu_usable; then use_gpu=1; else use_gpu=0; fi ;;
  *) echo "COLAB_GPU must be 1, 0 or unset (got: $COLAB_GPU)" >&2; exit 2 ;;
esac

if [[ "$use_gpu" == 1 ]]; then
  compose+=(-f "$SCRIPT_DIR/docker-compose.gpu.yml")
  echo "GPU: on ($(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -n 1 || echo NVIDIA))"
else
  echo "GPU: off, running on the CPU${COLAB_GPU:+ (COLAB_GPU=0)}"
  if [[ -z "${COLAB_GPU:-}" ]]; then
    echo "     (no usable NVIDIA GPU found; COLAB_GPU=1 forces it on)"
  fi
fi
echo "Mounting $COLAB_HOST_DIR -> /content/myfiles"
"${compose[@]}" up -d

# Only read logs from the container's current start: older lines hold tokens from before a restart.
started="$(docker inspect -f '{{.State.StartedAt}}' "$("${compose[@]}" ps -q colab)")"

echo -n "Waiting for the runtime to print its token"
token=""
for _ in $(seq 1 120); do
  token="$("${compose[@]}" logs --since "$started" colab 2>/dev/null \
    | grep -oE 'token=[A-Za-z0-9]+' | tail -n 1 | cut -d= -f2)" || true
  [[ -n "$token" ]] && break
  echo -n "."
  sleep 1
done
echo

if [[ -z "$token" ]]; then
  echo "No token found after 120s. Check: $0 logs" >&2
  exit 1
fi

echo
echo "Paste this into Colab -> Connect -> Connect to a local runtime:"
echo
echo "  http://127.0.0.1:${COLAB_PORT}/?token=${token}"
echo
echo "Stop with: $0 stop"
