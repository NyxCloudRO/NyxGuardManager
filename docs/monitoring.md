# NyxGuard Manager Security and Infrastructure Monitoring

Dashboard version **2.0.1** for **NyxGuard Manager 6.0.0 with the Dashboard 2.0 integration build** and **6.0.1**. The dashboard was tested with the built-in Prometheus datasource on **Grafana 13.3.2** and **13.4.0**. Host resource panels require your own node_exporter target. Grafana reads Prometheus and never needs the Manager integration token.

## Set up Prometheus

In Manager, open Settings and select Integrations, then Grafana. Use an administrator account to create a dedicated scrape integration. Copy the token when it appears and save it in a read-only secret file accessible to Prometheus with no trailing newline. Rotate the token from the same Manager screen and update the secret file used by Prometheus.

```yaml
scrape_configs:
  - job_name: nyxguard
    scheme: https
    metrics_path: /api/integrations/metrics
    scrape_interval: 30s
    scrape_timeout: 15s
    http_headers:
      X-Integration-Token:
        files: ["/run/secrets/nyxguard_metrics_token"]
    static_configs:
      - targets: ["manager.example.net:8443"]
```

Replace the example hostname and port with your Manager TLS endpoint. Configure `tls_config.ca_file` with the trusted issuing CA if your deployment uses a private CA. Prometheus Target status should show the Manager as up. On a shared Prometheus installation, restrict who can query the datasource because existing telemetry includes application labels and source IPs.

## Import the dashboard

1. Download Dashboard 2.0.1 from the 6.0.1 Grafana integration screen or the 6.0.1 release assets. Use the release file if your Manager is still on a compatible 6.0.0 build.
2. In Grafana, add or select your existing Prometheus datasource. Verify it connects to the Prometheus instance scraping Manager.
3. Open Dashboards, choose New and Import, then upload the downloaded JSON. Select the Prometheus datasource, Manager job and Manager instance in the dashboard.
4. If you collect host metrics, select the matching optional host job and host instance. Host resource graphs use native node_exporter metrics and have separate selectors to prevent mixing a Grafana host with a Manager host.
5. The default Grafana time range is the last 24 hours with a 1-minute refresh. Set the retained event window separately to compare closed event windows. Application and detector selections scope the panels that show those dimensions.

## Interpret the dashboard

Dashboard 2.0.1 organizes the primary panels around service health, security activity, traffic, application protection and infrastructure. Expand **Diagnostics** for source health and technical counts. The protection matrix can show application names from the existing 6.0.0 WAF observations or the 6.0.1 application inventory.

- **Security and threat intelligence** show retained detector records, bounded source and target rankings, retained enforcement observations and active rule configurations. Source IPs can represent shared infrastructure. Detection records can overlap.
- **Ban lifecycle** separates current enabled and unexpired denies from retained creation and expiry observations. Historical completeness depends on collection, retention and available records.
- **Traffic and application protection** show observed HTTP classes, bytes and application configuration. Certificate assignment, global toggles, enabled rules, and observed enforcement are distinct. HTTP errors are traffic outcomes.
- **Infrastructure** uses host node_exporter gauges and byte counters alongside installation-scoped Docker observations. A container CPU reading of 100% is one logical core. Docker working set excludes inactive file cache. Network bytes are attributed once per observed namespace, excluding host mode. Block I/O rates stay per device or container and may overlap at different storage layers.
- **Crawlers and Professional Support** expose safe state codes, known timestamps and verified entitlement class when available. They omit credentials, identifiers and activation details. Verified crawler activity, peer connectivity and per-app runtime protection are shown only when supported by a reliable source.
- **Diagnostics** show observed source availability, sample age and retention gaps, and an application database ledger count. Database and service readiness still depend on the application’s existing checks.

## Troubleshooting

| Symptom | Check |
|---|---|
| Manager target is down | Open Prometheus Targets. Check TLS trust, hostname and port, the metrics path, credential file readability, and the token’s enabled state. |
| Scrape returns 401 | Verify the current integration token and its enabled state. Update the protected secret file after rotation. |
| Grafana shows no data | Select the correct datasource, Manager job and Manager instance. Verify the Manager target in Prometheus. Installation and collector state determine which series are available. |
| Host panel has no data | Select the node_exporter target, then confirm Prometheus can query its CPU, memory, filesystem or device metrics. |
| History has gaps | Check scrape and exporter freshness, source availability, retained history, and Prometheus storage. Series begin when telemetry is collected. |
| Docker data is unavailable | Check the existing installation-scoped integration and monitor readiness. Leave optional panel data unavailable when that interface is absent. |

If you want to compare Dashboard 2.0.0 and 2.0.1 side by side, assign the imported copy a different UID and select the same Manager instance. For an in-place replacement, use the existing UID to keep saved links. Legacy scrape authentication remains supported for upgrades. Use the secret-file configuration for new scrapers.

[Grafana dashboard import](https://grafana.com/docs/grafana/latest/visualizations/dashboards/build-dashboards/import-dashboards/) · [Prometheus scrape configuration](https://prometheus.io/docs/prometheus/latest/configuration/configuration/#scrape_config)

When upgrading a provisioned dashboard, first export the saved definition and back up the provisioning file. Import or provision Dashboard 2.0.1 with the existing Prometheus data source. Preserve the Prometheus storage and existing integration token. Where a mutual TLS adapter is already deployed, verify that it reaches the Manager HTTPS metrics endpoint and trusts that endpoint’s certificate. A 503 from the adapter can indicate an upstream failure even when Prometheus authenticates to the adapter.

Recorded cursor gaps are cumulative signals from the traffic collector. Older builds could count an empty-log cursor reset on multiple polls. The 6.0.1 fix preserves the stored gauge history. Unverified rollup continuity means the retained buckets cannot prove continuous coverage across the selected interval. Treat an absent series as unavailable.
