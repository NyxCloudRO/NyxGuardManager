# NyxGuard Manager 6.0.4 — Telemetry Reliability, Adaptive Layout and Secure Application Access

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
