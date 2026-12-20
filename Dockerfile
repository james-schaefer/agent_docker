FROM debian:trixie-slim

ARG USERNAME=schaefer
ARG HOME_DIR=/home/${USERNAME}
ARG USER_UID=1000
ARG USER_GID=1000

RUN apt-get update && \
    apt-get install -y \
        bash \
        curl \
        ca-certificates \
        build-essential \
        linux-headers-generic \
        binutils \
        strace \
        ripgrep \
        libcapstone-dev \
        gdb \
        python3 \
        python3-dev \
        python3-pip \
        cmake \
        gcc-arm-none-eabi \
        binutils-arm-none-eabi \
        libnewlib-arm-none-eabi \
        libstdc++-arm-none-eabi-newlib \
        autoconf \
        automake \
        gettext \
        unzip \
        tar \
        xz-utils \
        git \
        git-lfs \
        llvm-dev \
        libclang-dev \
        clang \
        lldb \
        lld \
        zlib1g-dev \
        libzstd-dev \
        lua5.4 \
        liblua5.4-dev \
        pandoc \
        texlive-latex-recommended \
        texlive-latex-extra \
        texlive-fonts-recommended \
        latexmk \
        python3-venv \
        librsvg2-bin \
        imagemagick \
        chromium \
        locales \
        jq \
        x11-apps \
        xclip \
        gnuplot-nox \
        datamash \
        graphviz \
        default-jre-headless- && \
    rm -rf /var/lib/apt/lists/* && \
    git lfs install --system --skip-repo && \
    echo "en_US.UTF-8 UTF-8" >> /etc/locale.gen && \
    locale-gen en_US.UTF-8 && \
    update-locale LANG=en_US.UTF-8

# Fix up user account
RUN groupadd -g ${USER_GID} ${USERNAME} && \
    useradd -m -d ${HOME_DIR} -s /bin/bash -u ${USER_UID} -g ${USER_GID} ${USERNAME} && \
    install -d -m 0755 -o ${USER_UID} -g ${USER_GID} \
        ${HOME_DIR}/docker_bridge ${HOME_DIR}/.pi/agent ${HOME_DIR}/.claude && \
    test "$(id -u ${USERNAME})" = "${USER_UID}" && \
    test "$(id -g ${USERNAME})" = "${USER_GID}"

# Node.js 24 LTS from NodeSource (Pi needs >= 22.19, mermaid-cli >= 22.13; floats within 24.x)
RUN curl -fsSL https://deb.nodesource.com/setup_24.x | bash - && \
    apt-get install -y nodejs && \
    rm -rf /var/lib/apt/lists/*

# Neovim release binary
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

# Zig release binary
ARG ZIG_VERSION=0.17.0
ARG ZIG_SHA256_AMD64=1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026
ARG ZIG_SHA256_ARM64=9e8d11661d4ae3bd57702a3832781e23ad151dde5798e16a5ccd503f65234ff8
RUN ARCH=$(dpkg --print-architecture) && \
    case "$ARCH" in \
      amd64)   ZIG_ARCH="x86_64";  ZIG_SHA256="${ZIG_SHA256_AMD64}" ;; \
      arm64)   ZIG_ARCH="aarch64"; ZIG_SHA256="${ZIG_SHA256_ARM64}" ;; \
      *)       echo "Unsupported arch: $ARCH" && exit 1 ;; \
    esac && \
    curl -fsSL -o /tmp/zig.tar.xz "https://ziglang.org/download/${ZIG_VERSION}/zig-${ZIG_ARCH}-linux-${ZIG_VERSION}.tar.xz" && \
    echo "${ZIG_SHA256}  /tmp/zig.tar.xz" | sha256sum -c - && \
    tar -xJ -C /usr/local --strip-components=1 -f /tmp/zig.tar.xz && \
    rm /tmp/zig.tar.xz && \
    ln -sf /usr/local/zig /usr/local/bin/zig

# Symlink vi, vim, neovim → nvim (system-wide, works in scripts and non-interactive shells)
RUN ln -sf /usr/local/bin/nvim /usr/local/bin/vim && \
    ln -sf /usr/local/bin/nvim /usr/local/bin/vi && \
    ln -sf /usr/local/bin/nvim /usr/local/bin/neovim

RUN echo 'export PS1="\u@agent-dev:\w\$ "' > /etc/profile.d/prompt.sh

# uv (Astral's Python package manager) — prebuilt binary copied from the
# official image, so no shell installer / curl|sh pipeline is needed.
# Pin the tag to a uv release; bump when upgrading.
COPY --from=ghcr.io/astral-sh/uv:0.12.7 /uv /uvx /usr/local/bin/

# Install pi coding agent
#ARG PI_VERSION=1.4.0
ARG PI_VERSION=1.10.0
RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent@${PI_VERSION}

# Mermaid CLI (mmdc). Renders in headless Chromium; use the distro chromium
# instead of Puppeteer's download (which has no linux-arm64 build).
# Puppeteer is a peer dependency of mermaid-cli, so install it explicitly.
# mmdc is wrapped so it always runs with the --no-sandbox config.
ARG MERMAID_CLI_VERSION=12.0.0
ARG PUPPETEER_VERSION=25.16.0
ENV PUPPETEER_SKIP_DOWNLOAD=true
ENV PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium
RUN npm install -g @mermaid-js/mermaid-cli@${MERMAID_CLI_VERSION} puppeteer@${PUPPETEER_VERSION} && \
    mkdir -p /etc/mermaid && \
    echo '{"args":["--no-sandbox","--disable-setuid-sandbox"]}' > /etc/mermaid/puppeteer.json && \
    mv "$(npm prefix -g)/bin/mmdc" "$(npm prefix -g)/bin/mmdc.real" && \
    printf '#!/bin/sh\nexec "%s/bin/mmdc.real" -p /etc/mermaid/puppeteer.json "$@"\n' "$(npm prefix -g)" > "$(npm prefix -g)/bin/mmdc" && \
    chmod +x "$(npm prefix -g)/bin/mmdc"

USER ${USERNAME}
WORKDIR ${HOME_DIR}

# System-wide environment variables
ENV EDITOR=nvim
ENV VISUAL=nvim
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# Install neovim config
RUN git clone --depth=1 https://github.com/james-schaefer/neovim_config.git ~/.config/nvim

# Fix up path for AI agents
RUN echo 'export PATH="$HOME/.local/bin:$HOME/.npm-global/bin:$PATH"' >> ~/.bashrc

# Install Claude Code
RUN curl -fsSL https://claude.ai/install.sh | bash

CMD ["bash","-lc","exec /bin/bash -l"]
