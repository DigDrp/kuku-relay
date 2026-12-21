# KuKu Relay Private Edition

This branch builds the customer-owned, self-hosted relay only. Private Edition is the default Cargo feature.

## Build

```bash
cargo build --release --locked
cargo test --release --locked
```

The default feature set includes `private-edition`. The daemon is pinned to Private Self-Hosted Mode:
- ignores stale contributed-mode state files and `OFFICIAL_NODE_*` credentials;
- rejects `--enroll-token`, `KUKU_ENROLL_TOKEN`, and `KUKU_ENROLLMENT_TOKEN`;
- rejects attempts to enable `RELAY_AUTO_UPDATE` or `--auto-update`;
- never starts contributed-mode cloud heartbeat or update workers;
- requires the normal shared Access Key in self-hosted mode.

Do not build with `--no-default-features` for a production Private Edition deployment.

## Install from this fork

The installer and Docker launcher on this branch default to `DigDrp/kuku-relay`, not the upstream `kukuvm/kuku-relay`. They do not use the upstream `downloads.kukuvm.com` mirror. A manually configured `KUKU_RELAY_MIRROR` is treated as an administrator-supplied source.

For an offline or controlled build, clone this repository and install with `--build-from-source`; this uses the default Private Edition Cargo feature.

## Security

The relay remains a blind ciphertext forwarder. Keep the Access Key secret, use WSS/TLS outside trusted LANs, pin the relay public-key fingerprint where supported, and preserve endpoint E2EE and host/controller authorization. A device ID or room code is a locator, not authorization.

## Validation still required

Run `cargo test --release --locked` and a network-capture test after building on the target host. Confirm the daemon has no outbound connections to KuKu Cloud/control-plane domains and no updater traffic. This branch does not alter or automatically replace an already-running service.

## Network privacy verification

The installer does not query third-party public-IP discovery services. It derives a local interface address where available; operators behind NAT must explicitly configure the advertised public address with `--public-ip` or `RELAY_PUBLIC_IP`. Private Edition CI rejects reintroduction of the known third-party discovery endpoints.
