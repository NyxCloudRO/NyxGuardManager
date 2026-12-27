# NyxGuard Manager 6.0.5 — Service recovery, dashboard stability and storage management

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
