# NyxGuard Manager 6.0.7 — Security enforcement accuracy, timezone consistency and interface refinements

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
