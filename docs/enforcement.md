# Investigating blocked requests

In Threat Activity, check the detection category, method, sanitized path and client family. Follow the rule identifier where available. A subsequent IP deny can be the consequence of an earlier detection. Historical records may lack the evidence needed to identify the original cause. Restrict access to server logs, which may contain additional sensitive details.

Monitoring mode on an application does not cancel global IP denies. Check Traffic Rules for the rule origin, scope and expiration before changing an application policy. Check manual address and country rules separately. An authenticated bypass for one check does not grant blanket access.

## Country observations in Threat Activity

The country shown beside an IP comes from IP Intelligence access logs for the last 24 hours. Observations can take up to a minute to refresh and the lookup covers up to 50,000 addresses. View Evidence distinguishes this context from the recorded detection. Private, reserved and unknown addresses can lack a country. A CIDR is shown as a network. Neither its first address nor a recent observation proves where a historical request originated.

## Checking effective enforcement

Compare Traffic Rules with the current enforcement state in Threat Activity. Check that the policy is synchronized. A recorded detection can outlive a rule, and a rule can exist without retained detection evidence. A zero count for such a rule says nothing about requests outside the retained history.

Automatic IP bans exclude recognized server addresses. Public address discovery has a time limit and can fail. Check the actual exemption status, especially after an address change. A network rule can still apply to the rest of the range. Manual denies and independent application checks continue to apply.

When correlating public block messages with administrative events, use the deployment timezone and the offset for the event date. Check the deployment clock and timezone before comparing external logs.

## Bot Defence

The old factory client list is recognized as a complete preset. If you need explicit client restrictions, review your custom list. For example, `deny:curl` rejects matching requests with 403 even when a crawler exception would otherwise apply. A client-name match alone does not ban the IP. Custom URI signatures can match query strings.

Keep the built-in endpoint entries and add only the narrow permissions required by your application. For example, use the following entries for a login page and XML-RPC endpoint on one host.

```text
permit-wp shop.example /blog/wp-login.php
permit-wp shop.example /xmlrpc.php
```

The first entry permits GET, HEAD and POST for that login path. The second permits POST only. Other hosts and paths retain their existing policy. Built-in checks examine normalized paths. Eligible ordinary probes count toward a global deny after three events in 60 seconds. Restarting clears the in-memory probe counter. High-confidence matches can escalate immediately. Review unexpected blocks, especially on shared addresses.

## Search visibility

A matching Google crawler identity and fresh verified source range allow limited handling of public GET and HEAD requests. Cloud ownership or a claimed identity alone is insufficient. Independent security controls and explicit administrator restrictions still apply.

A successful Search Console live URL inspection confirms access at that time. Technical eligibility for indexing does not establish that a URL is in the index. Check the indexed result separately. A successful retest cannot establish the cause of an earlier indexing issue or guarantee future indexing or rankings.
