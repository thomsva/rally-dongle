# Claude Code + kicad-cli + ngspice + Python/C for this project. Built and started by the scripts in the shared claude-docker repository.

# Newest KiCad 10.0.x. "latest" would move the project files to the next major version.
FROM kicad/kicad:10.0

USER root
SHELL ["/bin/bash", "-euo", "pipefail", "-c"]

# The base image gives its user passwordless sudo. Remove it.
RUN sed -i '/NOPASSWD/d' /etc/sudoers && gpasswd -d kicad sudo

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential gdb libreadline-dev python3-venv \
      ca-certificates curl gnupg git less jq procps ripgrep file xz-utils unzip poppler-utils \
    && rm -rf /var/lib/apt/lists/*

# ngspice in /usr/local, ahead of Debian's older one in PATH. KiCad keeps Debian's libngspice.
# No OpenMP: ngspice_simulations/run.sh already runs one job per core.
ARG NGSPICE_VERSION=47
ARG NGSPICE_SHA256=894e649651f1838a14095e5a5439e7d3aa63e87ede14d283173fda4fcdef675f
RUN cd /tmp \
    && curl -fsSL -o ngspice.tar.gz "https://sourceforge.net/projects/ngspice/files/ng-spice-rework/${NGSPICE_VERSION}/ngspice-${NGSPICE_VERSION}.tar.gz/download" \
    && echo "${NGSPICE_SHA256}  ngspice.tar.gz" | sha256sum -c - \
    && tar xzf ngspice.tar.gz && cd "ngspice-${NGSPICE_VERSION}" \
    && ./configure --without-x --with-readline=yes --disable-openmp CFLAGS=-O2 \
    && make -j"$(nproc)" && make install \
    && rm -rf /tmp/ngspice*

# System site packages stay visible, so KiCad's pcbnew module can be imported too.
COPY requirements.txt /opt/requirements.txt
RUN python3 -m venv --system-site-packages /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir -r /opt/requirements.txt

# Rust for the STM32C071 (Cortex-M0+) and for tests on the PC. Rust brings its own linker, so no ARM gcc is needed.
ARG RUSTUP_VERSION=1.29.4
ARG RUSTUP_SHA256=dd881cd289f588cae10e098b675fe77e2dc66cba7246a2ef2381f33a0f363c13
ARG RUST_VERSION=1.101.0
RUN export RUSTUP_HOME=/opt/rustup CARGO_HOME=/opt/cargo \
    && curl -fsSL -o /tmp/rustup-init "https://static.rust-lang.org/rustup/archive/${RUSTUP_VERSION}/x86_64-unknown-linux-gnu/rustup-init" \
    && echo "${RUSTUP_SHA256}  /tmp/rustup-init" | sha256sum -c - \
    && chmod +x /tmp/rustup-init \
    && /tmp/rustup-init -y --no-modify-path --profile minimal --default-toolchain "$RUST_VERSION" \
         -c clippy,rustfmt -t thumbv6m-none-eabi \
    && rm /tmp/rustup-init

# Match the host user, so files in the repository keep the right owner.
ARG HOST_UID=1000
ARG HOST_GID=1000
RUN groupmod -o -g "$HOST_GID" kicad && usermod -o -u "$HOST_UID" -g "$HOST_GID" kicad \
    && mkdir -p /home/kicad/.claude/projects && chown -R kicad:kicad /home/kicad

# Claude Code last, so that "claude-terminal.sh update" only rebuilds from here.
ARG CLAUDE_REFRESH=0
RUN echo "refresh ${CLAUDE_REFRESH}" \
    && curl -fsSL -o /etc/apt/keyrings/claude-code.asc https://downloads.claude.ai/keys/claude-code.asc \
    && gpg --show-keys --with-colons /etc/apt/keyrings/claude-code.asc | grep -q '^fpr:*31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE:' \
    && echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/latest latest main" > /etc/apt/sources.list.d/claude-code.list \
    && apt-get update && apt-get install -y --no-install-recommends claude-code \
    && rm -rf /var/lib/apt/lists/* /root/.gnupg

ENV RUSTUP_HOME=/opt/rustup \
    PATH=/opt/venv/bin:/opt/cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    CLAUDE_CONFIG_DIR=/home/kicad/.claude \
    DISABLE_AUTOUPDATER=1 \
    MPLBACKEND=Agg

USER kicad
CMD ["claude"]
