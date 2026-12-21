# NyxGuard Manager 6.0.2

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
