# NyxGuard Manager 6.0.6

### Security

- Bot Defence no longer treats curl, wget, python-requests or libwww-perl as suspicious solely because of their client name in the factory list. The exact legacy factory list is recognized automatically. Custom client restrictions still return 403 for matching requests. A client-name match alone neither creates nor extends an IP ban.
- Built-in WordPress endpoint checks use normalized path segments. A reference to wp-login.php or xmlrpc.php in a query no longer triggers that check. Custom URI signatures can still inspect the query.
- Administrators can permit a specific WordPress endpoint on one host. Login permits cover GET, HEAD and POST. XML-RPC permits cover POST only. Other protections remain independent.
- Ordinary blocked probes still receive an immediate 404. Three eligible probes from one address within 60 seconds can trigger a global deny, by default for 24 hours. High-confidence signatures and protected WordPress directory probes can still escalate on the first event.
- Verified Google crawler handling remains limited to eligible public GET and HEAD requests with matching identity and current source ranges. A user agent or cloud network alone grants no trust. Explicit restrictions and independent flood protection remain effective.

### Added

- Update Manager can install supported newer stable 6.x releases from Settings. An administrator with write access must have signed in within the last ten minutes and confirm the installation. A local host service performs the work without exposing the Docker socket to Manager.
- Before proceeding, the updater checks release metadata, the image digest and production identity, service readiness and disk space. It takes a cold backup and checks the restarted installation. Administrators can reconnect to follow progress and review recent jobs.
- Threat Activity shows sanitized request evidence including method, path, detection category and client family when available. Linked enforcement rule identifiers help administrators trace a block without displaying raw query strings or referrers in this evidence.

### Changed

- Docker image reviews and cleanup run on the host and continue after the browser closes. Reopening the interface restores operation status. A persistent journal records outcomes and recent jobs distinguish a busy host, a refused request and an execution failure.
- Cleanup and upgrades share an operation lock. Cleanup requires a short-lived, single-use review tied to the administrator. The host checks image identity, aliases and container references again before removal. Interrupted deletions are never replayed automatically.
- Threat Activity distinguishes a direct detection from later requests blocked by an IP rule. Monitoring mode now explains why an existing global deny can still block traffic.

### Improved

- Add and Edit Proxy Host keep a consistent five-step card layout with proportional fields, a collapsible draft and stable navigation. The compact desktop dialog adapts to tablets and phones.
- Access List and SSL Certificate selection now use integrated searchable lists with bounded scrolling, visible selection and concise certificate metadata.
- When requesting a certificate with DNS Challenge, the certificate list gives way to provider settings, an expandable credentials editor and propagation controls. A compact certificate selector keeps the draft accessible while switching options.
- Docker administration keeps the last inventory visible while work runs and refreshes it after completion. Update and confirmation dialogs use clearer progress, keyboard focus and larger checkbox targets.

### Fixed

- Corrected extra caret-like lines, overlapping values and inconsistent placeholder alignment in searchable controls. Native editing carets and keyboard focus remain visible. Selector, credential and validation layouts accommodate touch input and all six interface languages.

### Upgrade Notes

- Install 6.0.6 from the host using the official update script when upgrading from 6.0.5. This provisions the host service for future browser-initiated updates. Plan for downtime and retain a complete backup. New installations include the service.
- Schema 51 and the existing VPN Agent version are unchanged. Review custom client restrictions after upgrading. If you intentionally used the exact old factory list, configure the desired restrictions explicitly.
