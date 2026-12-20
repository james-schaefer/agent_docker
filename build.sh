#!/bin/bash
set -o pipefail

USER_UID="$(id -u)"
USER_GID="$(id -g)"
USERNAME="$(id -un)"

# Create host mount sources up front (new machine, or if a dir was deleted).
# A missing bind-mount source gets auto-created root-owned by the Docker daemon.
mkdir -p "$HOME/.pi/agent" "$HOME/.claude" "$HOME/docker_bridge"

docker build --no-cache \
  --build-arg USERNAME="${USERNAME}" \
  --build-arg USER_UID="${USER_UID}" \
  --build-arg USER_GID="${USER_GID}" \
  --progress=plain \
  -t agent-dev . 2>&1 | tee build.log
