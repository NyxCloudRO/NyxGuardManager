# NyxGuard Manager 6.0.3 — Advanced Traffic Intelligence and Update Manager Reliability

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
