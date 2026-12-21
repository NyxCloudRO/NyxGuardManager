# NyxGuard Manager Security and Infrastructure Monitoring

Dashboard **3.0.0** supports Manager **6.0.1** through **6.0.3** with Prometheus. Host panels require a node_exporter target. Grafana reads Prometheus and never needs the Manager integration token.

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

1. Download Dashboard 3.0.0 from the Manager 6.0.3 integration screen or [release assets](https://github.com/NyxCloudRO/NyxGuardManager/releases/tag/6.0.3). Use the release file on Manager 6.0.1.
2. In Grafana, add or select your existing Prometheus datasource. Verify it connects to the Prometheus instance scraping Manager.
3. Open Dashboards, choose New and Import, then upload the downloaded JSON. Select the Prometheus datasource, Manager job and Manager instance in the dashboard.
4. If you collect host metrics, select the matching optional host job and host instance. Host resource graphs use native node_exporter metrics and have separate selectors to prevent mixing a Grafana host with a Manager host.
5. The default Grafana time range is the last 24 hours with a 1-minute refresh. Set the retained event window separately to compare closed event windows. Application and detector selections scope the panels that show those dimensions.

## Interpret the dashboard

The overview groups platform, protection, traffic and security indicators. The hourly request sparkline uses closed-hour counts. The HTTP donut and stacked history share response-class colors. Enforcement uses red, detections use analytical colors, and traffic uses cyan and blue. The service matrix shows lifecycle, Docker health, telemetry state, CPU, working set, explicit memory limit, restart count and uptime in three rows. Service and scrape timelines show observed states over time.

- **Security and traffic.** Detection categories, confirmed WAF or country enforcement, current deny rules and retained ban audit records have separate displays. Source IP and target details expose the available collector ranks. Application leaders link to the named application filter and the investigation section has complete exported traffic and configuration inventories. Traffic contribution uses all exported apps as the denominator.
- **Infrastructure.** The node exporter determines the OS namespace and resource boundary. Current saturation bars, capacities, load, throughput and device graphs stay separate from Docker container resources. Docker CPU at 100% is one logical core. Metrics marked Fresh do not establish Docker health. The MariaDB schema read is a separate readiness observation. Agent telemetry does not establish tunnel peer connectivity.
- **Data integrity.** The cursor total includes historical repeated empty-reset incidents. The 24-hour difference measures recorded incidents when both samples exist and the gauge has not decreased. Neither reading counts lost requests. The last nonempty committed batch is not a global ingestion watermark. The continuity field stays Unverified wherever the collector cannot establish complete coverage.
- **Time and scope.** The graph range selects captured Prometheus samples. The retained window selects closed Manager observations. Longer graph ranges leave missing and expired periods blank. Datasource, instance, application, detector, node, disk and interface controls remain visible. Manager and node job values are available in dashboard variable settings and through the `var-manager_job` and `var-host_job` URL parameters. Selectors stay scoped to the chosen jobs and datasource.

### Compatibility

| Reading | Manager 6.0.1 | Manager 6.0.2 |
| --- | --- | --- |
| Enabled proxies | Derived from complete exported configuration or an observed empty inventory | Direct exporter count |
| Container lifecycle | Fresh resources establish Running. Other missing states read Unknown. | Direct lifecycle state, with a fresh-resource fallback |
| Docker health | Observed Docker health. Unknown when absent. | Observed Docker health or Unknown |
| Access-list attachment, certificate expiry bands and latest committed batch | Unavailable. Existing certificate counts, 30-day warnings and traffic integrity signals remain accessible. | Available when supplied by the existing sources |
| Historical continuity | Collector-provided status and the actually retained Prometheus samples | Same semantics |

The portable JSON retains UID `nyxguard-monitoring-v2`. For file-provisioned deployments, preserve the existing UID, folder, datasource and site defaults. Archive the active resource and the provider file. Roll back by restoring the provider file atomically and verifying Grafana reloads the same UID and folder. Grafana and Prometheus need no restart for the dashboard update. Use the existing authenticated scrape procedure above.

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

If you want to compare Dashboard 2.0.1 and 3.0.0 side by side, assign the imported copy a different UID and select the same Manager instance. For an in-place replacement, use the existing UID to keep saved links. Legacy scrape authentication remains supported for upgrades. Use the secret-file configuration for new scrapers.

[Grafana dashboard import](https://grafana.com/docs/grafana/latest/visualizations/dashboards/build-dashboards/import-dashboards/) · [Prometheus scrape configuration](https://prometheus.io/docs/prometheus/latest/configuration/configuration/#scrape_config)

When upgrading a provisioned dashboard, first export the saved definition and back up the provisioning file. Import or provision Dashboard 3.0.0 with the existing Prometheus data source. Preserve the Prometheus storage and existing integration token. Where a mutual TLS adapter is already deployed, verify that it reaches the Manager HTTPS metrics endpoint and trusts that endpoint’s certificate. A 503 from the adapter can indicate an upstream failure even when Prometheus authenticates to the adapter.

Recorded cursor gaps are cumulative signals from the traffic collector. Older builds could count an empty-log cursor reset on multiple polls. The 6.0.1 fix preserves the stored gauge history. Unverified rollup continuity means the retained buckets cannot prove continuous coverage across the selected interval. Treat an absent series as unavailable.
