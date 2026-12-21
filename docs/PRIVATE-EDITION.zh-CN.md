# KuKu Relay Private Edition 私有版部署说明

本分支 `private-edition` 仅用于私有自建中继，不支持社区贡献节点池、云端注册或后台自动更新。

## 默认构建策略

- `Cargo.toml` 默认启用 `private-edition`。
- 启动时固定进入 Private Self-Hosted Mode。
- 拒绝 `--enroll-token`、`KUKU_ENROLL_TOKEN` 和 `KUKU_ENROLLMENT_TOKEN`。
- 忽略旧版本遗留的社区节点状态文件和 `OFFICIAL_NODE_*` 环境变量。
- 自动更新强制关闭；尝试通过命令行或环境变量开启会报错。
- 所有连接仍要求共享 Access Key；Relay 只转发端到端加密后的数据。

## 从源码安装（systemd）

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
sudo bash scripts/install.sh --build-from-source --port 17690 --systemd
```

默认只读取本机网卡地址，不调用第三方公网 IP 查询服务。需要让远端设备连接时，请显式指定公网 IP 或域名：

```bash
sudo bash scripts/install.sh --build-from-source --port 17690 --public-ip relay.example.com --systemd
```

安装脚本会生成随机 Access Key，并输出私有 Relay 的导入码。请妥善保存访问密钥；不要把密钥放进公开文档、截图或命令历史。

## Docker Compose

```bash
git clone --branch private-edition https://github.com/DigDrp/kuku-relay.git
cd kuku-relay
export KUKU_RELAY_KEY="$(openssl rand -hex 32)"
docker compose up -d --build
```

需要公网地址时，在启动 Compose 前设置 `RELAY_PUBLIC_IP`。Compose 会从当前分支的 Dockerfile 本地构建，不依赖尚未发布的 GHCR 镜像。

## 网络与安全

放行监听端口的 TCP 与 UDP。Relay 必须部署在可信网络或启用 WSS/TLS；Access Key 应使用强随机值。客户端仍需完成 E2EE 握手、主机身份校验和主机侧授权。设备 ID/房间 ID 只是定位信息，不构成授权。

## 当前验收状态

本分支已加入私有模式单元测试和 shell 语法 CI 检查，但只有在 GitHub Actions 成功完成并进行真实网络抓包后，才能标记为生产就绪。请验证封锁官方 KuKu 域名后，Relay 不再产生任何官方控制面、心跳或更新请求。
