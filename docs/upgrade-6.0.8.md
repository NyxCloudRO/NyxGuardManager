# Upgrade to NyxGuard Manager 6.0.8

The host updater accepts published Manager **5.0.0–5.0.17, 6.0.0, 6.0.1, 6.0.2, 6.0.3, 6.0.4, 6.0.5, 6.0.6 and 6.0.7** installations with the matching starting schema. It upgrades to Manager 6.0.8, patched MariaDB 10.11.20 and schema 51. Existing VPN installations use Agent 5.0.2 with the hardened image. Use the historical runbook appropriate to an older installation before attempting this upgrade.

NyxGuard Manager remains free to use in commercial and production environments. Professional Support is optional. [License](../LICENSE.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

## Before the maintenance window

1. Confirm that Manager, MariaDB and any enabled VPN Agent are healthy. Identify the Compose installation directory and any local overrides. Use a maintenance window with host console access.
2. Take an independent restorable backup. Include the installation files, named volumes and persistent bind mounts, TLS material, the licensing vault key and any VPN state. Back up external monitoring configuration separately. Keep the independent backup off the installation host.
3. Allow space for the new images, cold backups, verification extraction and recovery. Remove previous backup artifacts only through the supported storage management procedure after confirming they are no longer needed.
4. Review custom database mounts and credentials, trusted proxy settings and automation that assumes direct Docker socket access in Manager. An unsupported database mount or incompatible schema requires review before proceeding. The updater accepts the reviewed root-owned, read-only NGINX startup wrapper at `.maintenance/startup/nginx-run` within the installation directory. Unknown wrapper contents or mount paths require compatibility review. Preserve the existing wrapper and original Compose files for that review.

## Choose an upgrade method

On 6.0.6 or 6.0.7 with the host service available, sign in as an administrator and open **Settings → Update Manager**. Review the 6.0.8 offer, select **Install Update** and confirm when ready for downtime. Earlier installations and hosts without the service can use the host updater below.

**The new progress and maintenance experience starts with upgrades initiated after 6.0.8 is installed.** The 6.0.7 web updater still runs the first upgrade to 6.0.8. Expect management access and proxy traffic to be interrupted. Keep host console access available.

## Run the supported host updater

Use a terminal attached to the installation host. Run the following in a root shell, or use `sudo bash` on the right side of the pipe.

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

Download a fresh copy from GitHub main on every retry. The immutable release downloads record the original publication. The command above gets the current updater. The original 5.0.17 Settings update workflow directs operators to this command for host-managed updates. Confirm the discovered starting version and target **6.0.8** at the prompt. The official release uses GitHub tag [`6.0.8`](https://github.com/NyxCloudRO/NyxGuardManager/releases/tag/6.0.8). If an earlier release is reported, check the [stable GitHub release](https://github.com/NyxCloudRO/NyxGuardManager/releases/latest) before proceeding. The updater checks component digests and verifies the cold backup before changing the Compose stack.

The update temporarily pauses the application and database for the backup, validates and, on earlier source versions, applies the Schema 51 migrations and preserves the existing named volumes. Existing proxy settings, TLS keys, licensing keys and VPN configuration carry forward. The updater verifies the legacy authentication transition, including removal of unfinished authenticator enrollment and preservation of existing passwords and recovery-key metadata. Existing sessions can require reauthentication.

## Verify the upgraded installation

```bash
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
docker exec nyxguard-manager nginx -t
docker exec nyxguard-manager node -p "require('/app/package.json').version"
docker inspect -f '{{.Image}}' nyxguard-manager
```

The Manager 6.0.8 image digest is `sha256:4f62d91a693e463e282105ab69cf52d73bc462d99d63a92c9fef8b71a10ad8f3`. Adjust the container name for a custom installation. Verify the three component identities against the [Compose references](../docker-compose.yml), confirm readiness, and sign in to confirm Dashboard and Proxy Hosts. Check representative TLS routes and protected paths with existing credentials. If configured, check monitoring scrapes and WireGuard handshake and permitted-destination connectivity.

## Review account security

Sign in with your existing account. Open **My Account → Password & Security → Post-upgrade security setup**. The guide shows your enrolled authentication methods and the number of active account recovery codes. TOTP remains available. WebAuthn requires the configured hostname and trusted HTTPS.

Add a method through the existing account security workflow if desired. Activating a new method may ask you to sign in again before you continue. Keep active methods and saved recovery codes. When generating replacements, copy or download the new set and acknowledge that you saved it. Activating the new set invalidates the previous codes.

Administrators can see the installation emergency recovery status. To configure it, follow the wizard's local-console instructions and keep the code offline. Standard Users can use the same account security workflow for their own factors and account recovery codes. The guide is available again in **My Account** if you defer optional steps.

## Recover if validation fails

Retain the updater's root-only diagnostic and backup paths. A failure during or after replacement invokes verified recovery when possible. Keep the backup archives, volume names and image references intact. The saved updater supports recovering an interrupted transaction. [Advanced recovery](advanced-recovery.md) explains how to restore a verified pre-upgrade backup and the resulting loss of writes made after that point.

## Update Manager on 6.0.6 and 6.0.7

The installation-specific host service checks for a newer official release. Verify that the offered version is 6.0.8.

For a supported newer stable 6.x release, sign in as an administrator with settings write permission within ten minutes of starting the update. In Settings → Update Manager, review the target, schedule downtime, select **Install Update** and confirm. Renewing a session does not reset the sign-in time. The host checks the tagged release manifest, registry digest and production image metadata. These checks depend on the official distribution channels.

The host takes a cold backup and starts the replacement services. Manager may briefly disconnect. Reopen Update Manager to check progress and recent results before retrying. Docker cleanup and upgrade operations cannot run concurrently. If recovery is pending, follow the host recovery instructions above.

See [Update Manager after installing 6.0.8](update-manager.md) for progress, browser reconnection, access limitations and recovery.

## VPN Agent recovery

- On hosts with VPN enabled, startup waits for Manager readiness within a bounded window. The startup helper checks that the VPN Agent shares the running Manager’s network namespace, even when both containers report healthy.
- An Agent already stopped at orderly service shutdown stays on hold at the next service start. After an abrupt power loss, the previous intent may be unknown.

### Before retrying an upgrade

- Installation and upgrade use the same startup helper. If a provisioned Agent is stopped, the updater pauses and explains how to inspect it. Once you confirm it should run, use `bash update.sh --resume-vpn-agent` with the 6.0.8 updater, then rerun the normal upgrade. Recovery can reactivate configured networking and does not install a missing Agent.
- Manager-only installations can continue without an Agent. Database schema 51, MariaDB 10.11.20 and VPN Agent 5.0.2-hardened.1 are unchanged.

Check the service journal, Manager health, TUN device and network policy first. Respect intentional stops. Use the installation systemd unit for whole-stack restarts. A direct Manager restart can leave the Agent in the previous network namespace. Set INSTALL_DIR for a nonstandard installation.
