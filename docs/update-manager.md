# Update Manager

**The new progress and maintenance experience starts with upgrades initiated after 6.0.8 is installed.** The 6.0.7 web updater still runs the first upgrade to 6.0.8. Expect management access and proxy traffic to be interrupted. Keep host console access available.

## Plan the upgrade

Read the [upgrade procedure](upgrade-6.0.8.md), take an independent backup and reserve a maintenance window. Use a recent administrator sign-in with settings write permission. Open **Settings → Update Manager**, review the stable version and release notes, and confirm only when ready. The host checks the release manifest, registry digest, platform and image identity. A failed check blocks installation. Cleanup and upgrade operations share a lock.

## Follow the work

The host terminal and Update Manager report the active stage. Docker can report individual layers without a reliable total. Image size is not a prediction of network traffic. A missing total or speed can be normal.

The updater stops writers before taking the database snapshot and cold backup. Archive creation, extraction, hashing and comparisons report progress. Hashing can overlap extraction. The updater still compares the archive with both the extracted copy and the original data. Allow time and free space for verification.

## Stay connected

For supported upgrades started from 6.0.8, the approving browser can follow a read-only HTTPS status page at the existing management address while Manager is stopped. A brief interruption is possible at each handover. Protected proxy traffic is unavailable while services are stopped.

Use the same browser profile, direct HTTPS address and client IP. The temporary page needs a usable certificate and a single supported management binding. It cannot transfer MAC-only management authorization. If your access depends on a MAC rule, follow progress on the host and reconnect after Manager returns. Keep your access restrictions in place.

Temporary access is bound to the approving browser, host and peer. It expires with the authorizing token or after one hour, whichever comes first. The stopped database cannot process session revocation checks during this interval. The page cannot initiate updates or change settings.

Refresh or reopen the management address in that browser if needed. The page attempts to reconnect automatically. You may need to sign in again. If the page is unavailable, check the host before retrying.

## Check the result

Review the ten most recent jobs in Update Manager. Slow-operation and possible-stall notices are prompts to investigate. Avoid restarting services or starting another upgrade while work is in progress. Verify the installed version, service health, proxy routes, TLS and any configured VPN. For failures, check whether automatic rollback completed or host recovery is still required. Keep backups and root-only diagnostics until the installation is verified. See [advanced recovery](advanced-recovery.md).
