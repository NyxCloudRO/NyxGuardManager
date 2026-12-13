# Upgrade to NyxGuard Manager 6.0.0

The host updater accepts published Manager **5.0.0–5.0.17** installations with the matching starting schema. It upgrades to Manager 6.0.0, patched MariaDB 10.11.20 and schema 51. Existing VPN installations use Agent 5.0.2 with the hardened image. Use the historical runbook appropriate to an older installation before attempting this upgrade.

NyxGuard Manager remains free to use in commercial and production environments. Professional Support is optional. [License](../LICENSE.md) · [Third-party notices](../THIRD_PARTY_NOTICES.md)

## Before the maintenance window

1. Confirm that Manager, MariaDB and any enabled VPN Agent are healthy. Identify the Compose installation directory and any local overrides. Use a maintenance window with host console access.
2. Take an independent restorable backup. Include the installation files, named volumes and persistent bind mounts, TLS material, the licensing vault key and any VPN state. Back up external monitoring configuration separately. Keep the independent backup off the installation host.
3. Allow space for the new images, cold backups, verification extraction and recovery. Remove previous backup artifacts only through the supported storage management procedure after confirming they are no longer needed.
4. Review custom database mounts and credentials, trusted proxy settings and automation that assumes direct Docker socket access in Manager. An unsupported database mount or incompatible schema requires review before proceeding. The updater accepts the reviewed root-owned, read-only NGINX startup wrapper at `.maintenance/startup/nginx-run` within the installation directory. Unknown wrapper contents or mount paths require compatibility review. Preserve the existing wrapper and original Compose files for that review.

## Run the supported host updater

Use a terminal attached to the installation host. Run the following in a root shell, or use `sudo bash` on the right side of the pipe.

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

Download a fresh copy from GitHub main on every retry. The immutable release downloads record the original publication. The command above gets the current updater. The original 5.0.17 Settings update workflow directs operators to this command for host-managed updates. Confirm the discovered starting version and target **6.0.0** at the prompt. The corrected official release uses GitHub tag [`6.0.0`](https://github.com/NyxCloudRO/NyxGuardManager/releases/tag/6.0.0). If an earlier release is reported, check the [stable GitHub release](https://github.com/NyxCloudRO/NyxGuardManager/releases/latest) before proceeding. The updater checks component digests and verifies the cold backup before changing the Compose stack.

The update temporarily pauses the application and database for the backup, applies the Schema 51 migrations and preserves the existing named volumes. Existing proxy settings, TLS keys, licensing keys and VPN configuration carry forward. The updater verifies the legacy authentication transition, including removal of unfinished authenticator enrollment and preservation of existing passwords and recovery-key metadata. Existing sessions can require reauthentication.

## Verify the upgraded installation

```bash
docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'
docker exec nyxguard-manager nginx -t
docker exec nyxguard-manager node -p "require('/app/package.json').version"
docker inspect -f '{{.Image}}' nyxguard-manager
```

The corrected Manager identity is `sha256:9938a285615659d09b72e0d17f4e02ae92d9d74978d0f701c64a35df8b11ef76`. Adjust the container name for a custom installation. Verify the three component identities against the [Compose references](../docker-compose.yml), confirm readiness, and sign in to confirm Dashboard and Proxy Hosts. Check representative TLS routes and protected paths with existing credentials. If configured, check monitoring scrapes and WireGuard handshake and permitted-destination connectivity.

## Review account security

Sign in with your existing account. Open **My Account → Password & Security → Post-upgrade security setup**. The guide shows your enrolled authentication methods and the number of active account recovery codes. TOTP remains available. WebAuthn requires the configured hostname and trusted HTTPS.

Add a method through the existing account security workflow if desired. Activating a new method may ask you to sign in again before you continue. Keep active methods and saved recovery codes. When generating replacements, copy or download the new set and acknowledge that you saved it. Activating the new set invalidates the previous codes.

Administrators can see the installation emergency recovery status. To configure it, follow the wizard's local-console instructions and keep the code offline. Standard Users can use the same account security workflow for their own factors and account recovery codes. The guide is available again in **My Account** if you defer optional steps.

## Recover if validation fails

Retain the updater's root-only diagnostic and backup paths. A failure during or after replacement invokes verified recovery when possible. Keep the backup archives, volume names and image references intact. The saved updater supports recovering an interrupted transaction. [Advanced recovery](advanced-recovery.md) explains how to restore a verified pre-upgrade backup and the resulting loss of writes made after that point.

## Refresh an earlier 6.0.0 installation

The ordinary host updater also refreshes recognized previous 6.0.0 Manager images. It identifies the installed artifact by image digest and returns without stopping services when the exact corrected image is installed. Download a fresh copy from GitHub main. The explicit refresh option is available for operators who want to restrict the operation to Manager 6.0.0.

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh -o /tmp/nyxguard-update.sh
bash /tmp/nyxguard-update.sh --refresh-6.0.0
```

For an ordinary user, prefix the second command with `sudo`.

The refresh checks the installed and corrected Manager image identities and the complete Schema 51 ledger. It verifies a cold backup, preserves volumes, and restores the original installation if application of the corrected image fails. Active services experience the normal maintenance-window downtime.
