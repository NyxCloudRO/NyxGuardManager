# NyxGuard Manager 6.0.0 — Major Release

### Upgrade and distribution correction

The 6.0.0 Manager startup preserves retired crawler allowance records while keeping them outside active policy. The host updater reports aggregate persistent-data differences and retains verified rollback. The standard updater detects recognized earlier 6.0.0 builds by exact image identity and runs a guarded refresh. The Manager image includes NMPLA Version 1.1 and runtime attribution notices.

## Publication correction

Use the current [installer](../../install.sh) or [updater](../../update.sh) from GitHub main. The [distribution manifest](../../release-manifest.json) identifies the Docker Hub build. The immutable GitHub assets retain the original publication.

The updater now verifies the expected legacy authentication transition, including unfinished TOTP enrollment and existing recovery-key metadata. First administrator setup has copyable host commands, readable console output and permitted MFA deferral. Account recovery codes are available after MFA enrollment. The installation emergency code remains required during first setup.

NyxGuard Manager 6.0.0 is a major release of the Self-Hosted Security & Reverse Proxy Platform.

- Redesigned Dashboard, navigation, reports and configuration workflows. Custom Locations dialogs now fit their content, and Dashboard country indicators follow the selected chart window.
- Expanded account security with TOTP, passkeys, FIDO2 security keys, single-use account recovery codes and session controls. Delegated permissions, Access Policy handling and configuration activation have tighter boundaries.
- First administrator setup uses one guided page for local ownership authorization, identity, enrollment, account recovery and installation emergency recovery. The installer prints the HTTPS address and exact setup-code command.
- Existing users can review security from **My Account → Password & Security → Post-upgrade security setup** after signing in. The guide recognizes configured methods, supports optional deferral and directs administrators to the protected host-console emergency recovery workflow.
- Manager now uses a scoped host service for Docker observation and storage maintenance. Release packages include hardened runtime dependencies and retain optional multi-site WireGuard.
- Grafana Dashboard 2.0.0 accompanies the optional Prometheus integration. Historic traffic views reflect retained observations and source coverage.
- The previous theme selector has been retired. Language preferences remain available.

In matched tests, the combined Dashboard chart and geography p95 fell by roughly 58%, while protected-request performance held steady. A supported historical installation was upgraded, rolled back and upgraded again with the same retained data and configuration. Results depend on traffic and retention.

The compatible VPN Agent is 5.0.2 in image `5.0.2-hardened.1`. The database is the patched MariaDB 10.11.20 build with application schema 51.

Plan maintenance downtime for the supported upgrade from Manager 5.0.0 through 5.0.17. The host updater checks the installed schema and topology, verifies a cold backup, and migrates the retained data. The host updater accepts both reviewed legacy NGINX wrapper variants and preserves an active or dormant mount on rollback. Afterward, sign in again and check your proxy routes, certificates, monitoring and VPN. Read the recovery instructions before upgrading.

[Complete changelog](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/CHANGELOG.md) · [Installation](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/docs/installation.md) · [Upgrade](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/docs/upgrade-6.0.0.md) · [Monitoring](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/docs/monitoring.md) · [Recovery](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/docs/advanced-recovery.md) · [License](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.0/LICENSE.md)
