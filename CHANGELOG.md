# NyxGuard Manager changelog

## 6.0.8 — Update Manager, authentication and interface refinements

### Added

- Follow upgrades in Update Manager or the host terminal. Both report the current stage, including image download and verification, backup creation, extraction, checksum verification and comparisons against the extracted files and original data.
- During supported upgrades, the approving browser can follow progress on a temporary, authenticated, read-only HTTPS page at the usual management address. It reconnects automatically when Manager returns.
- Check the last ten upgrade jobs after refreshing or reopening Update Manager. Slow-operation and possible-stall indicators help distinguish a long step from a failure. Results explain which stage failed and whether automatic rollback restored service.
- Threat Activity now shows flags, localized country names and country codes from recent IP Intelligence observations. View Evidence identifies the source separately from the original detection. Missing observations can remain unknown, and a single IP does not establish a country for an entire network.

### Improved

- Backup verification overlaps hashing and extraction where safe to reduce repeated work. Both integrity comparisons remain in place.
- View Evidence adjusts to its contents and keeps detection and enforcement details side by side where space permits. A compact Close button, consistent dialog actions and revised rule wizard footers make the controls easier to use.
- Backup & Storage shows a compact, dismissible success summary. Expand Details for the operation ID, resource outcomes and storage measurements. The inventory refreshes automatically, clears obsolete selections and shows updated eligibility and recovery protection. Partial and failed results remain distinct.
- The sidebar and main header use Platinum Silver for “Guard”. The MANAGER subtitle has more vertical space and a natural line height.

### Fixed

- Sign-in, protected application, verification, recovery and password reset fields have consistent padding, 8px label spacing, a single accessible focus indicator and dark autofill styling.
- Corrected conflicting button and dialog styles across desktop and small screens.

## 6.0.7 — Security enforcement accuracy, timezone consistency and interface refinements

### Security

- Automatic bans now wait for a bounded public address lookup when the server’s address cache is cold or refreshing. This reduces accidental self-blocking when the public address becomes available after startup.
- Recognized server addresses are exempt from automatic IP bans without becoming general allow rules. Administrator-defined denies still apply. WAF, SQL Shield, DDoS controls, Bot Defence request checks, Access Lists and authentication remain independent.
- Traffic Rules distinguishes enabled rules from rules enforced by the running policy. Exempt rules are identified separately. A partially exempt network still protects the remaining addresses, and active counts reflect effective coverage. Check synchronization status before relying on enforcement results.

### Improved

- Threat Activity separates recorded detections from current enforcement. Inspect the triggering request and the rule responsible for a later denial separately. A ban with no matching detection shows zero detections, and incomplete historical evidence is marked as unavailable or uncertain.
- The compact Threat Evidence dialog groups request details, detections and enforcement in two columns on larger screens. Exemptions and rule history are easier to find. The six-column table uses tighter spacing and smaller investigation actions that stay aligned while evidence loads.
- Page actions, toolbars, pagination and destructive controls use more consistent typography, capitalization and spacing. Compact desktop and laptop layouts retain larger touch targets on small screens.
- Proxy Host and Access List wizards have clearer active steps and visible keyboard focus. Account permission selectors use a restrained petrol-blue selection state within the existing dark interface.

### Fixed

- Public block messages and administrative security views now use the deployment timezone with daylight saving offsets. A browser in another timezone can display the same event time as the server.
- Timestamp serialization preserves event order when detections and bans appear together. Automatic ban and custom rule expiration times display consistently without applying the timezone conversion twice.

### Upgrade Notes

- Existing historical dates and expiration values retain their stored meaning. This release does not rewrite historical records to UTC. Verify the deployment timezone when comparing older records with external logs.
- From a supported 6.0.6 installation, review 6.0.7 in Settings → Update Manager. Keep an independent backup and plan for a brief service interruption.

## 6.0.6 — Bot Defence, host updates and Proxy Host configuration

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

## 6.0.5 — Service recovery, dashboard stability and storage management

### Reliability and service lifecycle

- On hosts with VPN enabled, startup waits for Manager readiness within a bounded window. The startup helper checks that the VPN Agent shares the running Manager’s network namespace, even when both containers report healthy.
- An Agent already stopped at orderly service shutdown stays on hold at the next service start. After an abrupt power loss, the previous intent may be unknown.

### Installation and upgrades

- Installation and upgrade use the same startup helper. If a provisioned Agent is stopped, the updater pauses and explains how to inspect it. Once you confirm it should run, use `bash update.sh --resume-vpn-agent` with the 6.0.5 updater, then rerun the normal upgrade. Recovery can reactivate configured networking and does not install a missing Agent.
- Manager-only installations can continue without an Agent. Database schema 51, MariaDB 10.11.20 and VPN Agent 5.0.2-hardened.1 are unchanged.

### Dashboard and live telemetry

- Background session renewal keeps populated charts, gauges and container rows in place. The dashboard retains your selected interval and avoids replaying entrance animations during routine refreshes.
- Temporary connectivity failures retain the last valid readings while refresh retries. Expired sessions and denied access clear protected data.

### Storage management

- Review storage use, backup sizes, image dependencies and estimated savings before cleanup. Shared image layers can make actual savings differ from the estimate.
- Recommended cleanup preserves local rollback resources. Advanced cleanup requires acknowledgement of the recovery impact. Keep a verified independent backup before reducing local recovery options.

### Interface and responsive experience

- Compact desktop layouts fit more information at standard browser zoom. Responsive controls accommodate smaller screens and enlarged text.

### Security and maintenance

- Cleanup checks ownership, resource identities and dependencies again before removal. Changes to reviewed resources can stop the operation. Review the result before retrying a partial cleanup.

## 6.0.4 — Telemetry Reliability, Adaptive Layout and Secure Application Access

### Dashboard & Live Traffic Reliability

- Dashboard and Live Traffic retry interrupted requests automatically. Retries are bounded, and the interface checks again when connectivity returns or the browser tab regains focus.
- During temporary failures, the last valid observations remain visible with a stale indication. If no valid sample exists, the interface shows that data is unavailable. A failed request no longer looks like a period with zero traffic.
- Recovery preserves the historical interval you are inspecting. If access is denied or your session expires, the interface clears protected telemetry.

### Adaptive Layout & Visual Consistency

- Large counters use compact formatting with the exact totals available for inspection. Short GeoIP provider labels retain their full descriptions.
- Dashboard cards reserve space for changing measurements. The chart and protection panels keep steadier proportions as data arrives. The Docker status legend handles mixed states, and long container names remain accessible without stretching adjacent cards.

### Navigation Typography

- The sidebar uses locally hosted IBM Plex Sans for navigation, section headings, account controls and support links across all six interface languages.

### Protected Application Access

- The redesigned Secure Access Portal adapts to desktop and phone screens. Existing sign-in policies, authentication events and destination checks remain in effect. Successful sign-in returns visitors to an allowed application destination.

### Responsive Interface Improvements

- KPI labels and values have more room on narrow displays. Small screens can wrap labels without clipping key readings. Short desktop windows reserve space for the traffic graph while a panel is unavailable.

### Upgrade & Compatibility Information

- Updated the bundled archive library and MariaDB client driver. The database server version stays the same.
- Manager 6.0.4 retains Schema 51, MariaDB 10.11.20, VPN Agent 5.0.2 (hardened.1) and Grafana Dashboard 3.0.0. The official image supports Linux on AMD64.
- From 6.0.3, use Update Manager to check and prepare the release, then run the displayed command on the installation host. The host performs the backup, installation and acceptance checks. Administrators on 6.0.1 and 6.0.2 should use the official host updater directly.
- Keep a verified recovery copy before upgrading. Existing configured installations retain their accounts, settings and persistent data.

## 6.0.3 — Advanced Traffic Intelligence and Update Manager Reliability

Manager 6.0.3 adds five views to the existing Dashboard and Live Traffic chart. It also makes the boundary between release preparation in Manager and installation on the host explicit.

### Update Manager and upgrade reliability

- On 6.0.1 and 6.0.2 the preparation endpoint rejected the request before a job existed. The terminal stayed empty and the administrator received a generic diagnostic reference. **Use the host CLI to reach 6.0.3 from either version.** Installing a new release cannot change the updater inside a running older image.
- Starting with 6.0.3, administrators can prepare a newer stable release after acknowledging the backup choice. Manager records the job, compares the official GitHub release and tagged manifest with the Docker Hub digest and platform, then displays the host command. Preparation expires after one hour. Reopen Update Manager to inspect the most recent job, including interrupted checks and diagnostic references.
- **Host confirmation is required.** Run the displayed command as root on the installation host and verify the target. Follow the host terminal for the image pull, policy checks, persistent backup, service restart, verification and recovery. The browser does not control Docker or run host commands. Seeing the target version after reconnecting only confirms the running version.

### Advanced Traffic Intelligence

- Switch between traffic volume, HTTP status families, security detections, transfer and HTTP error rate inside either chart. Use the interval selector, keyboard inspection and series controls to investigate a peak. Hold Live Traffic to inspect earlier intervals.
- Request counts and HTTP families come from retained access records. HTTP errors are responses with status 400 or above. Their share uses all observed requests as the denominator. Empty intervals have no error percentage. Unknown outcomes remain separate.
- RX measures request length and TX measures bytes sent per interval. Incomplete byte observations leave a gap in the affected series. These are byte totals, not rates.
- Security intervals count recorded Bot Defence, DDoS, SQL Shield and other detection events. Multiple events may concern one request. A detection does not prove a block or a successful attack. Retained history cannot establish uninterrupted coverage.

### Dashboard and support pages

- Six compact KPI tiles use distinct icons, aligned figures and consistent colors for requests, non-error responses, HTTP errors, unique IP addresses, RX and TX. An address count does not measure individual people.
- Ice blue memory instruments, aqua VPN accents and steel blue IP indicators complement the cyan traffic traces. Chart controls wrap on narrower displays.
- Professional Support License and Diagnostics & Support have separate cyan and amber headers with inset text, custom icons and responsive action placement.

### Installation and compatibility

Use the official installer for new hosts. For supported 5.0.0–5.0.17 and 6.0.0–6.0.2 installations, take an independent backup and run the official host updater. The host checks the installed schema and release policy. This release retains schema 51, MariaDB 10.11.20, VPN Agent 5.0.2 (hardened.1), Grafana dashboard 3.0.0 and NMPLA 1.1.

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

## 6.0.2 — Traffic inspection and resource monitoring

Administrators can now hold a traffic spike in view while new requests arrive, compare HTTP outcomes at the same instant and distinguish a quiet period from missing observations. Manager 6.0.2 also reduces repeated work when multiple Dashboard panels read retained traffic.

### Dashboard and Live Traffic

- Both views use a shared SVG chart. Move the crosshair with the pointer, tap a sample or use the arrow keys, Home and End. The readout shows the interval boundaries, duration, request counts and HTTP error share. Escape closes inspection.
- Hide or emphasize individual series. Isolate HTTP errors to rescale the chart around smaller spikes. Drag the overview handles to narrow the interval, pan to an earlier period or reset the range.
- In Live Traffic, moving away from the latest edge holds the current snapshot while polling continues. Use **Follow latest** to return to incoming observations. Wide screens place details beside the chart. Narrow screens use an overlay.
- Dashboard groups repeated country codes and shows the top three countries with their counts and share of all requests where attribution exists. Partial intervals use hatching. Missing or inconsistent samples leave gaps. A measured zero remains visible.

### Performance and refresh behavior

- Concurrent summaries reuse immutable projections of retained access records. Time bounds skip unrelated pages, and append-only files can reuse previously verified rows. Rotation and rewrites invalidate reuse. Detailed event views retain their existing index.
- Dashboard keeps valid readings visible during refresh and distinguishes an initial load from unavailable data. A failed request no longer makes an empty chart look like measured inactivity.
- In controlled tests, median cold traffic aggregation time fell by 56% and aggregation CPU time by 57%. The first valid traffic indicators appeared in about 2.11 seconds versus 2.76 seconds, and the first populated chart in 1.92 seconds versus 2.81 seconds. Warm results varied. Timing depends on retained data, hardware and cache state.

### Host and container monitoring

- Calibrated SVG gauges distinguish host CPU, memory and disk usage. The Docker summary and separate Manager, VPN Agent and MariaDB readings use distinct colors and labels. CPU can exceed 100% because one fully occupied logical core represents 100%.
- Network receive and transmit rates and block reads and writes have separate indicators. A running process does not establish a successful Docker health check.
- Active Hosts, IP Intelligence, Applications, IP Rules and Country Rules use a consistent summary layout. The updated views support narrow screens, reduced motion and the existing six interface languages.

### Grafana Dashboard 3.0.0

- The operations overview groups traffic, security and protection readings. A service matrix separates container lifecycle, Docker health and resource freshness. Explore HTTP outcomes, application rankings, enforcement, scrape health and retained history using the existing Prometheus datasource.
- Manager exports enabled proxy counts, container lifecycle and additional certificate, access-list and collector observations. Missing telemetry remains unavailable. Export your saved dashboard before importing the [new definition](https://github.com/NyxCloudRO/NyxGuardManager/releases/download/6.0.2/nyxguard-manager-grafana-dashboard-3.0.0.json). Review the [monitoring guide](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.2/docs/monitoring.md) for UID and provisioning guidance.

### Installation and compatibility

- [Install on Linux amd64](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.2/docs/installation.md) using the official [Docker Hub image](https://hub.docker.com/r/nyxmael/nyxguardmanager) `nyxmael/nyxguardmanager:6.0.2`. The rolling tag is `nyxmael/nyxguardmanager:latest`.
- [Upgrade from 6.0.1](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.2/docs/upgrade-6.0.2.md) with the host updater. Schedule downtime, take an independent backup and confirm the target version. Keep the verified cold backup until you have checked sign-in, proxy traffic and any VPN routes.
- Manager retains schema 51, patched MariaDB 10.11.20 and optional VPN Agent 5.0.2 (image tag `5.0.2-hardened.1`). No new database migration or security policy change is required for 6.0.1 installations.

## 6.0.1 — Interface, reliability and monitoring refinements

### Added

- Choose Auto, 10, 15, 20, 25, 50 or 100 rows in Event Center, Traffic Rules and Threat Activity. The choice is saved per page. Threat Activity retains its existing 200-row option.
- Download Grafana Dashboard 2.0.1 from the integration screen. The dashboard includes an application protection matrix with configured display names and a collapsed diagnostics section.

### Improved

- The shared desktop sidebar, header and navigation use more compact dimensions. Table controls use consistent spacing and coarse-pointer controls keep their larger touch targets.
- Professional Support License and Diagnostics & Support headings have more room inside their panels.
- Grafana groups service health, traffic, security activity, crawler verification and infrastructure into fewer panels. Rankings use compact tables and device charts default to bounded series.

### Fixed

- A truncated access log that is empty now saves its reset cursor, so repeated polls do not count the same reset again.
- The Dashboard flag row excludes unknown locations from its known-country ranking. Detailed traffic continues to show unknown locations.
- The application, setup and sign-in screens display the installed Manager version.

### Performance

- The first Dashboard request can consume observations while the retained access-log index builds. This removes a redundant read of freshly built cache blocks.
- Retained log indexing now reuses serialized events and reduces temporary allocations. In two controlled Linux amd64 tests with 18 applications, 224,060 retained log records and a 1 GiB service memory budget, the 30-day cold Dashboard response improved from 7.36–7.74 seconds on 6.0.0 to 5.80–6.30 seconds on 6.0.1. Warm medians were 0.28–0.30 seconds and 0.24–0.25 seconds respectively. All compared 30-day request totals agreed.
- Retained totals, byte accounting and closed UTC boundaries remain compatible with existing observations. Cold performance still depends on the retained logs, available resources and simultaneous requests.

### Security and crawler verification

- Use Google’s current canonical crawler and fetcher feeds. Match complete crawler agent names before evaluating crawler-specific handling.
- Ordinary Google Cloud traffic and spoofed crawler names remain subject to normal security enforcement. Explicit administrative rules, access controls and request inspection continue to apply.
- Last-known-good crawler data stays usable until its approved expiry. Expired or unavailable verification does not grant trusted status.

### Monitoring and Grafana

- Preserve the existing Prometheus datasource and history when importing Dashboard 2.0.1. The dashboard differentiates missing observations from numeric zero. The application matrix can use existing WAF names on compatible 6.0.0 installations.
- Supported monitoring uses the Manager HTTPS metrics endpoint on port 8443, a trusted TLS certificate and the integration credential. External adapters using the obsolete internal endpoint need their upstream address updated.
- Collector diagnostics explain the difference between recorded cursor events and demonstrable coverage of the selected history window.

### Data collection and reliability

- The collector keeps its existing retention settings and historical rows. The reset fix applies to future polls. Existing gap counts can include repeat events recorded by earlier versions.
- The application inventory metric uses bounded configuration observations, including a display name when one is available. Configuration states and observed enforcement remain distinct.

### Installation and upgrade

- The guarded updater accepts supported 5.0.x installations and 6.0.0. It verifies the starting migration ledger, checks a cold backup and preserves volume identities.
- Upgrades preserve existing accounts, access policies, TLS material, VPN data and integration credentials. Existing installations retain their account setup state and are not routed through first-time installation.
- Fresh deployments use console-authorized first-administrator setup, with MFA and offline recovery material. A repeat updater invocation without a newer version leaves the application and storage in place.

### Documentation and distribution

- The README, install and upgrade guides, Compose example and release manifest point to the same qualified release.
- The product homepage has one license declaration per structured-data entity. Product pages retain their existing layouts and use the established dark petroleum treatment for primary actions.
- NyxGuard Manager remains free to use under NMPLA 1.1. Independently licensed dependencies keep their own terms and notices.

### Compatibility and operational notes

- The application uses Schema 51. The VPN Agent remains at 5.0.2 with the hardened 5.0.2-hardened.1 image, and supported deployments use patched MariaDB 10.11.20.
- Review your current backup, dependency requirements and monitoring target before upgrading. Existing certificate trust and integration-token policy continue to apply.

### Upgrade and distribution corrections

- Preserve historical IP rule identifiers, address ranges, actions, origin, states and expiry. Startup leaves retired crawler allowances in history while excluding them from active policy and automatic-ban allow checks.
- Report every detected storage comparison discrepancy in the protected upgrade diagnostic, including the affected field names for IP rules. Unexpected rule changes still fail acceptance and invoke verified recovery.
- Compare exact Manager 6.0.0 image identities during the ordinary host update procedure. Recognized earlier images use guarded refresh. The exact current image returns without a service restart.
- Include NMPLA Version 1.1 and the independently licensed runtime notices in the Manager image.

## 6.0.0

NyxGuard Manager 6.0.0 brings the reverse proxy, protection controls, account security and operational monitoring into a redesigned administration console. It also introduces a data-preserving move to Schema 51 and separates Manager's limited host observations from Docker orchestration.

### License documentation

- NMPLA Version 1.1 clarifies no-fee commercial and enterprise use, authorized deployment and backup, optional Professional Support, and independent third-party rights. The application version remains 6.0.0. [License](LICENSE.md) · [Third-party notices](THIRD_PARTY_NOTICES.md)

### December 13 publication correction

- Corrected upgrade acceptance for a historical password record with an unfinished TOTP enrollment. Acceptance validates the expected change and preserves the existing password, recovery key and other account configuration.
- Added readable setup authorization output for operators and retained JSON output for automation. Setup and recovery now have copyable host commands.
- First administrator setup supports explicit MFA deferral if host policy permits it. The separate installation emergency code stays required, and account recovery codes become available after enrollment.
- The current updater on main supports guarded refresh from both earlier 6.0.0 images. GitHub release artifacts retain their historical publication identities.

### Major release overview

- The standard host upgrade brings 5.0.0–5.0.17 installations to Manager 6.0.0 and Schema 51 with patched MariaDB 10.11.20. The optional VPN Agent keeps its 5.0.2 application version in the hardened image. Grafana Dashboard 2.0.0 is a separate import.

### Interface and navigation

- Redesigned the application shell with grouped navigation for monitoring, protection, management and system settings. The account dock keeps profile, license, diagnostics and support actions close at hand.
- Reworked the Dashboard, resource cards, activity views and configuration dialogs around a common visual layout. Compact controls and responsive panels improve access to actions on shorter screens.
- Kept the six application languages and account language preferences.
- Fixed Custom Locations in Add and Edit Proxy Host. Short forms fit their contents without unnecessary scrolling, while longer forms still scroll and keep the save controls in reach.

### Dashboard, monitoring and traffic visibility

- The Dashboard separates current host and container usage, retained traffic, security detections and proxy configuration status. Scope and freshness indicators help operators interpret partial coverage.
- Traffic geography follows the selected chart interval. Empty intervals clear stale flags, repeated observations from the same country use one indicator, and late responses cannot overwrite a newer selection.
- Dashboard traffic views distinguish upstream HTTP response outcomes from enforcement decisions. Traffic reports and Threat Activity use consistent retained occurrence windows where available. Historical counts depend on observation coverage and retention, while expired records remain outside the selected source data.
- Grafana Dashboard 2.0.0 uses the existing token-protected Prometheus integration. Import its new dashboard alongside the previous one, keeping external datasources and retention settings under the monitoring operator's control.
- Event Center continues to record administrative activity. Threat Activity, Traffic Rules and IP Intelligence help operators inspect origin, enforcement and policy context before taking action.
- Resource cards annotate unavailable and partial observations. Retained traffic panels use their selected time windows, while independent 24-hour summaries keep their own range.

### Proxy Management

- HTTP/HTTPS proxy hosts, certificates and per-host routing remain managed through Proxy Manager. The existing wizard keeps routing, protection, Custom Locations and TLS in the same workflow.
- Policy changes now use verified configuration activation and recovery checks. A failed apply preserves the previously accepted policy and proxy configuration.
- Existing upstream routing, Access Lists, HTTPS behavior and certificate configuration are preserved on the supported upgrade path.

### Application protection and traffic management

- WAF, SQL Shield, DDoS Protection, Bot Defence, GlobalGate and GeoIP controls continue to work with the existing traffic policy. The release improves enforcement consistency, decision attribution and handling of failed configuration changes.
- Validation and rollback keep accepted configuration active if a candidate policy fails to apply. Traffic reporting distinguishes request outcome from a protection decision.
- Forwarded request information depends on the configured trusted proxy boundary. Review that boundary for installations behind an additional reverse proxy.

### Identity, account security and Access Policies

- Expanded Identity &amp; Access with account MFA enrollment, session controls, delegated permissions, and recovery. TOTP and WebAuthn are available under the supported configuration, with Authentik OIDC still supported for external sign-in.
- Account recovery codes replace one MFA challenge alongside the account password. Activated replacement codes invalidate the previous set. The console-authorized installation emergency code supports recovery of an existing administrator account.
- Security keys and passkeys require a configured relying-party origin with trusted HTTPS. TOTP is available for regular authenticator apps.
- Access Policies preserve supported browser and native Basic workflows. Existing credential verifiers are upgraded under compatibility checks. Encrypted configuration exports continue to protect portable credentials. Administrators may need to sign in again after migration.

### Fresh installation and post-upgrade setup

- A single setup page guides the first administrator through local installation authorization, identity, MFA, account recovery codes, installation emergency recovery and review. The installer prints the HTTPS address and exact command to generate or replace its 30-minute single-use code.
- A valid browser session resumes saved steps after a refresh or service restart. The browser guides users through expired authorization, already-used codes and connection interruptions. Recovery material is presented when generated, with Copy, Download and acknowledgment.
- Existing users sign in with their existing accounts and review security from **My Account → Password & Security**. The guide shows already configured options, offers the applicable enrollment steps and keeps unfinished optional steps accessible. Administrators can check and configure installation emergency recovery through the protected host console.
- Emergency administrator recovery is accessible from the sign-in screen of an initialized installation. It requires a transaction authorized through the local console.

### Networking and VPN

- Optional multi-site WireGuard remains available with the hardened Agent 5.0.2 image. Existing profiles, credentials and network routes carry forward on supported upgrades. TUN is required for VPN and optional for Manager and MariaDB.
### Security hardening, database and runtime

- The scoped host broker provides approved observations and maintenance functions. The standard deployment removes the Manager container's raw Docker socket mount and retains host-managed Docker orchestration.
- Schema 51 adds account security and transactional storage changes. Supported upgrades transition MariaDB to the patched 10.11.20 rebuild on the retained database volume.
- Updated OpenResty, Node, SQLite, cURL, Expat and other runtime dependencies. The release retains the qualified MariaDB server binary, updated Ubuntu database runtime packages and native dependency hardening across the image set.

### Performance and reliability

- Bounded traffic indexing and aggregation reduce the cost of combining Dashboard chart and geography queries. Matched fixture p95 fell by approximately 58% for that combined refresh. Some individual endpoints have workload-dependent trade-offs.
- Protected-request latency remained stable in the controlled repeat. In the measured credential workload, Manager used less cumulative CPU and peak memory. Policy activation improved in the 5.0.17 comparison. These results apply to the observed workloads and data windows.
- Revised startup and recovery checks handle known legacy NGINX wrappers and remove their mount when packaged startup takes over. The updater continues to reject unknown or unsafe overrides before service downtime.
- The host updater verifies cold backups before replacement and preserves the prior effective mount state when restoring. Tested rollback and re-upgrade preserve the application data volume, TLS, supported credentials, monitoring and VPN configuration.

### Installer, updater and compatibility

- Stable release discovery accepts either numeric or `v`-prefixed tags. The corrected official GitHub release is `6.0.0`; the withdrawn historical `v6.0.0` remains a pre-release record.
- The installer verifies the MariaDB executable's reported version and successful exit while separately checking database readiness. It reports verification failures with the captured diagnostic.
- On a host without usable TUN, the default installer can start Manager and MariaDB and explain how to enable VPN later. A supported TUN host can install and verify the hardened Agent.

- Manager 5.0.0 through 5.0.17 can upgrade with the expected starting schema and supported Compose topology. Schedule downtime, take an independent backup and reserve space for images, backup verification and recovery.
- [Installation and administrator setup](docs/installation.md) · [Upgrade to 6.0.0](docs/upgrade-6.0.0.md) · [Monitoring](docs/monitoring.md) · [Advanced recovery](docs/advanced-recovery.md)


### Removed functionality

- Retired the former theme catalog and theme selector. The administration interface uses its established design and preserves language preferences.
- Replaced unrestricted Docker observation inside Manager with the scoped host service. Custom deployments should follow the supported host integration before upgrading.

# NyxGuard Manager v5.0.17

## Added

- Seven historical presets: 1D, 2D, 7D, 14D, 30D, 60D and 90D.
- Compact Upgrade Backups and Docker Image Management in Settings → Backup & Restore.
- Explicit external-backup override for eligible local rollback resources and selected stopped containers; volumes remain intact.

## Improved

- Faster historical aggregation with bounded resource usage and clearer data-availability reporting.
- Updated official Grafana dashboard with one historical time selector.
- Faster backup and Docker image inventory loading.

## Fixed

- Automatic license-authority refresh after startup and bounded retries for temporary connection failures.
- Password-encrypted configuration export/import and restore validation, including atomic database replacement.

## Security

- Updated system and Certbot trust stores to remove the compromised emSign root.
- Cleanup review, confirmations and fresh safety checks protect running containers and the current deployment.

## Compatibility

- Database schema 49 and VPN Agent 5.0.2 are unchanged; configuration, licensing, integration tokens and persistent data are preserved.
- Existing dashboards, integration token management and self-signed TLS support remain compatible. Import the updated dashboard explicitly.
- Historical statistics depend on retained observations and source availability. Complete coverage is not verified; expired data cannot be reconstructed. External Prometheus retention is managed separately.
- Public image publication does not automatically upgrade production or alter external monitoring.

---

# NyxGuard Manager v5.0.16

## Monitoring reliability

Correct collector-heartbeat freshness evaluation after database reads. A healthy heartbeat advancing during exporter generation no longer causes the identified false degraded-source response. Genuine stale, missing, pending, malformed and failed sources remain unavailable; token authentication and existing metric names, labels and rolling-window semantics are preserved.

## Historical Dashboard performance

Reuse bounded, exact aggregates for unchanged retained log files when their occurrence boundaries permit it. Repeated historical summaries can avoid unnecessary parsing and decompression while preserving requests, allowed/blocked counts, exact unique IPs, RX/TX, host attribution, pagination and coverage semantics. Appends, rotation, truncation and replacement invalidate cached snapshots. Partial boundaries and oversized entries continue full authoritative scanning. Existing parsed-cache protections and the 250 MiB Node heap limit remain intact.

## Compatibility and operational notes

Schema remains 49; VPN Agent remains independently versioned at 5.0.2. Licensing, proxy/WAF/security policies, persistent formats and backup/rollback workflows are unchanged. The image layers on the immutable qualified v5.0.15 runtime without rebuilding unrelated libraries.

Cold or changing historical scans can still take seconds; favorable synthetic warm-cache timings are not a universal production guarantee. Monitoring still requires valid integration credentials, mTLS and scrape configuration. An adapter inheriting the Manager readiness probe needs separate, explicitly authorized deployment maintenance. Publishing this release does not upgrade production or establish that its Grafana dashboard has recovered. No claim of zero CVEs is made.

---

## [5.0.15]

- Prevent backend heap exhaustion when Dashboard and Live Traffic scan larger retained access-log histories. Bound the optional parsed-log cache by estimated memory and record count; continue scanning every retained record when a file is too large to cache.
- Preserve traffic totals, time ranges, pagination, blocked-request attribution and the distinction between unavailable values and measured zero.
- The coordinated standalone host updater retries temporary readiness-command failures within a bounded deadline and records the failing command category. Database, Nginx, application and VPN health acceptance and verified rollback remain enforced.

Schema remains 49. VPN Agent remains independently versioned at 5.0.2. Existing licensing, security runtime and persistent-data formats are retained. Production deployment and post-deployment validation are separate operator actions.

## 5.0.14

NyxGuard Manager 5.0.14 brings the development cycle's access controls, interface refinements and monitoring corrections together. Administrators gain a dedicated read-only NyxAgent experience, clearer policy navigation, more reliable traffic collection and alerts, and a portable monitoring setup. The release retains the six supported languages, twelve themes, existing licensing model and independently versioned VPN Agent.

### Identity, Access & Agent Experience

- NyxAgent provides native read-only monitoring with server-enforced access boundaries. Delegated Manage, View Only and Hidden permissions continue to determine available operations; monitoring responses redact secrets.
- Identity & Access organizes Access Policies, TLS & Certificates, and Accounts & Roles in the existing application interface. Each tab remains independently authorized, including direct navigation.
- Owned profile operations remain available within their existing permissions. Action menus expose permitted record operations, and existing access-policy ordering and certificate workflows remain intact.
- Proxy Hosts gain search and structured inventory filters, making larger configurations easier to navigate.

### Internationalization & Personalization

- English, Spanish, French, German, Italian and Romanian catalogs cover the accepted interface additions.
- Settings → Interface brings language and theme controls into the native Settings workspace. All twelve themes remain available.
- Language and theme preferences use the existing browser providers and are scoped per user. Existing valid preferences are retained, with legacy language preferences seeded on first use. This does not introduce account synchronization across browsers.

### Traffic Security & Visibility

- Blocked Requests retains observations of actual enforcement with bounded collection, reason attribution and permission-controlled history operations.
- Custom WAF rule blocks and Access Portal signature/scope rejections produce dedicated monitoring signals. Ordinary upstream HTTP errors, expired sessions, failed passwords and valid portal bypass do not count as those specific security events.
- Portal sessions without an explicitly configured signing secret use an installation-specific key. Sessions signed with the former shared fallback must authenticate again; configured private secrets remain supported.

### Dashboard & Observability

- All six Dashboard ranges calculate traffic summaries from retained request records, avoiding the previous switch between recent logs and incomplete long-range collector buckets. RX measures request length; TX measures bytes sent. Retention still limits available history.
- Event Center uses occurrence timestamps for discrete administrative actions and preserves first/latest timestamps for recurring records. Missing timestamps are not fabricated, and existing history remains intact.
- The collector handles missing upstream statuses, partial lines, rotations, bounded backlogs and interruptions. Schema 49 makes traffic counter/cursor updates transactional by converting the two traffic tables to InnoDB.
- Prometheus corrections cover inventory, active bans, certificate expiry, country enforcement, automatic bans and application traffic. Rolling values remain gauges, with compatible legacy names and preferred gauge aliases.
- The portable Grafana dashboard retains its identity and 58 panel IDs. Authenticated integration, an optional private mTLS adapter and provisioning resources support deployment outside the Manager host. Unavailable sources remain distinguishable from measured zeroes.

### Notifications & Integrations

- Notification event selections persist correctly, including empty selections. Delivery follows saved subscriptions rather than sending every event to every channel.
- Discord, Slack and email messages use readable event descriptions and context. Manual connectivity tests are clearly labeled.
- Retry bookkeeping, permission checks and existing secret-handling boundaries are retained.

### User Interface & Administration

- Compact action controls, native confirmation dialogs and theme-aware menus improve consistency across management pages.
- Native Settings and administration layouts retain their forms, tables and existing workflows. Scrolling and footer clearance were refined without replacing the application shell.
- Sidebar preferences are consolidated into Settings → Interface; account/profile, support and licensing navigation remain available within existing permissions.

### Installation, Upgrade & Reliability

- The host workflow preserves the existing database image and persistent storage. When needed, it configures InnoDB automatically before migration 49; ordinary supported upgrades require no manual SQL repair.
- The CLI retains staged progress, verified cold backups, migration status, service health checks and actionable recovery output. Recovery metadata records controlled database recreation prerequisites.
- The frozen linux/amd64 image passed clean installation and a separately seeded 5.0.13 upgrade with an administrative account, schema 49 and healthy VPN reattachment. All 66 original fixture rows were unchanged. Earlier restoration and interrupted-update evidence is retained only for unchanged updater paths. Functional acceptance does not establish security clearance.

### Security Hardening

- The tested application image incorporates locked dependency updates, MySQL JSON compatibility, upstream SQLite 3.54.1 and the verified Nginx map/regex bounds, TLS-upstream state and rewrite-escaping backports while retaining OpenResty integration.
- This release also integrates the security-only OpenResty advisory backports, three compatible glibc corrections and fourteen curl advisory backports while retaining the original protocols, TLS backends and public ABI. Focused testing corrected legacy HTTP/2 pushed-stream buffer and timer initialization; both curl backends pass push/share lifetime checks. The prepared PBDS heap and Python streaming-tar EOF fixes are included. The aligned-allocation overflow in the GCC 12 C++ runtime is source-corrected, preserving all 5,981 exported symbols and versions; boundary allocation, normal allocation, threads and exception regressions pass. Cache semantics 4.3.0 retains private/no-store/Vary behavior; the disputed advisory is not declared fixed merely by its version.
- Additional compatible runtime corrections reject oversized Expat buffers, retain a 128-bit XML hash salt in Expat and Python’s built-in XML consumers, correct ASN.1 long-name bounds and LDAP allocation-failure handling, preserve DTLS writes during retransmission timers, and reset gzip’s shared decompressor state. Legacy APIs, library SONAMEs, protocols and the Python built-in module set are preserved. ACL 2.4 retains the existing ABI; corrected cp/mv and tar callers bind ACL operations to file identities, preserving ordinary symlink, archive and restoration behavior while rejecting changed restoration targets.
- Exact-image security and privacy checks reconcile retained scanner observations with source corrections and supported component/configuration boundaries. Scanner warnings are not represented as distinct exploitable defects, and no zero-warning or universal security claim is made.

### Compatibility & Upgrade Notes

- Manager: **5.0.14**. Database: **schema 49**. Compatible VPN Agent: **5.0.2**, independently versioned.
- Intended immediate upgrade path: **5.0.13 → 5.0.14** through the reviewed host updater. Preserve the matching verified database/volume recovery set before upgrading.
- Migration 49 converts `nyxguard_traffic_stat` and `nyxguard_traffic_state`; other Aria tables keep their engines. Schema rollback requires the matching pre-upgrade recovery set; an image-only downgrade is insufficient.
- Only **linux/amd64** is qualified for this release. No multi-platform support is asserted.

### Known Limitations

- Traffic totals cover retained records; missing historical logs cannot be reconstructed. Dashboard changes do not repair old incomplete database rollups.
- Legacy Prometheus gauge names remain for compatibility and can produce suffix-lint warnings. External monitoring requires configuration and authentication.
- Real external ACME issuance/renewal was not repeated in this qualification. Existing local TLS and Certbot compatibility evidence has a narrower scope.
- Build reproduction requires documented local base images and pinned vendor inputs. The history-free source archive alone is not a standalone application rebuild kit.

## 5.0.13

- Refined Proxy Host setup with a stable five-step wizard and live configuration summary.
- Added consistent management toolbars, responsive action menus, and accessible in-app confirmations.
- Made application controls, traffic rules, and Recent Problems more compact and easier to scan.
- Refined management dialogs and keyboard navigation across account, user, certificate, and Access List workflows.
- Added theme-aware notification channel selection across all twelve themes and smoother channel editing.
- Improved effective protection status and verified stable-update notifications.
- Added standard WireGuard full-tunnel profile support through VPN Agent 5.0.2, with local management access and optional split-routing overrides.
- Retained database schema 46 and existing configuration, licensing, and storage compatibility.

See [release notes](release-source/5.0.13/RELEASE-NOTES.md) for details.

## 5.0.12

- Restored compact Protected Apps rows, domain badges, keyboard focus, confirmed-state updates and security-change confirmations.
- Preserved recovery installation identity across retries and improved safe licensing transport/configuration diagnostics.
- Validated certificate names before persistence, classified inaccessible DNS zones, and awaited failed-issuance credential cleanup.
- Removed routine missing-session checks from new administrative audit writes while retaining significant access failures and historical records.
- Corrected Nginx activation tracking for connected DNS resolver sockets, valid long hostname maps, zero DDoS burst configuration, and protection headers on proxied responses.
- Made durable database fingerprints independent of process time zone, preventing false preservation and rollback failures.
- Kept Update Manager accessible when no newer release is advertised.
- Retained database schema 46, VPN Agent 5.0.1 and historical recovery compatibility.

See [release notes](release-source/5.0.12/RELEASE-NOTES.md) for qualification and limitations.

## 5.0.11

- Repaired Certbot initialization, immutable dependency seeding, corruption recovery and Cloudflare DNS plugin handling.
- Repaired certificate API confidentiality: certificate JSON omits stored private keys, PEM material and provider credentials while retaining safe presence indicators. Authorized binary certificate export remains available.
- Improved Access List enforcement: successful mutations wait for effective Nginx enforcement; uncertain or partial activation returns a truthful failure with operational diagnostics.
- Improved CLI updater stages, elapsed time, bounded progress, long-operation heartbeats and sanitized failure diagnostics, including large-history verification.
- Improved verified rollback and partial backup-preparation recovery; optional SQL port defaults to 3306.
- Added persistent operational error diagnostics and additive database migration/schema 46, safe native error classification and bounded failure grouping.
- Improved sanitized Support Bundle content, Recent problems and troubleshooting while preserving the Diagnostics & Support design.
- Integrated relevant administrative audit, Event Center, UI and regression fixes.

See [release notes](release-source/5.0.11/RELEASE-NOTES.md) for compatibility, qualification scope and known limitations.

## 5.0.10

- Replace normal upgrade handovers with one self-contained host updater using Compose, the existing MariaDB service and persistent storage.
- Verify a cold pre-migration backup, official artifact identities, supported source schema, migrations, service health and durable data; restore only on genuine failure.
- Handle interrupted upgrades with the same saved host implementation, and preserve container identities through systemd restart/reboot.
- Separate fresh provisioning, ordinary upgrades and advanced recovery; direct in-app updates to the canonical root/sudo command.
- Correct terminal confirmation in the rolling main host updater; label the immutable original release snapshot separately without rewriting its tag or Manager image.
- Build Manager with a sanitized filesystem and fresh layer history, excluding inherited runtime credentials and user-data paths.


## [5.0.9]

- Preserve distinct legacy Threat History associations across duplicate events, interrupted migrations and retry.
- Accept legitimate unactivated licensing SQL NULL states while retaining strict sealed-state authentication and identity checks.
- Report completed migration schema/index work within unchanged startup budgets.
- Preserve integration credentials/configuration while allowing authenticated last-use timestamps to advance.
- Defer audit/threat retention until guarded upgrade commit or verified rollback; retain strict data-preservation gates.
- Keep schema 45, VPN Agent 5.0.1, mandatory verified SQL backups and staged restore. Guarded sources are 5.0.0–5.0.8.
- Synchronize root/sudo one-line installation instructions and preserve historical Ubuntu/Debian support independently of hotfix testing.

## 5.0.8

- Accept valid completed historical handover target ledgers without weakening checksum, identity, schema or recovery validation.
- Check retained transaction compatibility before preparing replacement service names.
- Preserve verified SQL backup/restore, schema 45, VPN Agent 5.0.1 and guarded source versions 5.0.0–5.0.7.
- Sanitize public documentation, correct current version examples, and add dependency and publication hygiene gates.

## 5.0.7

- Keep staged SQL restore monitoring on a separate connection; tolerate transient observation failures within bounded idle and total deadlines. Verify complete restored rows/schema before backup acceptance.
- Stop failed SQL helpers and remove only their newly allocated failed staging schemas/import users; preserve diagnostic containers and protected recovery sets.
- Route current-version VPN repair before application handover, reuse existing Compose configuration, test TUN interface creation, and persist Agent startup without restarting Manager/DB.
- Document root and sudo entry points, require Compose v2, and validate Debian/Ubuntu systemd prerequisites.
- Retain schema 45 and VPN Agent 5.0.1; 5.0.6 remains immutable.


## 5.0.6 — Corrective updater release

- Shared release policy for schema/version/Agent compatibility and one paired-container bootstrap for host and application updates.
- Compose metadata identifies database and persistent mounts; preserve override image/readiness settings coherently.
- Bounded progress-based migration readiness, fatal migration errors and SQL deadlines; batch existing audit privacy backfill without changing its meaning.
- Explicit auditable current-baseline acceptance after verified current backup/restore; preserve historical failures and staging evidence without claiming historical rollback.
- Exact protection for operational tables, licensing, authentication, TLS and VPN identities; semantic checks for reviewed traffic telemetry and live monitor cursors.
- Preserve expired security rules as inactive configuration rather than deleting them during startup.
- Shared installation lock, supported interrupted transaction resume and isolated installer instance settings.


All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [5.0.5]

NyxGuard Manager 5.0.5 strengthens the existing updater, protected backups, and recovery workflow. The database remains at schema 45, and VPN Agent 5.0.1 remains compatible.

### Update and recovery

- Corrected the Docker stop-request deadline to allow the configured stop grace period to complete, and retained sanitized original errors when rollback fails.
- Require authoritative protected-backup completion evidence before replacement startup; a successful worker exit alone cannot advance the update or permit database migration.
- Added finite recovery-worker deadlines with explicit diagnostics and worker-state accounting. Uncertain outcomes retain durable recovery state and block unsafe concurrent retries.
- Strengthened rollback safeguards: recovery verifies restored database and protected data, source-container health, and Compose identity before reporting completion. Unverified recovery remains `recovery_required`.
- Extended durable transaction version compatibility to target 5.0.5 and recognize 5.0.4 with schema 45 as an upgrade source, while preserving historical recovery transactions.

### Validated upgrade paths

- Validated full upgrades from 5.0.1 (schema 42) to 5.0.5 (schema 45), and from 5.0.4 (schema 45) to 5.0.5 (schema 45).
- Verified protected-data integrity, rollback and interrupted recovery, Manager/Agent and Compose health, authenticated UI and Docker metrics, real WireGuard connectivity, and cold startup.

Retain an independent database and volume backup before updating. Rollback after database migration requires a verified pre-upgrade recovery set; configuration exports alone cannot restore the database.

## [5.0.4]

Corrective upgrade/recovery release; schema 45 and VPN Agent 5.0.1 retained.
License and Diagnostics & Support reuse the shared page shell. Expired crawler
allowances expose effective state and require fresh verification for renewal.
Ubuntu 26.04 LTS Manager operation is supported (tested on 26.04.1).
See the [release notes](release-source/5.0.4/RELEASE-NOTES.md).

## [5.0.3]

NyxGuard Manager 5.0.3 extends historical analytics, administrative audit intelligence, and the shared application workspace. The database advances to 45 migrations.

### Large-window analytics

- Reworked historical access-log retrieval with bounded, file-validated parsed snapshots and complete-window aggregation, including archived logs for recent-row pagination. A measured MariaDB covering index supports traffic-summary queries.
- Extended IP reporting to 180 days, with explicit dataset-limit notices and Retry for the active historical query. Existing cancellation and response ordering keep newer selections authoritative.

### Event Center audit intelligence

- Refined actor/action/target/result records and occurrence-aware access history. Repetitive missing-session checks are grouped; credential failures and administrative actions remain individually meaningful.
- Retained exact scoped counters, server-side filtering/pagination, and physical scope clearing. Indexed retention deletes bounded batches. Threat Activity remains the authoritative attack history.

### Application workspace

- Unified bounded central-page scrolling across the authenticated shell while keeping navigation and the footer stationary. User-specific browser theme preferences restore before application paint and persist through reauthentication.
- Refined management-page density, action layouts, and profile-picture handling. Removed obsolete Redirection Hosts, 404 Hosts, and Streams product pages/endpoints while preserving shared certificate, domain, nginx, reporting, and historical-data services.

### Update and recovery

- Extended the guarded shell handover to 5.0.3 with actual-runtime detection and explicit compatibility with VPN Agent 5.0.1. Manager-only installations retain their topology; installed agents rejoin the replacement Manager network namespace. Dashboard pending-update status follows reconciled Manager discovery, including unknown/error states.

Use the supported updater from 5.0.2 and keep an independent database/volume backup. Migrations 44 and 45 are forward-only: rollback requires a verified pre-upgrade database and volume recovery set. Configuration exports alone cannot restore the database.

## [5.0.2]

NyxGuard Manager 5.0.2 improves audit integrity, temporary security-rule cleanup, traffic-view performance, and responsive administration. This release brings the database to 43 migrations.

## Audit and security history

- Event Center now presents structured administrative and operational audit history in framed cards, with category, actor, action, search, and time filters.
- Actors are attributed to authenticated server-side identities. Client-supplied actor fields cannot impersonate an administrator, and audit metadata excludes sensitive fields.
- Event Center counts and clearing follow the selected scope. Clearing audit records does not clear Threat Activity or native Web Threat history.
- Threat Activity remains the authoritative attack history. Migration 43 verifies and recovers recognized legacy attack records before removing duplicate source records.

## Security-rule lifecycle

- Expired automatic bans are cleaned up without waiting for new telemetry. Expired automatic enforcement state is physically removed and enforcement reloads are retried.
- Disabled manual rules remain manageable; automatic cleanup preserves manual configuration.
- Expired temporary rules for verified crawlers are removed independently of incoming traffic.

## Presentation and performance

- Sidebar density adapts to small-height and larger desktop displays while retaining navigation and mobile controls.
- Proxy Hosts uses a more compact layout while retaining visible information.
- Traffic Rules Save and Cancel actions have clearer spacing.
- WAF PARTIAL state uses a compact, readable amber badge.
- Diagnostics & Support shows Manager process uptime in human-readable form.
- Large traffic and IP datasets use more efficient selection and pagination. Filtering and export retain the full loaded IP dataset.
- Cancellation and stale-response handling keep older requests from replacing newer results.
- Traffic, IP, Dashboard, GlobalGate, and Web Controls provide clearer loading, error, empty, and retry states.

## Upgrade and recovery

Use the supported guarded update workflow for 5.0.1 to 5.0.2 and retain an independent database and volume backup. Migration 43 is forward-only: rollback after migration requires a verified pre-upgrade recovery set. Configuration exports alone are not database recovery backups.

The VPN Agent remains compatible with the unchanged 5.0.1 Agent image. Release validation covers fresh installation, same-major upgrade, persistence across restarts, and recovery behavior.

## Deferred work

A global action/button spacing audit is planned for a future release. Save/Cancel, Edit/Delete, Delete All and adjacent actions, confirmations, table actions, modal footers, and compact toolbars still need a consistent modest-spacing review across supported viewport sizes. This release corrects the Traffic Rules Save/Cancel spacing; it does not claim to resolve every action group.

## [5.0.1]

### Improved

- Added a guarded same-major Update Manager handover with verified recovery data and clearer download, activation, and recovery states.
- Made Diagnostics & Support use available page width more naturally, with compact checks, clearer selected-host details, and a sidebar that fits common laptop displays.
- Clarified Manager process uptime and build information in diagnostics and support bundles.

### Fixed

- Corrected licensing refresh when a valid authority response follows a stale offline state.
- Corrected VPN Agent failure reporting so an unreachable agent shows an error and retry action instead of an empty site list; preserved sites return after recovery.
- Corrected Traffic Rules and Threat Activity presentation inherited from the previous release.
- Kept support-bundle version claims and redaction aligned with the running Manager build.
- Improved dashboard, settings, and diagnostics layout at narrower widths.

### Upgrade notes

- 5.0.0 installations can update to 5.0.1 through the supported same-major handover. Retain an independent backup before updating. The VPN Agent is published under the matching 5.0.1 tag with unchanged 5.0.0 image content.
- Database migration count remains 42; no new migration is added.

## [5.0.0]

### Added

- Added optional Professional Support with an installation-bound License page, signed entitlement verification, activation, refresh, and License Recovery & Replacement.
- Added Diagnostics & Support for application, database, migration, OpenResty, resource, and configured-host checks, with guided troubleshooting and recent-problem summaries.
- Added structured, redacted support bundles, secure upload and readback, and Support IDs.
- Added support for eligible NyxCloud Premium Support entitlements with explicit NyxGuard coverage.

### Changed

- Updated the application version, navigation, and support experience for the 5.0.0 architecture.
- Added migration 42 for local licensing and support-upload state. Existing proxy, security, certificate, user, and VPN tables remain in place.

### Improved

- Added actionable Docker socket access diagnostics and preserved the Docker socket group and health checks during in-app container handover.
- Added a versioned 4.0.18 to 5.0.0 in-app handover that verifies a full recovery set before migration, starts the VPN agent in the replacement Manager namespace, and restores the pre-upgrade database and volumes if post-migration health fails.

### Security

- Stores local licensing credentials in a persistent encrypted vault backed by a separate protected key file.
- Checks signed product, capability, installation binding, validity, and revision before unlocking support features.
- Selects and redacts support bundle fields before upload; raw credentials and private keys are not intentionally included.

### Upgrade notes

- The in-app 4.0.18 to 5.0.0 upgrade requires working Docker socket group access, all five named volumes, the paired VPN agent, and a Compose-managed installation. It creates a verified SQL, volume, Compose, image and vault recovery set before migration. Operators should retain a separate host backup as well. The generic host-side `update.sh` does not perform major upgrades.
- Restoring a 4.x application after migration 42 requires restoring the matching pre-upgrade database and application volumes.

## [4.0.18]

### Added

- Added an optional Developer Message describing NyxGuard Manager's independent development, local-first philosophy, and free-to-use model.
- Added per-user server-side acknowledgement when **Support NyxGuard** is chosen; normal dismissal remains limited to the current authenticated session.

### Fixed

- Corrected numeric Custom Location forward-port serialization while preserving strict backend integer validation.
- Improved generated Custom Location configuration compatibility, including generic host-with-path routing, without changing existing Proxy Hosts.

### Changed

- Improved Threat Activity accuracy and scalability with independent filtered totals and bounded server-side pagination.
- Added server-side search, filtering, minimum-count selection, and sorting with deterministic secondary ordering for large result sets.
- Ensured the public updater removes stale Compose build-metadata overrides so upgraded installations report the image's authoritative version.
- Updated application, container, installer, Compose, and documentation version metadata to `4.0.18`.

## [4.0.16]

### Fixed

- Prevented overlapping asynchronous attack-monitor polls when a database operation exceeds the one-second polling interval.
- Kept attack-monitor polling single-flight so a delayed Aria state-row update cannot accumulate lock waiters and exhaust the Knex connection pool.
- Preserved the existing attack detection, event processing, state tracking, and best-effort error behavior.

### Changed

- Published the Manager image as `4.0.16` and `latest`; both resolve to digest `sha256:641602cd8ee04f8d31b466e95be686fce47d3dd626c1226b9cc87b998da3cba9`.
- Promoted the unchanged VPN agent to matching `4.0.16` and `latest` tags at digest `sha256:4f4c347e6c18ac316b21ff76a00c1f3eba171645fb1ffe9a91bb07d3b20161c7`.
- Updated application, container, installer, Compose, and documentation version metadata to `4.0.16`.

## [4.0.15]

### Fixed

- Fixed VPN sites remaining marked **Connected** after the remote WireGuard server went offline.
- Changed VPN status evaluation to require a handshake within the last three minutes. An interface that remains up with an older handshake now reports **Waiting** instead of a false-positive connection.
- Fixed **Update Now** silently rejecting a confirmed update because the frontend and backend used different request-field naming conventions.
- Fixed in-app upgrades trying to start the replacement Manager before the existing container released ports `80`, `443`, and `8443`.
- Added a Docker-side handover that safely stops the old Manager and VPN agent, starts and health-checks their replacements, and restores the previous pair if startup fails.
- Fixed the VPN agent remaining attached to the replaced Manager container's network namespace during an in-app update.
- Fixed the application showing only its background after an update because the main JavaScript module was loaded twice under different URLs.
- Removed the unintended dark background strip behind the Update Manager title and close button.
- Added visible frontend error feedback when an update request cannot be started.

### Changed

- Published matching `4.0.15` Manager and VPN agent images containing the corrected VPN connection-state behavior.
- Added regression coverage for recent, stale, missing, and interface-down handshake states.
- Republished the `4.0.15` Manager image with the tested in-app handover and frontend-loading corrections; `4.0.15` and `latest` resolve to digest `sha256:28ad5ca15a1c44bb35377cfb2a96b25ee2803e7c561cf9aec502821d5178e209`.

## [4.0.14]

### Major improvement — Multi-site WireGuard VPN Client

- Introduced multi-site VPN management directly in NyxGuard, with independent WireGuard profiles, interfaces, routes, connection state, transfer statistics, handshakes, and connectivity tests for every remote site.
- Promoted VPN Client to a dedicated main-sidebar workspace instead of mixing tunnel operations into Settings.
- Added clear per-site workflows for upload, validation, naming, renaming, connect, disconnect, removal, and private-address testing.
- Added an always-visible connection action for disconnected sites, including a distinct Connect VPN control in the site details and a quick-connect action in the site list.
- Refined Add VPN site into a guided validation workflow with optional naming, immediate file-selection feedback, actionable errors, and clearly active controls.
- Added route and tunnel-address overlap protection so traffic cannot be sent through the wrong remote site.
- Added preflight protection against remote CIDRs that overlap a network already attached to NyxGuard.
- Added safe handling for full-tunnel profiles, DNS directives, and executable WireGuard hooks while preserving NyxGuard's host networking and resolver configuration.

### Security architecture

- Privileged tunnel operations run in a dedicated loopback-only VPN agent with narrowly scoped `NET_ADMIN` and TUN access; the NyxGuard Manager web application remains unprivileged.
- WireGuard private keys remain in a restricted persistent volume and are never returned by the Manager API or displayed in the interface.
- Each site receives an isolated interface and explicit destination routes, with validation before a profile can be stored or activated.

### Operations and documentation

- Published matching Manager and VPN agent images, Compose definitions, installer support, reboot persistence, and in-place upgrade support for version 4.0.14.
- Fixed in-place upgrades leaving the VPN agent attached to the replaced Manager container's stale network namespace; upgrades now recreate the agent and verify it from the Manager before reporting success.
- Preserved stored WireGuard profiles and auto-connect markers in the existing `nyxguard_vpn` volume while recreating the VPN agent.
- Added host capability detection so installations remain operational when optional VPN prerequisites are not yet available.
- Added a comprehensive networking guide for remote-site planning, routing, firewalls, NAT, diagnostics, application publishing, and multi-site deployments.
- Expanded release documentation and in-app guidance for production planning and day-two operations.

## [4.0.13]

### Added
- Published the official `nyxmael/nyxguardmanager:4.0.13` Docker image and updated `latest` to the identical release digest.
- Added an explicit `Expires` attribute alongside `Max-Age` for protected-application session compatibility.

### Changed
- Updated application, container, installer, Compose, and compiled frontend version metadata to `4.0.13`.
- Updated the release image identity to `release-4.0.13` with a `2026-07-13` build date and OCI version label.
- Set the documented protected-application session lifetime to 400 days, the maximum persistent-cookie lifetime supported by current Chromium browsers.
- Kept the legacy `nyxguard_access` cookie valid during migration to avoid invalidating existing sessions unnecessarily.
- Refreshed the public installation guide with 4.0.13 Compose examples and current hardware guidance.

### Fixed
- Fixed successful protected-application logins that could redirect back to the NyxGuard login page after several minutes because subsequent requests arrived without the session cookie.
- Hardened protected-application sessions with a host-only `__Host-nyxguard_access` cookie on HTTPS.
- Added explicit persistent-cookie expiry and cross-site/WebSocket-safe HTTPS cookie attributes.
- Ensured plain HTTP development environments retain the compatible legacy cookie name and `SameSite=Lax` behavior.

### Security
- Bound hardened access cookies to the protected hostname by using the browser-enforced `__Host-` prefix with `Secure` and `Path=/`.

## [4.0.12]

### Added
- Added a fresh Docker release image for `4.0.12`.
- Added the long-window IP Insights hotfix to the published release image.
- Added the latest local UI polish assets for dashboard panels, GlobalGate spacing, theme badges, Event Center controls, settings text backgrounds, and action menus.

### Changed
- Updated production deployment references, Docker Compose examples, installer examples, and local version metadata to `4.0.12`.
- Updated release metadata so the container reports `NPM_BUILD_VERSION=4.0.12`, `NPM_BUILD_COMMIT=release-4.0.12`, and `NPM_BUILD_DATE=2026-05-16`.
- Increased the bounded attack-log request limit used by IP Insights so longer reporting windows can load complete result sets.
- Standardized the Event Center current-version label to match the Settings version pill wording.

### Fixed
- Fixed long-window IP intelligence requests that were capped too low for larger 7-day, 30-day, and longer views.
- Preserved the certificate expiry table display fix in the new release image.
- Fixed several theme and panel consistency issues across modern, AppPage, and legacy menu surfaces.

## [4.0.11]

### Added
- Added a fresh Docker release image for `4.0.11`.
- Added a refreshed NyxGuard GitHub cover image using the new `Wallpaper1.png` artwork.
- Added a compact, release-ready Grafana dashboard JSON with the latest production fixes baked into the app download endpoint.

### Changed
- Updated production deployment references, Docker Compose examples, installer examples, and local version metadata to `4.0.11`.
- Reworked the Grafana attack-range summary pills so the selected range panel follows the active Grafana time picker instead of fixed 7-day or 90-day windows.
- Replaced the old fixed 90-day attack pill with an average-attacks-per-day view for easier sanity checking across selected ranges.
- Rewired the Top Attacked Hosts panel into Top Impacted Hosts (4xx/5xx), using complete per-app 4xx/5xx traffic metrics instead of the narrower attack-event table.
- Refined Grafana range-gating expressions so dashboard panels switch cleanly between 24h, 7d, 30d, and 90d windows.
- Updated README Changelog and Support buttons to match the default NyxGuard dark cyan theme.

### Improved
- Improved Grafana provisioning reliability by keeping the bundled dashboard JSON aligned with the live production dashboard source.
- Improved main dashboard GlobalGate status pill consistency by matching the actual GlobalGate toggle state styling.
- Compacted the main dashboard Decision Stream layout so recent allow/deny traffic is easier to scan.
- Improved the app favicon with a sharper NyxGuard-style mark for browser tabs.
- Improved SSO settings persistence and callback account matching for OIDC/Auth provider flows.

### Fixed
- Fixed Grafana dashboard panels that appeared stuck when changing the time range.
- Fixed misleading Top Attacked Hosts coverage when multiple apps had impacted traffic but no matching attack-event rows.
- Fixed duplicate notification sends for the same alert identity so repeated messages are not emitted for the same IP/event combination until the alert changes.
- Fixed intermittent Grafana "No data" behavior caused by stale or incomplete dashboard/query wiring.
- Fixed bundled Grafana dashboard export so fresh installs and future deployments include the latest production dashboard fixes.
- Fixed SSO save handling for enablement, provider URL, client ID, client secret, and application slug settings.

## [4.0.10]

### Added
- Added a refreshed Docker release image for `4.0.10`.
- Added improved Grafana dashboard coverage for security, application, and host observability views.
- Added Failed Login notification coverage for failed app login attempts, including Discord/webhook delivery with attempted identity, source IP, user agent, and reason.

### Changed
- Updated production deployment references and setup examples to `4.0.10`.
- Refined bundled monitoring assets for cleaner Prometheus/Grafana onboarding.
- Improved release metadata consistency across Docker Compose, installer guidance, and update examples.
- Improved notification channel presentation so saved webhook data stays in the background while event options remain organized.
- Improved Discord notification formatting with cleaner embed-style payloads and safer field formatting.
- Improved email notification setup and test handling for SMTP channels, including TLS behavior and password preservation while editing saved channels.

### Improved
- Enhanced dashboard query compatibility for host CPU, memory, disk, and network telemetry.
- Improved dashboard portability across fresh monitoring installs and existing Prometheus setups.
- Polished operational documentation for faster install, update, and manual Docker Compose workflows.

### Fixed
- Fixed duplicate Failed Login event pills and stray Failed Login checkboxes appearing outside the notification channel form.
- Fixed the built-in Update Manager overlay so upgrade steps, logs, confirmations, and action buttons stay visible above the dashboard instead of being hidden behind the page layout.
- Fixed Update Manager version detection so the app uses the runtime build version before package metadata.
- Fixed Docker image pull/apply behavior in the Update Manager to use published plain Docker tags like `4.0.10` instead of non-existent `v4.0.10` tags.

## [4.0.9]

### Changed
- Updated release references and setup examples to `4.0.9`.
- Improved small UI spacing and alignment details across the NyxGuard management views.
- Polished action controls and status labels for a cleaner, more consistent interface.

### Fixed
- Fixed attack-ban duration changes so switching from the default 24-hour ban to 30-day or permanent updates the active deny rule immediately.
- Cleared cached Threat Activity responses after ban changes so the UI reflects the new ban duration without waiting for stale route cache expiry.
- Disabled duplicate active deny rows for the same IP when a ban is adjusted, preventing old 24-hour rows from continuing to appear in Threat Activity.
- Improved frontend loading after upgrades so the app renders correctly after an asset refresh.
- Unified Certificates table row hover styling so each certificate uses one consistent hover color.
- Improved startup compatibility after NyxGuard Manager branding updates.

## [4.0.7]

### Changed
- Updated release references to `4.0.7`.
- Refined Control Matrix, Cobalt, and shared action-pill styling for better contrast, spacing, and alignment across themes.
- Improved GlobalGate, Traffic Rules, Web Controls, WAF Custom Rules, Threat Activity, IPs & Locations, and Live Traffic control spacing.
- Refined NyxGuard time-window pills and header action buttons so inactive controls stay visually separate and compact across themes.
- Updated Users table search styling so the search icon and input render as one unified field while Add User remains separate.

### Fixed
- Bridged NyxGuard attack monitor detections into Web Threat events so the Web Threat Recent Events panel receives inbound block events from existing protection logs.
- Fixed attack-ban adjustments from the 24-hour autoban flow so 30-day and permanent changes update the active deny rule correctly.
- Fixed IPs & Locations JSON export so it still downloads the current window payload when the result set is empty.
- Improved frontend loading after updates so the app renders fully instead of showing only the background.

## [4.0.5]

### Fixed
- Updated the app-wide runtime, footer, settings, login, and Event Center version markers to `4.0.5`.
- Fixed Event Center Access Logs so access portal login events and access-check denial events are included.
- Expanded the Event Center access-log lookback window to keep older access events visible.
- Improved the Users toolbar spacing so search and Add User controls no longer crowd each other.
- Fixed duplicate Community links in the sidebar preferences area.
- Refined sidebar action links so Support and Community remain visible and aligned without opening preferences.
- Replaced plain sidebar navigation icons with richer NyxGuard-styled icon tiles.
- Tightened sidebar navigation spacing so the upgraded icons do not force unnecessary sidebar scrolling.
- Removed the visible grid texture from the Premium Nyx background while preserving the dark cyan color depth.
- Improved Nyx Cobalt sidebar color coverage and account dropdown contrast.
- Scoped theme-specific account dropdown color fixes so other themes keep their own palette while retaining the dropdown stacking fix.

## [4.0.4]

### Fixed
- Improved bundled UI compatibility for the `4.0.4` release.

## [4.0.3]

### Fixed
- Fixed the built-in Update Manager modal so all update steps and options remain visible on shorter viewports.
- Made the update dialog top-aligned and scrollable, with viewport-height fallback handling for browsers without dynamic viewport unit support.
- Updated the bundled UI version marker to show `4.0.3`.

## [4.0.2]

### Fixed
- Improved the release update flow for tagged installs.
- Refreshed NyxGuard attack log and attack monitor handling with the latest `4.0.2` fixes.
- Kept temporary allow/deny rules out of active-ban API results after expiry.
- Preserved private/internal and trusted-self source ranges from automatic ban actions.

## [4.0.1]

### UI
- Replaced the sidebar Discord entry with a standard `Community` menu item.
- The new `Community` link opens `https://community.nyxcloud.ro/`.

## [4.0.0]

### Distribution
- NyxGuard Manager is now distributed exclusively as a prebuilt Docker image (`nyxmael/nyxguardmanager`) from Docker Hub.
- `install.sh` auto-detects the latest published semver tag from Docker Hub and pulls the image directly — no source code is deployed to end-user servers.
- `update.sh` detects the current running tag, fetches the latest published tag from Docker Hub, compares versions, prompts for confirmation, and applies the update in-place without removing Docker volumes (DB, config, and certificates are fully preserved).
- Systemd unit (`nyxguardmanager.service`) is automatically installed and enabled by `install.sh` for reboot persistence.
- `.env` with strong random passwords is generated automatically on first install if not already present.

### Security Layer — NyxGuard

#### WAF & Custom Rules
- WAF custom rule management: create, edit, reorder, enable/disable, and delete custom Nginx/Lua rules via the UI.
- Rules are applied live to Nginx without a full restart.
- Per-rule enable/disable toggle with instant propagation.

#### Web Controls Policy Engine
- Web Controls policy engine with full versioning: create, activate, and rollback policy versions.
- Effective-policy visibility: view the currently active policy vs. the draft.
- Rollback to any previous policy version from the UI.

#### Auth Bypass Hardening
- Per-proxy auth bypass toggle: enable or disable auth bypass protection per proxy host.
- Global master toggle in GlobalGate for auth bypass across all protected apps.
- Bidirectional sync: global toggle changes reflect per-app state; per-app overrides are respected independently.
- Auth bypass defaults to OFF on fresh installs.

#### GlobalGate Shieldwall
- Global master toggles for Bot Defence, DDoS Shield, SQL Shield, and Auth Bypass — applied across all protected apps simultaneously.
- Partial badge indicator: shows when some apps differ from the global state.
- Save/Reset feedback on GlobalGate controls.

#### SQL Shield (SQLi Protection)
- Global master toggle and per-app toggle for SQL injection protection.
- Nginx/Lua-based request scoring: inspects URI, query-string keys/values, and request bodies (JSON, form, text).
- Recursive JSON key/value inspection to resist obfuscation.
- Hard block (403) at threshold; rolling IP correlation for probe-pattern bans.
- Configurable tunables: threshold, max body size, probe window, and probe ban score.

#### Bot Defence & DDoS Shield
- Per-proxy and global toggles for Bot Defence and DDoS Shield.
- Auto-ban tuning for DDoS, bot, and failed-login patterns (configurable thresholds and ban durations).

#### Attacks Center
- Centralized attack stream: SQLi, Bot, DDoS, and AuthFail events with per-IP counters and last-seen timestamps.
- IP ban actions directly from the Attacks table: 24h, 30d, or permanent ban.
- Time window selector (1d / 7d / 30d) with auto-refresh.
- Sortable columns (IP, type, count, last seen) and filter bar (IP search, type filter, min-count filter).
- Clear logs action scoped to the selected time window.

#### IPs & Locations
- IP activity table with time windows: 15m, 1h, 1d, 7d.
- GeoIP country attribution per IP (MaxMind GeoLite2, IP2Location, or Cloudflare header).
- Sortable columns across all columns.
- GeoIP database management: manual upload (MaxMind or IP2Location `.mmdb`) or auto-update via MaxMind credentials.
- JSON export of the current IP table.
- Log retention controls.

#### Traffic Analytics
- Live traffic table with per-request and per-host RX/TX byte counters.
- Time windows: live, 1h, 1d, 7d, 30d.
- Sortable traffic log and sortable host summary table.
- Country column per request entry.

#### Rules Engine
- Allow/deny rules by IP, CIDR range, or Country (ISO code).
- Optional expiry per rule.
- Enable/disable individual rules without deleting them.

### Operations & Integrations

#### Event Center
- Centralized event log for operational, security, and change activity streams.
- Category filters (all / security / operational / change) and clear actions per category.
- Per-event severity indicators (critical, high, medium, info).

#### Notification Channels
- Webhook, Slack, and Email notification channels.
- Per-channel event-type selection (attack detected, ban applied, policy change, etc.).
- Test-send from the UI to verify channel configuration.

#### Integrations (Prometheus / Grafana)
- Token-based metrics endpoint compatible with Prometheus scraping.
- Metrics include: attack counters by type and window, traffic totals, active host count, and protection status.
- Integration tokens with rotation support.
- Ready-to-import Grafana dashboard JSON provided: panels for attack counters (24h/7d/30d/90d windows), traffic RX/TX, active hosts, and protection status per app.
- Full setup guide available at https://nyxcloud.ro/nyxguard/install.html

#### Update Manager
- Built-in Update Manager in the UI: check for new versions, view changelog, and apply updates.
- "What's New" acknowledgement flow on first login after an update.

#### SSO (OIDC)
- SSO support via OIDC-compatible providers (Authentik and compatible auth providers).
- SSO login button on the login page; callback handled server-side.
- Users must have a matching local account (same email) before SSO login is permitted.
- CSRF-protected state store for the SSO flow.

#### LAN Access Controls
- IP/CIDR and MAC address allow-rules for the admin UI (port 8443).
- ARP-assisted host discovery to identify LAN devices for rule creation.
- Self-lockout prevention: LAN Access management routes are always exempt from MAC enforcement.
- Lockout warning when no active rules exist with LAN Access enabled.

### Proxy & Certificate Management
- Proxy Hosts (HTTP) (HTTPS)
- Per-host SSL controls, access policies, advanced Nginx config, and custom locations.
- Let's Encrypt certificates via HTTP-01 and DNS challenge (multiple DNS providers supported).
- Access Lists, Users/Roles, and full audit logging.
- Setup wizard for first-run configuration.

### Login & Account Security
- Password recovery via recovery code: users can request a recovery code and reset their password without admin intervention.
- Two-factor authentication (2FA/TOTP) support for user accounts.
- Login page SSO button alongside standard credentials form.
- Timing-safe credential validation to resist enumeration attacks.
- Local SVG initials avatar (no external avatar requests).

### Dashboard & Observability
- NyxGuard main dashboard: live service posture, active host count, protection status badges, and decision stream.
- Defense Controls panel: bulk enable/disable WAF, Bot Defence, and DDoS Shield across all apps.
- Apps Overview: connected apps with per-app protection status.
- IP Intelligence panel: top countries, blocked rate, request totals.
- Host resource metrics: CPU, RAM, disk used/free/total.
- Container metrics: app container CPU, RAM, NET I/O, and BLOCK I/O.

### Themes
- 12 built-in themes: Nyx Cobalt, Control Matrix (Premium), Ember Forge, Forest Core, Midnight Steel, Oceanic Pulse, Crimson Noir, Frost Glyph, Velvet Singularity, Cobalt Eclipse, Obsidian Guard, Void Black.
- Theme is persisted and applied before first paint (no flash of unstyled content on page load or refresh).
- Theme switcher accessible from the sidebar.

### Infrastructure & Quality
- Startup time improvements: certbot site-packages persisted across restarts; IPv6 configuration skipped when unchanged.
- Exponential backoff on backend startup retry (capped at 60s).
- nginx default proxy timeout 60s; long-running paths keep 15m timeout.
- CSP header added to the nginx config.
- Integration tokens use 256-bit entropy with timing-safe comparison.
- API rate limiter uses per-user+IP composite key.
- Poll intervals for attack monitor and web threat monitor configurable via `NYXGUARD_POLL_INTERVAL_MS`.

---

## [3.0.4]

### Added
- NyxGuard dashboard host observability block with live host metrics: CPU usage, RAM usage, HDD used/free/total.
- NyxGuard dashboard container observability block with live app-container metrics: CPU, RAM usage, RSS, NET I/O, and BLOCK I/O.
- Expanded theme catalog to 8 distinct themes, with Nyx Aurora preserved as the default for fresh installs.

### Fixed
- Host resources data path: restored backend system metrics reporting and container metrics collection.
- Theme consistency: applied token-based button gradients per active theme across dashboard controls and action buttons.
- Dropdown/readability regressions: improved select and dropdown contrast to avoid white-on-white text in themed views.
- Theme persistence and runtime updates: stabilized global query/theme behavior so dashboard metrics refresh without manual page reload.

### Tweaks
- Refined theme naming and palette separation for clearer visual identity between themes.
- Improved attacks view visual language (theme-adaptive attack card/pills/select controls) while keeping readability high.

## [3.0.3]

### Changed
- UI/UX polish: refined left sidebar density and spacing (more compact, more readable).
- UI/UX polish: made the left sidebar background fully transparent so the dashboard gradient shows through.
- UI/UX polish: applied a consistent glass palette across cards, tables, dropdowns, and form controls.
- Header branding: updated the top-center wordmark styling to be compact and clean.
- Login branding: updated the login header branding to match the global header palette.
- Navigation copy: renamed GlobalGate menu entry to **GlobalGate Shieldwall**.

## [3.0.2]

### Changed
- Container hardening: removed remaining system Python wheel packages to further reduce reported CVEs.

## [3.0.1]

### Changed
- Container hardening: reduced shipped CVE surface by removing runtime-unneeded tooling.

## [3.0.0]

### Added
- NyxGuard GlobalGate Security Layer: expanded global protection controls and tuning options.
- NyxGuard Attacks: attacks visibility and controls (including IP ban actions).
- Expanded install validation: confirmed working installs on Ubuntu 22, Ubuntu 24, Debian 12, and Debian 13.
- SQL Shield Protection (SQL Injection Shield) with global and per-app toggles.
- Attack event persistence: nyxguard_attack_event and nyxguard_attack_state tables.
- DDoS, Bot, and Failed-login auto-ban tuning stored in settings.
- Auth bypass controls: global setting and per-app setting.

### Changed
- UI navigation: redesigned into a left sidebar layout.
- Sidebar menu structure: flattened NyxGuard and Hosts sections into full menu items.
- Product requirements: updated minimum disk guidance to 40 GB for small installs.

### Fixed
- Real client IP handling behind proxies/CDNs (including Cloudflare).
- Multiple security hardening and stability fixes across backend routing and NyxGuard modules.

## [2.0.5]

### Added
- Live Traffic: new windows Last 7d and Last 30d.
- Traffic analytics: per-request and per-host RX/TX byte counters.
- NyxGuard dashboard: RX/TX totals and per-host RX/TX columns in the Active Hosts table.
- NyxGuard dashboard: Geo Source badge reflects installed GeoIP databases.

### Changed
- Version display (login + footer): now shows only the current version.
- Access log format: includes Rx and Tx fields for traffic aggregation.

## [2.0.4]

### Fixed
- GeoIP: prevent nginx config errors when only one GeoIP provider is installed.

## [2.0.3]

### Changed
- GeoIP auto-update: avoid re-downloading MaxMind databases on frequent restarts.
- GeoIP: added support for uploading an IP2Location .mmdb as a fallback country database.

## [2.0.2]

### Changed
- Container image publishing: installs now pull nyxmael/nyxguardmanager by default.
- Security: rebuilt the Docker image on the latest upstream base to pick up upstream patches.
- Security: rebuilt cert-prune from source during image build.

## [2.0.1]

### Added
- NyxGuard dashboard: IP Intelligence insights panel.
- NyxGuard dashboard: Apps Overview panel with connection and protection status.
- NyxGuard dashboard: Decision Stream with live allow/deny events and JSON export.
- NyxGuard Traffic page: live/recent traffic table with country column.
- NyxGuard Defense Controls: bulk enable/disable for WAF, Bot Defense, and DDoS Shield.
- IPs & Locations page: additional time filters and JSON export.
- Users: profile avatar upload/remove for user accounts.
- update.sh: in-place updater for existing installs.

### Changed
- NyxGuard dashboard layout: reorganized cards and tightened Defense Controls spacing.

### Fixed
- NyxGuard dashboard: Apps Overview no longer shows empty when proxy hosts exist.
- NyxGuard dashboard: IP Intelligence no longer stays empty when IP activity exists.
- NyxGuard rules: IP rule creation works correctly.
- NyxGuard bulk toggles: fixed WAF bulk endpoint routing.

## [2.0.0]

### Added
- Initial NyxGuard Manager v2.0.0 release.

---

> **Community & Support**
> NyxGuard Manager has a dedicated project website with full documentation, installation guides, feature breakdowns, architecture overview, and observability setup instructions.
> - Website & Docs: https://nyxcloud.ro/nyxguard
> - Install guide: https://nyxcloud.ro/nyxguard/install.html
> - Discord: join via the support link on the website for community help, feature requests, and release announcements.
> - Docker Hub: https://hub.docker.com/r/nyxmael/nyxguardmanager

<!-- NyxGuard Manager v4.0.0 -->
