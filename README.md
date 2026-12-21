# KuKu Relay (`kuku-relay`)

[![CI & Release](https://github.com/DigDrp/kuku-relay/actions/workflows/ci-release.yml/badge.svg)](https://github.com/DigDrp/kuku-relay/actions/workflows/ci-release.yml)
[![GitHub Release](https://img.shields.io/github/v/release/kukuvm/kuku-relay)](https://github.com/DigDrp/kuku-relay/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

**English** | [简体中文](./README.zh-CN.md)

Open-source, high-concurrency dual-channel relay and peer discovery server for **KuKu Remote** and **KuKuVM**.

All release binaries and container images in [GitHub Releases](https://github.com/DigDrp/kuku-relay/releases/latest) are built directly from this public repository via [GitHub Actions](./.github/workflows/ci-release.yml) with published `.sha256` checksums.

<p align="center">
  <img src="./assets/demo-relay-quickstart.gif" alt="KuKu Relay Quick Start & Health Check Demo" width="820" />
</p>

<p align="center">
  <img src="./assets/relay-topology.svg" alt="KuKu Relay Zero-Knowledge Dual-Channel Architecture" width="860" />
</p>

> **Private Edition branch:** This `private-edition` branch is self-hosted only. The default Cargo build forces Private Self-Hosted Mode, rejects community enrollment, ignores stale contributed-node state, and disables automatic updates. KuKu Cloud, official account services, and official relay fallback are not part of this branch. See [Private Edition build and deployment](./docs/PRIVATE-EDITION.md). Do not use the upstream `kukuvm/kuku-relay` installer or images for this branch.

---

## Key Capabilities

- **Memory-Safe & Auditable (`#![forbid(unsafe_code)]`)**: 100% safe Rust with zero subprocess execution, bounded HTTP/WebSocket payloads, and hardened non-root `systemd` / Docker sandboxing.
- **Mandatory Access Key + End-to-End Encryption**: Every endpoint requires a shared Access Key (`>= 8` characters) verified via constant-time SHA-256 comparison with per-IP brute-force rate limiting (`429`). Payloads are end-to-end encrypted (`X25519 + ChaCha20-Poly1305`) between endpoints so the relay never inspects screen frames or input events.
- **Zero-Login Direct P2P Hole-Punching + Built-in STUN**: Includes a built-in RFC 5389 STUN responder on the same UDP port and real-time rendezvous signaling (`/v1/self-hosted/signal` + `/v1/self-hosted/punch`) so clients connected to a private self-hosted node **without any cloud account login** punch direct LAN / IPv6 / WAN UDP P2P links first ( Make sure both **`<port>/tcp` and `<port>/udp`** are open in your firewall) and fall back seamlessly to relay forwarding on strict Symmetric CGNAT.
- **Dual-Channel Zero-Copy Transport**: Supports simultaneous separated control (`/v1/relay/{id}`) and media (`/v1/relay/{id}__media`) WebSocket lanes with `8 MiB` socket buffers, `TCP_NODELAY`, Linux BBR tuning, and the `KRP-UDP` datagram fast-path.
- **Private Self-Hosted only**: shared Access Key authentication, unlimited throughput/session defaults, zero cloud telemetry, community enrollment disabled, and automatic updates hard-disabled in this branch.
- **NAT & Reverse-Proxy Ready**: Native `--port` and `--public-port` support for NAT VPS environments, plus opt-in `--trust-proxy` for local reverse proxies.
- **One-Click Quick-Import Code (`kuku-relay://v1/...`)**: Upon node creation or startup (`kuku-relay`, `install.sh --systemd`, and `docker-start.sh`), Private Self-Hosted nodes output a single-line `kuku-relay://v1/...` **Import Code** that can be copied and pasted directly into **KuKu Remote** (alongside password-encrypted `kuku-relay://enc1/...` export/import in client settings).

---

## Quick Start (Private Edition)

The Private Edition installer is pinned to this fork, verifies release SHA-256 files, never enrolls into a community pool, and does not use an upstream mirror. Until a release is published for this fork, build from the checked-out source:

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
sudo bash scripts/install.sh --build-from-source --port 17690 --systemd
```

By default the installer uses a local interface address and does not query third-party public-IP services. For WAN access, supply your public address explicitly with `--public-ip <IP-or-domain>`, and configure firewall/NAT rules for both TCP and UDP on the selected port.

After startup, copy the printed **Import Code** (`kuku-relay://v1/...`) into **KuKu Remote → Import Relay Code**, or enter the WSS URL and Access Key manually.

---

## Quick Start (Docker Compose)

Clone this branch, provide a strong Access Key and build the image locally from the Private Edition Dockerfile:

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
export KUKU_RELAY_KEY="replace_with_a_random_secret_of_at_least_8_characters"
docker compose up -d --build
```

The Compose file builds the local source and tags it as `ghcr.io/digdrp/kuku-relay:latest`. It does not configure any cloud enrollment or updater. Set `RELAY_PUBLIC_IP` explicitly when the node must advertise a WAN address.

> **Native TLS & Zero-Downtime Certificate Hot-Reload**: To enable `wss://` directly on `kuku-relay` without a reverse proxy, place your domain certificate & key in a directory (supports `fullchain.pem + privkey.pem`, `cert.pem + key.pem`, `tls.crt + tls.key`, etc.) and uncomment `- ./certs:/certs:ro` + `RELAY_TLS_CERT_DIR: "/certs"` in `docker-compose.yml` (or pass `--tls-cert-dir /etc/letsencrypt/live/<domain>` to `docker-start.sh` / `install.sh`). `kuku-relay` checks for certificate updates every 30s and hot-reloads without dropping active connections!
>
> If `docker pull ghcr.io/digdrp/kuku-relay:latest` fails with `unauthorized` (e.g. stale local GHCR credentials or private package permissions), run `docker logout ghcr.io` or use `scripts/docker-start.sh` above, which automatically falls back to building a runtime image from the SHA-256 verified static release binary.

---

## Upgrading

Private Edition never performs background update checks or downloads. Administrators upgrade manually from a verified release of this fork or rebuild from the checked-out source. The `upgrade.sh` helper only targets this fork's release assets; no official mirror is configured.

```bash
# Check installed version vs latest GitHub Release (no changes made)
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/upgrade.sh | bash -s -- --check

# Verify SHA-256 checksum, upgrade from GitHub Releases, and restart systemd service if active
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/upgrade.sh | sudo bash
```

For Docker deployments:

```bash
RELAY_PORT=17690 KUKU_RELAY_KEY=your-saved-key bash scripts/docker-start.sh --upgrade
```

---

## Uninstalling

### 1. One-Click Complete Uninstall (systemd / daemon / binary / config / Docker)

```bash
# Full uninstall: stops and removes systemd service, background daemon, binaries,
# /etc/kuku-relay, /var/lib/kuku-relay, kuku-relay system user, and Docker container/volume
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash

# Keep configuration & Access Key for a future reinstall (--keep-config)
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash -s -- --keep-config

# Preview planned cleanup without modifying anything (--dry-run); add --purge to remove local Docker images
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash -s -- --dry-run

# Or pass --uninstall directly to install.sh
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/install.sh | sudo bash -s -- --uninstall
```

### 2. Docker / Docker Compose Uninstall

```bash
# Remove container and volume kuku-relay-state (add --keep-data to preserve volume, --purge-image to remove images)
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/docker-start.sh | bash -s -- --uninstall

# Or with Docker Compose / Docker CLI
docker compose down -v
# Or: docker rm -f kuku-relay && docker volume rm kuku-relay-state
```

### 3. Manual Step-by-Step Uninstall (systemd)

```bash
sudo systemctl disable --now kuku-relay.service
sudo rm -f /etc/systemd/system/kuku-relay.service
sudo systemctl daemon-reload
sudo rm -rf /opt/kuku-relay /usr/local/bin/kuku-relay /usr/local/bin/kuku-relay.prev /etc/kuku-relay /var/lib/kuku-relay
sudo userdel kuku-relay 2>/dev/null || true
```

---

## CLI Options & Environment Variables

| Option / Variable | Description | Default |
|---|---|---|
| `--port`, `-p` / `RELAY_PORT` | TCP & UDP listen port | Random free port (`10000–50000`) |
| `--public-port` / `RELAY_PUBLIC_PORT` | External NAT port shown in `Server URL` | Same as `--port` |
| `--bind <HOST:PORT>` | Explicit bind address | `0.0.0.0:<port>` |
| `--key`, `-k` / `KUKU_RELAY_KEY` | Shared Access Key (`8..=256` chars) in Private Self-Hosted Mode | Auto-generated `kuku_<32hex>` |
| `--self-hosted` / `RELAY_MODE=self-hosted` | Force Private Self-Hosted Mode (ignores any saved contributed state or `OFFICIAL_NODE_*` env) | Enabled when no contributed config is active |
| | `--public-ip` / `RELAY_PUBLIC_IP` | Public IP or domain to advertise; supply explicitly for WAN use | Local interface address (no third-party IP lookup) |
| `--pubkey` / `KUKU_RELAY_PUBKEY` | Optional 64-hex Ed25519 public key fingerprint | Unset |
| `--max-sessions` / `RELAY_MAX_SESSIONS` | Optional concurrent session ceiling (`0` = unlimited) | `0` (Unlimited) |
| `--tls-cert-dir` / `RELAY_TLS_CERT_DIR` | Optional TLS certificate folder (auto-discovers `fullchain.pem+privkey.pem`, `cert.pem+key.pem`, `tls.crt+tls.key`, etc., with 30s auto hot-reload) | Unset |
| `--tls-cert` / `RELAY_TLS_CERT` | Optional TLS fullchain PEM path (pair with `--tls-key`; 30s hot-reload) | Unset |
| `--tls-key` / `RELAY_TLS_KEY` | Optional TLS private key PEM path (pair with `--tls-cert`) | Unset |
| `--trust-proxy` / `RELAY_TRUST_PROXY` | Honor `X-Forwarded-For` / `X-Real-IP` from local proxy | `false` |
| `--keygen` | Generate an Ed25519 keypair JSON and exit | — |
| `--version`, `-V` | Print version and exit | — |

---

## Build from Source

```bash
git clone https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
cargo build --release --locked
cargo test --locked
```

## Acknowledgements

Thanks to **[LINUX DO](https://linux.do/)** .

## License

[MIT](./LICENSE)
