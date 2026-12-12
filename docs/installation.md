# Installation and operating system compatibility

NyxGuard Manager **6.0.0** uses patched MariaDB **10.11.20**, schema **51**, and optional compatible VPN Agent **5.0.2**. Existing users should follow the [6.0.0 upgrade procedure](upgrade-6.0.0.md).

## Supported operating systems

The official 6.0.0 image set is Linux amd64. Use systemd, Docker Engine and Compose v2 on a maintained Ubuntu or Debian release.

| Distribution | Support and validation |
| --- | --- |
| Ubuntu 22.04 LTS | Supported. Earlier NyxGuard installations established the distribution-family baseline. |
| Ubuntu 24.04 LTS | Supported. A 24.04.5 host ran the 6.0.0 operational qualification. Version 5.0.12 also passed native fresh-install and VPN checks on this host family. |
| Ubuntu 26.04 LTS | Supported. Version 5.0.4 was verified on 26.04.1 for installer, startup/reboot and VPN operation. |
| Debian 12 | Supported under Debian's current lifecycle. Earlier releases verified installation and prerequisite resolution. |
| Debian 13 | Supported. Earlier releases established working installs and a controlled historical update and rollback on this family. |
| Ubuntu 25.04 and 25.10 | Historical releases. Both reached the end of their standard maintenance period in 2026. Move to a maintained release. |

See the distribution-maintained [Ubuntu release cycle](https://ubuntu.com/about/release-cycle) and [Debian release information](https://www.debian.org/releases/) for current maintenance coverage. Qualification on one release family or environment covers the recorded checks. Historical details are linked in [5.0.7 validation](validation-5.0.7.md), [5.0.9 validation](validation-5.0.9.md) and [5.0.4 release notes](../release-source/5.0.4/RELEASE-NOTES.md#ubuntu-2604-lts).

## Install

On a fresh system, install `ca-certificates` and `curl` if needed. Review the [installer](../install.sh), then use the [root or sudo command](../README.md#installation). The installer prepares Docker/Compose and the scoped observation service. It refuses to overwrite an existing application volume or vault key.

The default proxy listener ports are TCP 80/443, while HTTPS administration uses TCP 8443. Keep the administration surface on a trusted network. Let's Encrypt HTTP-01 requires inbound TCP 80. DNS challenges require credentials for a supported DNS provider. Preserve CA verification when administering a deployed TLS endpoint.

Use the [Compose reference](../docker-compose.yml) to inspect the exact images. Standard host provisioning through the installer also creates the protected vault key, maintenance socket directory and host service.

## Initialize the administrator

Open the administration URL printed by the installer. Generate a short-lived first-run token on the host:

```bash
docker exec -u 0 -w /app nyxguard-manager node scripts/auth-console.mjs setup-token
```

For custom installations, substitute their Manager container name. Enter the token in the browser's setup screen, set an administrator identity and password, and finish the security setup. Store the generated recovery material offline and sign in.

## Optional VPN

Allow usable `/dev/net/tun` and connectivity to the remote WireGuard peer. Restricted guests can run Manager and MariaDB without VPN. Toggle the installer behavior with `NYXGUARD_VPN=off` or `NYXGUARD_VPN=required` when invoking a downloaded installer. The default `auto` enables VPN when TUN is usable.

[VPN activation guide](vpn-client.md#host-tun-prerequisite) · [System sizing](../README.md#system-requirements)
