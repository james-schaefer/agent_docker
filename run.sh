#!/bin/bash

USERNAME="$(id -un)"
USER_UID="$(id -u)"
USER_GID="$(id -g)"
HOST_HOME="$(getent passwd "${USER_UID}" | cut -d: -f6)"
CONTAINER_HOME="/home/${USERNAME}"

# Grant local X server access to the container.
# This is the permissive approach suitable for a trusted local machine.
xhost +local:docker

# Ensure the config dirs exist on the host before they are bind-mounted.
mkdir -p "${HOST_HOME}/.pi/agent" "${HOST_HOME}/.claude" "${HOST_HOME}/docker_bridge"

podman run -it \
  --userns=keep-id \
  --name agent-dev \
  --hostname agent-dev \
  --network host \
  -e HOME="${CONTAINER_HOME}" \
  -e DISPLAY=$DISPLAY \
  -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v "${HOST_HOME}/docker_bridge:${CONTAINER_HOME}/docker_bridge" \
  -v "${HOST_HOME}/.pi:${CONTAINER_HOME}/.pi" \
  -v "${HOST_HOME}/.claude:${CONTAINER_HOME}/.claude" \
  localhost/agent-dev

# Revoke access after the container exits
xhost -local:docker
