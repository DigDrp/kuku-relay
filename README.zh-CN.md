# KuKu Relay 自部署节点 (`kuku-relay`)

[![CI & Release](https://github.com/DigDrp/kuku-relay/actions/workflows/ci-release.yml/badge.svg)](https://github.com/DigDrp/kuku-relay/actions/workflows/ci-release.yml)
[![GitHub Release](https://img.shields.io/github/v/release/kukuvm/kuku-relay)](https://github.com/DigDrp/kuku-relay/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

[English](./README.md) | **简体中文**

面向 **KuKu 远程（KuKu Remote）** 与 **KuKu 模拟器（KuKuVM）** 的开源高并发双通道自建中继与节点发现服务端。

所有预编译安装包与容器镜像均由本公开仓库通过 [GitHub Actions](./.github/workflows/ci-release.yml) 从源码透明构建并发布至 [GitHub Releases](https://github.com/DigDrp/kuku-relay/releases/latest)，随包附带 `.sha256` 校验文件，全流程公开可审计。

<p align="center">
  <img src="./assets/demo-relay-quickstart.gif" alt="KuKu Relay 启动与健康检查实机动态演示" width="820" />
</p>

<p align="center">
  <img src="./assets/relay-topology.svg" alt="KuKu Relay 零知识双通道架构图" width="860" />
</p>

> **Private Edition 分支说明：** 当前 `private-edition` 分支仅支持私有自建模式。默认 Cargo 构建会强制使用 Private Self-Hosted Mode、拒绝社区注册、忽略旧社区节点状态，并关闭自动更新。本分支不使用 KuKu Cloud、官方账号服务或官方中继回退。请阅读[私有版构建与部署说明](./docs/PRIVATE-EDITION.md)，不要使用上游 `kukuvm/kuku-relay` 安装脚本或镜像。

---

## 核心特性

- **内存安全与透明可审计（`#![forbid(unsafe_code)]`）**：100% 安全 Rust 编写，零外部命令执行，内置请求体与帧大小边界保护，支持非 root `systemd` 与无特权 Docker 容器运行。
- **强制密钥鉴权 + 端到端加密（E2EE）**：所有接口强制要求共享访问密钥（`>= 8` 位，基于定长恒定时间 SHA-256 比对并内置单 IP 防爆破限流）；业务流量由两端客户端通过 `X25519 + ChaCha20-Poly1305` 端到端加密传输，中继节点不解密画面与输入数据。
- **免登录原生 P2P 直连打洞 + 同端口内置 STUN**：在既有 UDP 端口内置标准 RFC 5389 STUN 地址反射服务，并提供免账号实时打洞协调信令（`/v1/self-hosted/signal` 与 `/v1/self-hosted/punch`），使不登录任何云端账号的自建节点连接也能与官方节点一样优先打通局域网 / IPv6 / 跨网 UDP P2P 直连（防火墙/安全组请同时放行 **`<端口>/tcp` 与 `<端口>/udp`**），仅在严格对称型 CGNAT 无法直连时无感回退至自建中继保底转发。
- **控制与媒体物理双通道转发**：原生支持控制信令通道（`/v1/relay/{id}`）与视频流独立通道（`/v1/relay/{id}__media`）并发配对，配备 `8 MiB` 套接字缓冲、`TCP_NODELAY`、Linux BBR 调优与 `KRP-UDP` 数据报快速通道。
- **无任何使用限制（自建模式）& 支持社区贡献节点池接入（`--enroll-token`）**：纯私有自建模式默认不限带宽、不限并发会话数、零云端通信且**默认严格关闭自动更新（`auto_update_enabled = false`）**；社区贡献模式通过 `--enroll-token` 一键接入 `control-remote.kukuvm.com` 共享加速池（单次 HMAC 会话票据 + JTI 防重放），默认开启**零服务端信任的双重 Ed25519 签名自动更新**（同时强制校验云端控制面签名与离线冷密钥 `OFFICIAL_OFFLINE_RELEASE_PUBKEY_HEX` 签名、逐跳 DNS 防 SSRF 绑定、零断流会话排空与 2 次启动失败自动回滚 `.prev`），节点主随时可通过 `--no-auto-update` / `RELAY_AUTO_UPDATE=false` 本地硬锁定关闭或在控制台一键切换。
- **原生适配 NAT 与反向代理**：支持通过 `--port` 与 `--public-port` 分别指定内网监听端口与公网映射端口，并提供显式 `--trust-proxy` 反代头信任开关。
- **一键导入码直连（`kuku-relay://v1/...`）**：私有自建节点在创建与启动完成时（含二进制直跑、`install.sh --systemd` 与 `docker-start.sh`）会自动输出单行无前缀的 `kuku-relay://v1/...` **Import Code（导入码）**，可直接复制粘贴至 **KuKu 远程** 一键完成节点配置（客户端设置内亦支持密码加密的 `kuku-relay://enc1/...` 配置导出与导入）。

---

## 快速安装（Private Edition）

Private Edition 安装脚本固定使用本 Fork，强制校验 SHA-256，不会注册社区节点，也不会回退到上游镜像。首次发布包尚未生成时，请从源码构建：

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
sudo bash scripts/install.sh --build-from-source --port 17690 --systemd
```

默认只使用本机网卡地址，不会访问第三方公网 IP 查询服务。需要跨公网连接时，请显式传入 `--public-ip <IP或域名>`，并在防火墙/NAT 中放行所选端口的 TCP 与 UDP。

服务启动后，将输出的 **Import Code**（`kuku-relay://v1/...`）复制到 **KuKu 远程 → 导入中继码**。

---

## Docker Compose

从本 Fork 克隆源码，设置强随机 Access Key，并在本机构建私有版镜像：

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
export KUKU_RELAY_KEY="替换为至少 8 位的随机强密钥"
docker compose up -d --build
```

Compose 文件从本地 Private Edition Dockerfile 构建镜像，不配置云端注册或自动更新。需要公网访问时，请显式设置 `RELAY_PUBLIC_IP`。

> **原生 TLS 与证书自动热重载**：如需直接由 `kuku-relay` 启用 `wss://`（无需额外反代），只需将域名证书放入宿主机目录（支持 `fullchain.pem + privkey.pem`、`cert.pem + key.pem`、`tls.crt + tls.key` 等），并在 `docker-compose.yml` 取消 `- ./certs:/certs:ro` 与 `RELAY_TLS_CERT_DIR: "/certs"` 注释（或执行 `docker-start.sh --tls-cert-dir /etc/letsencrypt/live/<域名>`）。`kuku-relay` 会每 30 秒自动检测证书变更并零中断热更新，无需重启容器！
>
> 若在拉取 `ghcr.io/digdrp/kuku-relay:latest` 时遇到 `unauthorized`（或本地存在过期 GHCR 凭证），请先尝试 `docker logout ghcr.io`，或直接使用上方 `scripts/docker-start.sh`（会自动降级为基于 SHA-256 校验静态二进制构建本地镜像，无需登录即可启动）。

---

## 手动升级

Private Edition 不会在后台检查或下载更新。管理员应从本 Fork 的已验证 Release 手动升级，或从检出的源码重新构建。分支中的 `upgrade.sh` 只指向本 Fork 的发布资产，不配置官方镜像。

```bash
# 仅检查当前已装版本与 GitHub Releases 最新版本（不修改任何文件）
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/upgrade.sh | bash -s -- --check

# 从 GitHub Releases 下载校验 SHA-256 后升级二进制，并平滑重启 systemd 服务
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/upgrade.sh | sudo bash
```

Docker 部署手动升级：

```bash
RELAY_PORT=17690 KUKU_RELAY_KEY=你的密钥 bash scripts/docker-start.sh --upgrade
```

---

## 卸载指南

### 1. 一键彻底卸载（systemd / 后台进程 / 二进制 / 配置 / Docker）

```bash
# 彻底卸载：停止并移除 systemd 服务、后台守护进程、二进制、/etc/kuku-relay、/var/lib/kuku-relay、kuku-relay 用户及同名 Docker 容器/卷
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash

# 仅卸载程序与服务，保留配置文件与访问密钥（便于后续重装直接复用）
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash -s -- --keep-config

# 预览将要清理的项目而不做实际修改（--dry-run）；或追加 --purge 同步删除本地 Docker 镜像
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/uninstall.sh | sudo bash -s -- --dry-run

# 也可通过 install.sh --uninstall 触发同等清理
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/install.sh | sudo bash -s -- --uninstall
```

### 2. Docker / Docker Compose 卸载

```bash
# 一键卸载 Docker 容器与命名数据卷 kuku-relay-state（追加 --keep-data 保留数据卷，追加 --purge-image 清理镜像）
curl -fsSL https://raw.githubusercontent.com/DigDrp/kuku-relay/private-edition/scripts/docker-start.sh | bash -s -- --uninstall

# 或使用 Docker Compose / 原生 Docker 命令卸载
docker compose down -v
# 或：docker rm -f kuku-relay && docker volume rm kuku-relay-state
```

### 3. 手动分步卸载（systemd 部署）

```bash
sudo systemctl disable --now kuku-relay.service
sudo rm -f /etc/systemd/system/kuku-relay.service
sudo systemctl daemon-reload
sudo rm -rf /opt/kuku-relay /usr/local/bin/kuku-relay /usr/local/bin/kuku-relay.prev /etc/kuku-relay /var/lib/kuku-relay
sudo userdel kuku-relay 2>/dev/null || true
```

---

## 命令行参数与环境变量

| 参数 / 环境变量 | 说明 | 默认值 |
|---|---|---|
| `--port`, `-p` / `RELAY_PORT` | TCP 与 UDP 监听端口 | 随机空闲端口（`10000–50000`） |
| `--public-port` / `RELAY_PUBLIC_PORT` | 启动信息中显示的公网 NAT 映射端口 | 与 `--port` 相同 |
| `--bind <HOST:PORT>` | 显式指定监听地址 | `0.0.0.0:<port>` |
| `--key`, `-k` / `KUKU_RELAY_KEY` | 私有自建模式共享访问密钥（`8..=256` 字符） | 自动生成 `kuku_<32位十六进制>` |
| `--self-hosted` / `RELAY_MODE=self-hosted` | 强制以纯私有自建模式运行（严格忽略已保存的贡献状态文件及 `OFFICIAL_NODE_*` 环境变量） | 未配置贡献凭证时默认启用 |
| `--public-ip` / `RELAY_PUBLIC_IP` | 启动信息中显示的公网 IP 或域名；跨公网使用时请手动设置 | 本机网卡地址（不查询第三方服务） |
| `--pubkey` / `KUKU_RELAY_PUBKEY` | 可选 64 位十六进制 Ed25519 公钥指纹 | 未设置 |
| `--max-sessions` / `RELAY_MAX_SESSIONS` | 可选最大并发会话上限（`0` 表示无限制） | `0`（无限制） |
| `--tls-cert-dir` / `RELAY_TLS_CERT_DIR` | 可选 TLS 证书目录（自动识别 `fullchain.pem+privkey.pem` / `cert.pem+key.pem` / `tls.crt+tls.key` 等，每 30 秒零中断热更新） | 未设置 |
| `--tls-cert` / `RELAY_TLS_CERT` | 可选 TLS 证书 PEM 文件路径（需与 `--tls-key` 成对使用，支持 30 秒热更新） | 未设置 |
| `--tls-key` / `RELAY_TLS_KEY` | 可选 TLS 私钥 PEM 文件路径（需与 `--tls-cert` 成对使用） | 未设置 |
| `--trust-proxy` / `RELAY_TRUST_PROXY` | 是否信任本机/内网反代传入的 `X-Forwarded-For` | `false` |
| `--keygen` | 生成一对 Ed25519 密钥 JSON 并退出 | — |
| `--version`, `-V` | 打印版本号并退出 | — |

---

## 从源码编译与测试

```bash
git clone https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
cargo build --release --locked
cargo test --locked
```

## 社区致谢

感谢 **[LINUX DO](https://linux.do/)** 。

## 开源许可

[MIT](./LICENSE)
