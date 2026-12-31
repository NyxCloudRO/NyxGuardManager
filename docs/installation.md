# Installation and operating system compatibility

NyxGuard Manager is free-to-use, proprietary, closed-source software. Personal, HomeLab, commercial and enterprise installations are permitted. Professional Support is optional. [License](../LICENSE.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

NyxGuard Manager **6.0.8** uses patched MariaDB **10.11.20**, schema **51**, and optional compatible VPN Agent **5.0.2**. Existing users should follow the [6.0.8 upgrade procedure](upgrade-6.0.8.md).

After setup, open **Settings → Update Manager** to check the installed version and host service. Read [Update Manager](update-manager.md) before scheduling the next upgrade.

## Supported operating systems

The official 6.0.8 image set is Linux amd64. Use systemd, Docker Engine and Compose v2 on a maintained Ubuntu or Debian release.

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

Open the administration URL printed by the installer. Generate a short-lived setup authorization code on the host:

```bash
docker exec -u 0 -w /app nyxguard-manager node scripts/auth-console.mjs setup-token --format text
```

On a custom installation, substitute its Manager container name. If your account uses sudo, prefix the command with `sudo`. Enter the printed `bootstrap` value in **Setup authorization code**. The code expires after 30 minutes and works once. Run the same command for a replacement. Keep the code in your private terminal.

Enter only the complete authorization code printed on its own line. The code expires after 30 minutes and works once. Generate a replacement with the same command. Existing automation can use `setup-token --format json` or the original command without a format option.

Create the first administrator and choose an authentication method. Select **Skip for now** if your installation permits MFA deferral. In that case, account recovery codes become available after you enroll a method from **My Account → Password & Security**. The installation emergency code still requires acknowledgment and offline storage. Install with `NYXGUARD_SETUP_REQUIRE_MFA=1` to require a verified MFA method during first setup. Use trusted HTTPS and a configured relying-party origin for WebAuthn.

Choose **Go to sign-in** after the setup confirmation. Refreshing the page in the same browser resumes the acknowledged steps while the setup session is valid. The browser only shows recovery material when issued. If you lose the session or its authorization expires, generate a fresh code on the host and start again. See [installation emergency recovery](advanced-recovery.md) for console-authorized recovery after setup.

The installer verifies the MariaDB executable in a temporary container without a network interface. MariaDB can report a missing MAC during that version probe because it cannot calculate its network-derived server UID there. The probe verifies the binary version and the installer separately checks the running database; licensing and persisted data use their existing storage.

## Optional VPN

Allow usable `/dev/net/tun` and connectivity to the remote WireGuard peer. Restricted guests can run Manager and MariaDB without VPN. Toggle the installer behavior with `NYXGUARD_VPN=off` or `NYXGUARD_VPN=required` when invoking a downloaded installer. The default `auto` enables VPN when TUN is usable.

[VPN activation guide](vpn-client.md#host-tun-prerequisite) · [System sizing](../README.md#system-requirements)
