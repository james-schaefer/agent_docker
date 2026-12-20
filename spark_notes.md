# DGX Spark (ARM64) Notes

## Platform

The NVIDIA DGX Spark uses ARM64 (aarch64) Grace CPUs. The Docker image builds and
runs on both x86_64 and arm64 without separate Dockerfiles.

## Image Versions (2026-10-23)

| Component | Version | How it is installed |
|---|---|---|
| Base image | `debian:trixie-slim` (Debian 13) | `FROM` |
| Neovim | 0.12.6 | release tarball, `ARG NVIM_VERSION` + SHA256 per arch |
| Zig | 0.17.0 | release tarball, `ARG ZIG_VERSION` + SHA256 per arch |
| Node.js | 24.x LTS (floats; 24.22.1 at last build) | NodeSource `setup_24.x` |
| Pi | 1.4.0 | npm, `ARG PI_VERSION`, `--ignore-scripts` |
| mermaid-cli | 12.0.0 (Puppeteer 25.16.0) | npm, uses distro Chromium |
| Chromium | 156.x (floats) | apt |
| uv | 0.12.7 | copied from `ghcr.io/astral-sh/uv` image |
| Claude Code | latest at build time | official installer |
| GCC | 14.2 | apt |
| LLVM / clang / lld / lldb | 19 | apt |
| arm-none-eabi-gcc | 14.2.1 | apt |
| Python | 3.13 | apt |

Versions marked "floats" or "latest" change on every `--no-cache` rebuild.

## Changes Made

### Dockerfile — architecture-aware downloads

Neovim and Zig are downloaded as prebuilt release binaries. The build detects the
architecture at image build time, picks the matching tarball, and verifies its
SHA256 before extracting:

```dockerfile
ARG NVIM_VERSION=0.12.6
ARG NVIM_SHA256_AMD64=474430d53e6264f6d6dd18db42d6dc9df3a1b56ca9e88a325bbf860e1a811d87
ARG NVIM_SHA256_ARM64=8f1f64a0bdb97247034038c3823c6cbad5bdf9ecd5751b85494b71c3ee04c815
RUN ARCH=$(dpkg --print-architecture) && \
    case "$ARCH" in \
      amd64)   NVIM_ARCH="x86_64"; NVIM_SHA256="${NVIM_SHA256_AMD64}" ;; \
      arm64)   NVIM_ARCH="arm64";  NVIM_SHA256="${NVIM_SHA256_ARM64}" ;; \
      *)       echo "Unsupported arch: $ARCH" && exit 1 ;; \
    esac && \
    curl -fsSL -o /tmp/nvim.tar.gz "https://github.com/neovim/neovim/releases/download/v${NVIM_VERSION}/nvim-linux-${NVIM_ARCH}.tar.gz" && \
    echo "${NVIM_SHA256}  /tmp/nvim.tar.gz" | sha256sum -c - && \
    tar -xz -C /usr/local --strip-components=1 -f /tmp/nvim.tar.gz && \
    rm /tmp/nvim.tar.gz
```

Zig follows the same pattern (`ZIG_ARCH` is `x86_64` or `aarch64`). To upgrade
either tool, change the version and both SHA256 `ARG`s.

The arm64 Neovim SHA256 was taken from the GitHub release listing and has not been
hashed independently; the first Spark build is its real check.

### Dockerfile — Mermaid on arm64

Puppeteer's bundled Chrome download has no linux-arm64 build, so `mmdc` uses the
Debian `chromium` package instead (`PUPPETEER_SKIP_DOWNLOAD=true`,
`PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium`).

### run.sh — GPU passthrough

Added `--gpus all` to the `docker run` command so all NVIDIA GPUs are visible inside
the container via the NVIDIA Container Toolkit.

### run.sh — host networking

Changed to `--network host` to allow the container to reach local services on the host
(e.g. a vLLM instance on port 8000). As a side effect, `--hostname` is not compatible
with host networking and was removed; the container inherits the host's hostname.

## Host Prerequisites (DGX Spark)

### 1. Verify NVIDIA Container Toolkit is installed

```bash
nvidia-ctk --version
docker info | grep -i runtime
# Expected output includes: Runtimes: nvidia runc
```

### 2. Install if missing

```bash
sudo apt install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

### 3. Smoke-test GPU access before building

```bash
docker run --rm --gpus all nvidia/cuda:13.4.3-base-ubuntu24.04 nvidia-smi
```

This should print the GPU table. If it fails, the toolkit is not correctly configured.

## Building on the Spark

No extra flags are needed — Docker on an ARM64 host defaults to `linux/arm64`:

```bash
./build.sh
```
