# NyxGuard Manager 6.0.8

**Upgrade compatibility**
An upgrade from 6.0.7 uses the updater already installed on that host. The new progress and maintenance experience is available for subsequent upgrades after 6.0.8 is installed. Plan for downtime, including interruptions to proxy traffic and brief HTTPS handovers. MAC-only access cannot transfer to the temporary page. Docker may omit total download sizes. See the [upgrade guide](https://github.com/NyxCloudRO/NyxGuardManager/blob/6.0.8/docs/upgrade-6.0.8.md).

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
