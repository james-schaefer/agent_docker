# Project Overview

A Docker container for running LLM CLI agents (Pi, Claude Code) with a rich dev
toolchain.

### Dockerfile

 - Base: debian:trixie-slim
 - Toolchain: build-essential, zig, gdb, lldb, strace, llvm/clang/lld (19), cmake, python3, uv, lua5.4, nodejs/npm, ripgrep, jq
 - Embedded: gcc-arm-none-eabi with newlib (STM32 cross-compiles)
 - Docs and diagrams: pandoc, TeX Live + latexmk, graphviz, gnuplot, datamash, imagemagick, librsvg, chromium, mermaid-cli (`mmdc`)
 - Other: git + git-lfs, x11-apps and xclip (clipboard/GUI over the host X server)
 - Arch-aware: Neovim 0.12.6 and Zig 0.17.0 installs handle both amd64 and arm64 at build time, with SHA256 verification. Versions are `ARG`s next to each install.
 - Pinned: Neovim, Zig, Pi 1.4.0, mermaid-cli 12.0.0 (Puppeteer 25.16.0), uv 0.12.7. Floating: Node.js 24.x, Claude Code, Debian packages, the Neovim config.
 - No Java: the JRE that TeX Live would pull in is excluded.
 - agent harnesses: Claude Code, Pi.dev
 - james' Neovim config: cloned from james-schaefer/neovim_config repo 

### Scripts

| Script         | Purpose                                                      |
| -------------- | ------------------------------------------------------------ |
| build.sh       | Builds image with --no-cache, logs to build.log              |
| run.sh         | Runs container with X11, host networking, volume mounts (docker_bridge, ~/.pi, ~/.claude) |
| exec.sh        | Opens extra shell in running container                       |
| restart.sh     | Restarts container (re-grants X access)                      |
| archive.sh     | Renames old container/image to \*.old before rebuild         |
| archive_run.sh | Runs the archived container                                  |

### Other docs

| File                | Contents                                                       |
| ------------------- | -------------------------------------------------------------- |
| spark_notes.md      | DGX Spark (arm64) notes, current version table, host setup     |
| upgrade_planning.md | 2026-10 upgrade decisions (trixie, Zig 0.17, Pi 1.x, mermaid)  |
