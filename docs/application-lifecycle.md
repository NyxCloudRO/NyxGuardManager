# Application lifecycle

NyxGuard Manager 6.0.3 is a Docker Compose application for Linux amd64. The host installer and updater provide the supported provisioning, upgrade and recovery path.

## Provisioning

Use the [installation guide](installation.md). The Manager runs the proxy engine, API and administration interface. MariaDB persists configuration and history. The optional VPN Agent shares Manager networking and receives the permissions needed for WireGuard. Manager has a scoped observation and storage service on the host. Docker orchestration, package updates and recovery run on the host.

Keep the installer-generated Compose configuration, named volumes, database credentials and encrypted licensing vault intact. Back up the entire installation independently before making changes. Save external monitoring configuration separately.

## Normal upgrade

Follow the [6.0.3 upgrade guide](upgrade-6.0.3.md). The updater validates the starting version, schema, component identities, running configuration and required space. It confirms the target through the terminal and takes a verified cold backup. It preserves persistent mounts through changes to Manager, optional Agent and the appropriate database image. It confirms readiness, schema and configuration before accepting the release.

Recovery data and local diagnostics are root-only under the installation's `.upgrade` directory. Backups and archives can grow with the installation. Keep a separate backup with a tested recovery path.

## Failure and interruption

Before replacement, a failed update restarts the existing services after any backup interruption. After replacement starts, a failed update uses the retained cold backup and prior images to recover the prior installation. The updater reports failures even when recovery succeeds. The saved updater resolves any pending transaction before normal startup resumes.

If manual restoration is required, use [advanced recovery](advanced-recovery.md). Restoring the prior cold backup loses writes made after that recovery point.
