# NyxGuard Manager 6.0.0

NyxGuard Manager 6.0.0 is a major release of the Self-Hosted Security & Reverse Proxy Platform.

- Guided first administrator setup using a one-time host-issued code, with separate account recovery and emergency recovery paths.
- Redesigned Dashboard, navigation, reports and configuration workflows. Custom Locations dialogs now fit their content, and Dashboard country indicators follow the selected chart window.
- Expanded account security with TOTP, WebAuthn, recovery and session controls. Delegated permissions, Access Policy handling and configuration activation have tighter boundaries.
- Manager now uses a scoped host service for Docker observation and storage maintenance. Release packages include hardened runtime dependencies and retain optional multi-site WireGuard.
- Grafana Dashboard 2.0.0 accompanies the optional Prometheus integration. Historic traffic views reflect retained observations and source coverage.
- The previous theme selector has been retired. Language preferences remain available.

The compatible VPN Agent is 5.0.2 in image `5.0.2-hardened.1`. The database is the patched MariaDB 10.11.20 build with application schema 51.

The updater recognizes both reviewed versions of the legacy read-only NGINX startup wrapper and preserves rollback state. Plan maintenance downtime for the supported upgrade from Manager 5.0.0 through 5.0.17. The host updater checks the installed schema and topology, verifies a cold backup, and migrates the retained data. Afterward, sign in again and check your proxy routes, certificates, monitoring and VPN. Read the recovery instructions before upgrading.

[Complete changelog](../../CHANGELOG.md) · [Installation](../../docs/installation.md) · [Upgrade](../../docs/upgrade-6.0.0.md) · [Monitoring](../../docs/monitoring.md) · [License](../../LICENSE.md)
