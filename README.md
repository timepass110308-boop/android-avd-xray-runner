# Android AVD X-Ray Runner

Generic, 100% open-source container image providing:
- Ubuntu 24.04 + Android SDK Platform-Tools + Emulator + API 35 (`google_apis;x86_64`)
- Pre-created exact-DP `540×1200 @ 210dpi` (`411.4 × 914.3 dp`) AVD (`jl_avd_api35`, 3 cores, 4 GB RAM, emulated camera, pre-warmed QuickBoot snapshot `warm_boot`)
- Official `scrcpy-server` v3.1 (raw H.264 + low-latency binary control)
- Isolated Python X-Ray runtime (`aiohttp`, `websockets`, `av`, `opencv-python-headless`, `numpy`, `pillow`, `huggingface-hub`, `httpx`, `playwright` + Chromium)
- `cloudflared` + GitHub CLI (`gh`) + OpenSSH server for GitHub Codespaces

Contains **zero** proprietary source code, APKs, datasets, or credentials.
