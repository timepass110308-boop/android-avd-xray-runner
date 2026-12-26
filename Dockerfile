# 100% Generic Open-Source Android 15 KVM + scrcpy 3.1 + Playwright X-Ray Runner
# Contains ZERO proprietary code, APKs, imagery, or secrets.
FROM ubuntu:24.04

LABEL org.opencontainers.image.source="https://github.com/timepass110308-boop/android-avd-xray-runner"
LABEL org.opencontainers.image.description="Generic Open-Source Android 15 KVM (540x1200@210dpi) + scrcpy 3.1 + Playwright X-Ray Runner"
LABEL org.opencontainers.image.licenses="MIT"

ENV DEBIAN_FRONTEND=noninteractive
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV ANDROID_AVD_HOME=/opt/android-avd
ENV XRAY_VENV=/opt/xray-venv
ENV SCRCPY_DIR=/opt/scrcpy
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers
ENV PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${ANDROID_HOME}/emulator:${XRAY_VENV}/bin:${PATH}"

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl wget unzip git jq procps iproute2 net-tools sudo \
    openssh-server gnupg lsb-release \
    openjdk-17-jre-headless \
    python3 python3-venv python3-pip \
    ffmpeg libgl1 libglib2.0-0 libnss3 libx11-6 libxext6 libxi6 libxrender1 \
    libxtst6 libpulse0 libasound2t64 libxcursor1 libxdamage1 libxfixes3 \
    libxrandr2 libxcomposite1 libgbm1 libdrm2 mesa-vulkan-drivers \
    libvulkan1 vulkan-tools libegl1 libgles2 \
    libatk1.0-0 libatk-bridge2.0-0 libcups2 libatspi2.0-0 libxkbcommon0 \
    libnspr4 libdbus-1-3 libxcb1 libx11-xcb1 libexpat1 \
    libpango-1.0-0 libcairo2 fonts-liberation fonts-noto-core fonts-noto-ui-core \
    fonts-lohit-gujr fonts-lohit-deva \
    && rm -rf /var/lib/apt/lists/*

# Install GitHub CLI (gh) + cloudflared
RUN mkdir -p /etc/apt/keyrings \
    && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
      -o /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
      -o /usr/local/bin/cloudflared && chmod +x /usr/local/bin/cloudflared

# Install Android Command-Line Tools + Emulator + API 35 google_apis x86_64
RUN mkdir -p "${ANDROID_HOME}/cmdline-tools" "${ANDROID_AVD_HOME}" \
    && curl -fsSL https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip -o /tmp/cmdtools.zip \
    && unzip -q /tmp/cmdtools.zip -d "${ANDROID_HOME}/cmdline-tools" \
    && mv "${ANDROID_HOME}/cmdline-tools/cmdline-tools" "${ANDROID_HOME}/cmdline-tools/latest" \
    && rm -f /tmp/cmdtools.zip

RUN yes | sdkmanager --licenses >/dev/null 2>&1 || true \
    && sdkmanager --install \
      "platform-tools" \
      "emulator" \
      "system-images;android-35;google_apis;x86_64" \
    && rm -rf /root/.android/cache "${ANDROID_HOME}/.temp"

# Pre-create Exact-DP 540x1200 @ 210dpi AVD (411.4 x 914.3 dp identical to 1080x2400 @ 420dpi; 4x fewer pixels!)
# Uses emulated camera (0 CPU virtualscene 3D mesh overhead), 3 KVM cores, 4 GB RAM.
RUN echo "no" | avdmanager create avd \
      --name jl_avd_api35 \
      --package "system-images;android-35;google_apis;x86_64" \
      --force \
    && CFG="${ANDROID_AVD_HOME}/jl_avd_api35.avd/config.ini" \
    && printf '\nhw.ramSize=4096\nvm.heapSize=512\nhw.cpu.ncore=3\nhw.lcd.width=540\nhw.lcd.height=1200\nhw.lcd.density=210\nhw.gpu.enabled=yes\nhw.gpu.mode=swiftshader_indirect\nhw.camera.back=emulated\nhw.camera.front=emulated\nhw.keyboard=yes\nhw.sensors.orientation=yes\nhw.sensors.proximity=yes\nhw.audioInput=no\nhw.audioOutput=no\ndisk.dataPartition.size=3072M\n' >> "$CFG"

# Download official scrcpy-server v3.1 (H.264 video + low-latency binary control socket)
ARG SCRCPY_VERSION=3.1
RUN mkdir -p "${SCRCPY_DIR}" \
    && curl -fsSL "https://github.com/Genymobile/scrcpy/releases/download/v${SCRCPY_VERSION}/scrcpy-server-v${SCRCPY_VERSION}" \
      -o "${SCRCPY_DIR}/scrcpy-server.jar" \
    && echo "${SCRCPY_VERSION}" > "${SCRCPY_DIR}/VERSION"

# Install Python X-Ray + Playwright Chromium runtime in isolated venv
RUN python3 -m venv "${XRAY_VENV}" \
    && "${XRAY_VENV}/bin/pip" install --no-cache-dir --upgrade pip \
    && "${XRAY_VENV}/bin/pip" install --no-cache-dir \
      aiohttp==3.11.11 \
      websockets==14.1 \
      av==14.0.1 \
      opencv-python-headless==4.10.0.84 \
      numpy==2.2.1 \
      pillow==11.0.0 \
      huggingface-hub==0.27.1 \
      httpx==0.28.1 \
      playwright==1.51.0 \
    && mkdir -p "${PLAYWRIGHT_BROWSERS_PATH}" \
    && "${XRAY_VENV}/bin/playwright" install chromium

# Create Codespaces vscode user with passwordless sudo & proper permissions
RUN useradd -m -s /bin/bash vscode || true \
    && echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode \
    && mkdir -p /var/run/sshd \
    && chown -R vscode:vscode "${ANDROID_AVD_HOME}" "${SCRCPY_DIR}" \
    && chmod -R a+rX "${ANDROID_HOME}" "${XRAY_VENV}" "${PLAYWRIGHT_BROWSERS_PATH}"

WORKDIR /workspaces
