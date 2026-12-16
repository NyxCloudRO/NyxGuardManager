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
