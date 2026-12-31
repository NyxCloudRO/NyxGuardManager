<p align="center">
  <img src="assets/nyxguard-cover-panoramic.webp" alt="NyxGuard Manager — reverse proxy, application security and visibility" width="1000" />
</p>

# NyxGuard Manager

**Self-Hosted Security & Reverse Proxy Platform**

Manage TLS, reverse proxy routes and application security policies on your own Linux host. NyxGuard Manager gives self-hosters and infrastructure operators a single place to configure traffic controls, investigate events, manage access and reach private services over optional WireGuard tunnels.

<p align="center">
  <a href="https://github.com/NyxCloudRO/NyxGuardManager/releases/latest"><img alt="Stable release" src="https://img.shields.io/badge/Stable%20release-6.0.8-286981?style=flat-square"></a>
  <a href="https://hub.docker.com/r/nyxmael/nyxguardmanager"><img alt="Docker pulls" src="https://img.shields.io/docker/pulls/nyxmael/nyxguardmanager?style=flat-square&amp;logo=docker&amp;label=Docker%20pulls"></a>
  <a href="#system-requirements"><img alt="Linux amd64" src="https://img.shields.io/badge/Linux-amd64-286981?style=flat-square&amp;logo=linux&amp;logoColor=white"></a>
  <a href="docs/installation.md#supported-operating-systems"><img alt="Ubuntu and Debian" src="https://img.shields.io/badge/Hosts-Ubuntu%20%7C%20Debian-286981?style=flat-square"></a>
  <a href="LICENSE.md"><img alt="License – Proprietary, free to use" src="https://img.shields.io/badge/License-Proprietary%20%C2%B7%20Free%20to%20use-286981?style=flat-square"></a>
</p>

<p align="center">
  <a href="#installation">Install</a> ·
  <a href="#update-in-place">Upgrade</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="docs/monitoring.md">Monitoring</a> ·
  <a href="https://nyxcloud.ro/nyxguard/">Product site</a>
</p>

## NyxGuard Manager 6.0.8

<table>
  <thead>
    <tr>
      <th width="25%" align="left">Component</th>
      <th width="75%" align="left">Current release</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td width="240" align="left">NyxGuard Manager</td>
      <td width="720" align="left"><strong>6.0.8</strong></td>
    </tr>
    <tr>
      <td width="240" align="left">VPN Agent</td>
      <td width="720" align="left"><strong>5.0.2</strong>, hardened image <code>5.0.2-hardened.1</code></td>
    </tr>
    <tr>
      <td width="240" align="left">MariaDB</td>
      <td width="720" align="left"><strong>Patched 10.11.20</strong>, database schema <strong>51</strong></td>
    </tr>
    <tr>
      <td width="240" align="left">Grafana integration</td>
      <td width="720" align="left"><strong>Dashboard 3.0.0</strong></td>
    </tr>
  </tbody>
</table>

Follow [upgrade progress and recovery](docs/update-manager.md), see recent country observations alongside threat evidence and review cleanup results without losing your place. Sign-in fields, dialogs and sidebar lettering have also been refined. [Official release](https://github.com/NyxCloudRO/NyxGuardManager/releases/tag/6.0.8) · [Full changelog](CHANGELOG.md)

## Capabilities

<table>
  <thead>
    <tr>
      <th width="25%" align="left">Area</th>
      <th width="75%" align="left">Capabilities</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td width="240" align="left">Proxy and TLS</td>
      <td width="720" align="left">HTTP/HTTPS proxy hosts, Custom Locations, upstream routing, Let's Encrypt and custom certificates, access lists and per-application policies</td>
    </tr>
    <tr>
      <td width="240" align="left">Protection</td>
      <td width="720" align="left">WAF, SQL Shield, DDoS Protection, Bot Defence, GlobalGate, GeoIP controls, Traffic Rules and IP Intelligence</td>
    </tr>
    <tr>
      <td width="240" align="left">Visibility</td>
      <td width="720" align="left">Dashboard, host and container resources, traffic reports, Threat Activity, Event Center, alert integrations and retained history</td>
    </tr>
    <tr>
      <td width="240" align="left">Identity &amp; Access</td>
      <td width="720" align="left">Local accounts, TOTP, WebAuthn, recovery, session controls, delegated permissions, Access Policies, and supported Authentik OIDC</td>
    </tr>
    <tr>
      <td width="240" align="left">Networking</td>
      <td width="720" align="left">Optional multi-site WireGuard client with isolated interfaces, routes, connectivity checks and reconnect handling</td>
    </tr>
    <tr>
      <td width="240" align="left">Operations</td>
      <td width="720" align="left">Optional Prometheus and Grafana, encrypted configuration export/import, verified pre-upgrade backups and host-managed updates</td>
    </tr>
    <tr>
      <td width="240" align="left">Administration</td>
      <td width="720" align="left">Six UI languages and persistent language preferences, optional licensing and Professional Support diagnostics</td>
    </tr>
  </tbody>
</table>

Manager runs OpenResty/NGINX and the administration service. MariaDB persists configuration and history. The optional VPN Agent handles privileged tunnel operations. The Manager uses a scoped host broker for Docker observation and selected maintenance. [Application lifecycle](docs/application-lifecycle.md)

## System requirements

<table>
  <thead>
    <tr>
      <th width="25%" align="center">Resource</th>
      <th width="25%" align="center">Small deployment</th>
      <th width="25%" align="center">Recommended</th>
      <th width="25%" align="center">Larger deployment</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td width="240" align="center">CPU</td>
      <td width="240" align="center">1 vCPU</td>
      <td width="240" align="center">2 vCPU</td>
      <td width="240" align="center">4+ vCPU</td>
    </tr>
    <tr>
      <td width="240" align="center">RAM</td>
      <td width="240" align="center">1 GB</td>
      <td width="240" align="center">2 GB</td>
      <td width="240" align="center">4+ GB</td>
    </tr>
    <tr>
      <td width="240" align="center">Storage</td>
      <td width="240" align="center">10 GB SSD</td>
      <td width="240" align="center">20 GB SSD</td>
      <td width="240" align="center">40+ GB SSD</td>
    </tr>
  </tbody>
</table>

These are operational starting estimates for the host, including Linux and Docker. Scale for traffic, retained logs, enabled protections, database growth, image pulls and verified recovery backups. Plan Prometheus and Grafana storage separately. No maximum capacity is inferred from fixture measurements.

Use an amd64 Ubuntu or Debian system with `apt-get`, systemd, Docker Engine and Compose v2. The installer can provision missing prerequisites. Supported hosts include Ubuntu 22.04, 24.04 and 26.04 LTS and Debian 12 or 13. Check [OS compatibility and validation scope](docs/installation.md#supported-operating-systems).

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

The installer selects the latest stable GitHub release. Allow HTTPS egress to GitHub, Docker Hub and the required OS repositories. The default inbound ports are TCP 80/443 for proxies and TCP 8443 for the administration interface. Limit administrative reachability to a trusted network. VPN requires usable `/dev/net/tun` and a reachable WireGuard peer.

### First administrator setup

Open the HTTPS address printed by the installer. Generate a setup authorization code using the host command shown in the installer output. Enter it in the browser, create your administrator, choose an authentication method or defer it if policy permits, and save the installation emergency code. Save account recovery codes if you enrolled an authentication method. The code is valid for 30 minutes and works once.

[Install and initialize the administrator](docs/installation.md#initialize-the-administrator) · [VPN guide](docs/vpn-client.md)

## Update in place

For **6.0.7**, **6.0.6**, **6.0.5**, **6.0.4**, **6.0.3**, **6.0.2**, **6.0.1**, **6.0.0** and supported **5.0.0 through 5.0.17** installations, review the [6.0.8 upgrade procedure](docs/upgrade-6.0.8.md). Schedule downtime, take an independent backup and confirm capacity for new images, the cold backup and verification copies.

On 6.0.6 or 6.0.7 with the host service available, sign in as an administrator and open **Settings → Update Manager**. Review the 6.0.8 offer, select **Install Update** and confirm when ready for downtime. Earlier installations and hosts without the service can use the host updater below.

**The new progress and maintenance experience starts with upgrades initiated after 6.0.8 is installed.** The 6.0.7 web updater still runs the first upgrade to 6.0.8. Expect management access and proxy traffic to be interrupted. Keep host console access available.

Root shell:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

With sudo:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | sudo bash
```

Download a fresh updater from main and confirm Manager 6.0.8 at the prompt. The updater validates the starting schema and configuration, verifies a cold backup, selects pinned release components, and preserves the existing volumes. Prepare to sign in again after credential migration. Validate proxy routes, TLS, monitoring and any configured VPN afterward.

For installations staying on 6.0.0, use the [explicit guarded 6.0.0 refresh](docs/upgrade-6.0.0.md#refresh-an-earlier-600-installation).

### Post-upgrade security setup

Sign in with your existing account and open **My Account → Password & Security → Post-upgrade security setup**. The guide shows currently enrolled methods and recovery code status. It offers TOTP and WebAuthn where supported. Administrators can use the protected host console to configure installation emergency recovery. You can return to optional steps later.

[Account security after upgrading](docs/upgrade-6.0.8.md#review-account-security) · [Recovery procedures](docs/advanced-recovery.md)

## Docker deployment

Use the [installer](docs/installation.md) for standard host provisioning, automatic recovery and the scoped observation service. The [Compose reference](docker-compose.yml) lists the exact component pins for operators managing the host integration themselves.

## Monitoring and VPN

Connect the optional Prometheus integration using a scoped scrape token and import Grafana Dashboard 3.0.0. To reach private services over WireGuard, enable the optional VPN Agent on a host with usable TUN.

[Monitoring guide](docs/monitoring.md) · [VPN host requirements and setup](docs/vpn-client.md)

## Licensing and support

NyxGuard Manager is free-to-use, proprietary, closed-source software for personal, HomeLab, educational, nonprofit, commercial and enterprise use. Production and customer-facing deployments are permitted under the agreement. Unauthorized redistribution of the proprietary software is prohibited. Professional Support is optional, and independently licensed components retain their own terms.

[Proprietary license agreement](LICENSE.md) · [Third-party notices](THIRD_PARTY_NOTICES.md) · [GitHub issues](https://github.com/NyxCloudRO/NyxGuardManager/issues) · [Professional Support](https://nyxcloud.ro/nyxguard/support.html) · [Publication policy](docs/publication-policy.md)
