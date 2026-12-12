<p align="center">
  <img src="assets/nyxguard-cover-panoramic.webp" alt="NyxGuard Manager — reverse proxy, application security and visibility" width="1000" />
</p>

# NyxGuard Manager

**Self-Hosted Security & Reverse Proxy Platform**

Manage TLS, reverse proxy routes and application security policies on your own Linux host. NyxGuard Manager gives self-hosters and infrastructure operators a single place to configure traffic controls, investigate events, manage access and reach private services over optional WireGuard tunnels.

[Install](#installation) · [Upgrade](#update-in-place) · [Release notes](release-source/6.0.0/RELEASE-NOTES.md) · [Monitoring](docs/monitoring.md) · [Product site](https://nyxcloud.ro/nyxguard/)

## Major Release 6.0.0

| Component | Current release |
| --- | --- |
| NyxGuard Manager | **6.0.0** |
| VPN Agent | **5.0.2**, hardened image `5.0.2-hardened.1` |
| MariaDB | **Patched 10.11.20**, database schema **51** |
| Grafana integration | **Dashboard 2.0.0** |

6.0.0 redesigns the application shell and Dashboard, expands account security and delegated permissions, improves policy activation and recovery, and moves Docker observation to a scoped host service. The supported updater migrates existing Manager 5.0.0–5.0.17 installations in place. [Full changelog](CHANGELOG.md)

## Capabilities

| Area | Capabilities |
| --- | --- |
| Proxy and TLS | HTTP/HTTPS proxy hosts, Custom Locations, upstream routing, Let's Encrypt and custom certificates, access lists and per-application policies |
| Protection | WAF, SQL Shield, DDoS Protection, Bot Defence, GlobalGate, GeoIP controls, Traffic Rules and IP Intelligence |
| Visibility | Dashboard, host and container resources, traffic reports, Threat Activity, Event Center, alert integrations and retained history |
| Identity & Access | Local accounts, TOTP, WebAuthn, recovery, session controls, delegated permissions, Access Policies, and supported Authentik OIDC |
| Networking | Optional multi-site WireGuard client with isolated interfaces, routes, connectivity checks and reconnect handling |
| Operations | Optional Prometheus and Grafana, encrypted configuration export/import, verified pre-upgrade backups and host-managed updates |
| Administration | Six UI languages and persistent language preferences, optional licensing and Professional Support diagnostics |

Manager runs OpenResty/NGINX and the administration service. MariaDB persists configuration and history. The optional VPN Agent handles privileged tunnel operations. The Manager uses a scoped host broker for Docker observation and selected maintenance. [Application lifecycle](docs/application-lifecycle.md)

## Dashboard preview

![Dashboard traffic and security chart with three geographic groups](assets/traffic-geography-6.0.0.png)

The Dashboard groups retained observations by geography for the selected chart interval. This preview uses synthetic traffic.

## System requirements

| Sizing guide | vCPU | RAM | SSD |
| --- | ---: | ---: | ---: |
| Small starting point | 1 | 1 GB | 10 GB |
| Recommended starting point | 2 | 2 GB | 20 GB |
| Larger deployment starting point | 4+ | 4+ GB | 40+ GB |

These are operational starting estimates for the host, including Linux and Docker. Scale for traffic, retained logs, enabled protections, database growth, image pulls and verified recovery backups. Plan Prometheus and Grafana storage separately. No maximum capacity is inferred from fixture measurements.

Use an amd64 Ubuntu or Debian system with `apt-get`, systemd, Docker Engine and Compose v2. The installer can provision missing prerequisites. Current host families include Ubuntu 22.04/24.04/26.04 LTS and Debian 12/13. Ubuntu 25.x is historical. Check [OS compatibility and validation scope](docs/installation.md#supported-operating-systems).

## Installation

On a fresh supported host, install `curl` and trusted CA certificates if needed. Review the [installer](install.sh) before running it.

Root shell:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/install.sh | bash
```

With sudo:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/install.sh | sudo bash
```

The installer selects the latest stable GitHub release. Allow HTTPS egress to GitHub, Docker Hub and the required OS repositories. The default inbound ports are TCP 80/443 for proxies and TCP 8443 for the administration interface. Limit administrative reachability to a trusted network. VPN requires usable `/dev/net/tun` and a reachable WireGuard peer. [Install and initialize the administrator](docs/installation.md) · [VPN guide](docs/vpn-client.md)

## Update in place

For supported installations from **5.0.0 through 5.0.17**, review the [6.0.0 upgrade procedure](docs/upgrade-6.0.0.md). Schedule downtime, take an independent backup and confirm capacity for new images, the cold backup and verification copies.

Root shell:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

With sudo:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | sudo bash
```

Confirm Manager 6.0.0 at the prompt. The updater validates the starting schema and configuration, verifies a cold backup, selects the release components and checks recovery before completing the upgrade. Prepare to sign in again after credential migration. Validate proxy routes, TLS, monitoring and any configured VPN afterward.

## Docker deployment

Use the [installer](docs/installation.md) for standard host provisioning, automatic recovery and the scoped observation service. The [Compose reference](docker-compose.yml) lists the exact component pins for operators managing the host integration themselves.

## Licensing and support

Core proxy and security operations remain available independently of optional Professional Support. Optional entitlements are verified using the installation's persistent encrypted vault. Review and redact diagnostic exports before sharing them.

[License terms](LICENSE.md) · [GitHub issues](https://github.com/NyxCloudRO/NyxGuardManager/issues) · [Professional Support](https://nyxcloud.ro/nyxguard/support.html) · [Publication policy](docs/publication-policy.md)
