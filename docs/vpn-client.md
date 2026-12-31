# NyxGuard VPN Client networking guide

All network addresses and identities in this guide are illustrative placeholders. Replace them with your own configuration.

NyxGuard Manager 6.0.8 can connect to multiple remote sites as a WireGuard client. Each site has its own interface, routes, status, lifecycle controls, and connectivity test. Remote applications remain private and can be used as NyxGuard Proxy Host upstreams after the tunnel is working.

## Architecture and security boundary

The supported stack uses two compatible images:

- `nyxmael/nyxguardmanager:6.0.8` runs the web application without network-administration privileges.
- `nyxmael/nyxguardmanager-vpn-agent:5.0.2-hardened.1` owns WireGuard operations and receives only `NET_ADMIN` plus `/dev/net/tun`.

The agent shares the manager network namespace but listens only on loopback. Calls are authenticated with a random token stored in a dedicated shared volume. Client private keys stay in the restricted VPN volume and are never returned by the API.

## Required topology

For each remote site, identify:

- the public WireGuard endpoint, such as `vpn.example.net:51820`;
- a unique WireGuard tunnel address for the NyxGuard peer;
- every remote LAN in CIDR notation, such as `192.168.20.0/24`;
- an internal address used for testing, such as the gateway `192.168.20.1`;
- whether the remote gateway will use routed return traffic or source NAT.

An address such as `192.168.20.1` is a host or gateway. The corresponding LAN is normally written as `192.168.20.0/24` and that CIDR is what belongs in `AllowedIPs` or **Remote networks**.

## Example client profile

```ini
[Interface]
PrivateKey = CLIENT_PRIVATE_KEY
Address = 10.90.20.2/32

[Peer]
PublicKey = SERVER_PUBLIC_KEY
Endpoint = vpn.example.net:51820
AllowedIPs = 192.168.20.0/24
PersistentKeepalive = 25
```

Upload one dedicated profile per site and give it a clear name. NyxGuard accepts standard client profiles while applying these safety controls:

- `DNS` entries are ignored so a remote profile cannot replace NyxGuard DNS.
- `PreUp`, `PostUp`, `PreDown`, and `PostDown` commands are blocked.
- Full-tunnel routes (`0.0.0.0/0` or `::/0`) work without remote-network overrides. Optional explicit networks restrict them to split routing. Managed full tunnels keep existing local routes and preserve the original response path for incoming Manager connections. Only one managed full tunnel per IP family can be connected at a time; additional profiles can be stored. Explicit `Table=off` or numbered routing tables retain their manual routing behavior.
- Routes and tunnel addresses may not overlap with another configured site.
- Remote routes may not overlap a network already attached to NyxGuard itself; this protects the Manager, database connectivity, and existing local upstreams from route replacement.

## Remote gateway requirements

A successful WireGuard handshake proves only that both peers exchanged encrypted packets. To reach devices behind the remote gateway, that gateway must also forward traffic between WireGuard and its LAN.

The remote side needs:

1. IP forwarding enabled.
2. Firewall rules allowing traffic between the WireGuard interface and the required LAN.
3. Either a return route to the NyxGuard tunnel network or source NAT on the remote WireGuard gateway.
4. Host firewalls that permit the intended ICMP or application traffic.

Routed return traffic preserves the original tunnel source address and is preferred where the LAN router can carry a route back to it. Source NAT is simpler when the existing LAN router cannot be changed, but remote hosts will see the WireGuard gateway as the source.

## Multiple sites

The remote LAN can use any valid private range—such as `192.168.2.0/24`, `10.40.0.0/16`, or `172.22.5.0/24`—provided that route is unique from the other VPN sites and from networks NyxGuard already uses. The remote site does not need Azure or any particular vendor.

Distinct networks work simultaneously, for example:

| Site | Remote LAN |
| --- | --- |
| Office | `192.168.20.0/24` |
| Warehouse | `192.168.30.0/24` |
| Datacenter | `10.40.0.0/16` |

Overlapping networks cannot be routed safely in the current release. If two sites both advertise `192.168.20.0/24`, Linux has no unambiguous destination-based choice between the tunnels. NyxGuard rejects that configuration instead of risking traffic reaching the wrong site.

Sites with overlapping address space require one of the following before simultaneous use:

- renumber one remote LAN;
- translate one site's LAN to a unique range on its gateway;
- connect only one conflicting site at a time;
- wait for a future design using per-site policy routing or network namespaces/VRFs.

A different public endpoint does not solve an overlapping internal route. The endpoint selects the WireGuard peer; the destination LAN route selects where application traffic travels.

## Connect and test

1. Open **VPN Client** from the main sidebar.
2. Add a VPN site and upload its `.conf` file.
3. If the profile is full-tunnel, enter only the required private CIDRs in **Remote networks**.
4. Select **Connect VPN**.
5. Confirm the interface is up and a recent handshake appears.
6. In **Test this site**, enter an address inside that site's displayed remote networks.
7. Test the actual TCP application port even if ping is blocked by the remote firewall.

The test field deliberately rejects targets outside the selected site's routes. This prevents a diagnostic request from silently using a different tunnel or the host's normal network path.

## Proxy Host upstreams

After the remote application is reachable, configure its private address and port as the Proxy Host upstream. Use the upstream origin only, for example:

```text
http://192.168.20.10:8080
```

Do not add an application path such as `/web` unless that application specifically requires it in the upstream configuration.

The VPN agent shares NyxGuard Manager's network namespace, so nginx uses the installed WireGuard route automatically. No special Proxy Host mode, Docker network, public exposure, or static route inside nginx is required. Scheme, private address, and application port are configured exactly like a local LAN upstream.

## Installation and update

As root, install once or update an existing supported installation:

```bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/install.sh | bash
curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
```

Ordinary sudo users replace `bash` with `sudo bash`. Manager 6.0.8 accepts supported 5.0.0–5.0.17, 6.0.0, 6.0.1, 6.0.2, 6.0.3, 6.0.4, 6.0.5, 6.0.6 and 6.0.7 installations under the published source/schema policy and preserves installed VPN topology. Its compatible Agent is 5.0.2, using the hardened image pinned in the release policy. Historical 4.x major transitions remain in their release runbooks. See [application lifecycle](application-lifecycle.md) for normal upgrades and backups.

### Host TUN prerequisite

The installer uses actual TUN capability, not virtualization vendor, to decide whether to install Agent. It tests read/write access, attempts existing safe guest-side preparation if needed, then tests again. A VM or container with usable TUN follows the normal Agent path. If preparation fails, optional Manager installation may continue with **VPN Agent pending — TUN unavailable**; VPN has not passed readiness.

```bash
test -c /dev/net/tun && (exec 9<>/dev/net/tun)
```

For a confirmed Proxmox LXC, the tested minimal host-side preparation is one device assignment. Verify the target CTID, preserve its current configuration, and use a free device slot:

```bash
pct set <CTID> --dev0 path=/dev/net/tun,mode=0666
```

Keep the LXC unprivileged. Restart only the target guest if needed, then verify actual TUN access inside it and after reboot. This is infrastructure preparation by an authorized administrator; NyxGuard does not obtain hypervisor credentials or change host configuration. For other restricted containers, the host must expose usable TUN; no untested vendor-specific commands are prescribed.

After a Manager-only installation, Agent activation is a separate optional provisioning operation once TUN is usable. Do not reinstall Manager or regenerate its vault/authentication keys. On a standard installation whose supported Compose file already defines `vpn-client-agent`, as root:

```bash
cd /opt/nyxguardmanager
docker compose up -d --no-deps vpn-client-agent
mkdir -p /etc/systemd/system/nyxguardmanager.service.d
cat > /etc/systemd/system/nyxguardmanager.service.d/vpn-agent.conf <<'UNIT'
[Service]
ExecStartPost=/usr/bin/docker compose --project-directory /opt/nyxguardmanager --env-file /opt/nyxguardmanager/.env -f /opt/nyxguardmanager/docker-compose.yml up -d --no-deps --no-recreate vpn-client-agent
UNIT
systemctl daemon-reload
```

This activates the compatible Agent defined by the installation and persists startup without changing Manager or MariaDB. Confirm its health, Manager-to-Agent API availability, configuration persistence and reboot behavior. Customized installations must use their actual Compose directory/unit. The ordinary already-current updater intentionally makes no topology changes; legacy `NYXGUARD_REPAIR_VPN` is not part of the 5.0.13 normal updater.

## Health and troubleshooting

```bash
docker ps --filter name=nyxguard
docker logs --tail=100 nyxguard-manager
docker logs --tail=100 nyxguard-vpn-agent
docker compose --env-file /opt/nyxguardmanager/.env \
  -f /opt/nyxguardmanager/docker-compose.yml ps
```

Common states:

- **Disconnected**: the profile exists but its interface is down.
- **Waiting**: the interface and routes exist, but no handshake was received in the last three minutes.
- **Connected**: the interface is up and the remote peer completed a handshake within the last three minutes.
- **Ping fails with a handshake**: inspect remote forwarding, routes, NAT, NSGs/firewalls, and whether the target permits ICMP.
- **Target outside remote networks**: use an address contained by the selected site's displayed CIDRs or correct that site's profile.
- **Agent unavailable**: confirm usable `/dev/net/tun`, follow the separate Agent activation procedure above, and inspect `nyxguard-vpn-agent` logs. On LXC, configure TUN passthrough on the hypervisor first.

Never include client private keys in screenshots, logs, support tickets, exported diagnostics, or public repositories.

## Supported host systems

See the current [supported operating systems](../README.md#supported-operating-systems), including Ubuntu 26.04 LTS (tested on 26.04.1). VPN requires the host to expose TUN; a restricted LXC guest without that device remains Manager-only.

For a manual restart, restart Manager and then its VPN Agent as a pair. The Agent must join the current Manager network namespace. Check availability through **Settings → VPN Client**, in addition to individual container health.

## VPN Agent recovery

- On hosts with VPN enabled, startup waits for Manager readiness within a bounded window. The startup helper checks that the VPN Agent shares the running Manager’s network namespace, even when both containers report healthy.
- An Agent already stopped at orderly service shutdown stays on hold at the next service start. After an abrupt power loss, the previous intent may be unknown.

### Before retrying an upgrade

- Installation and upgrade use the same startup helper. If a provisioned Agent is stopped, the updater pauses and explains how to inspect it. Once you confirm it should run, use `bash update.sh --resume-vpn-agent` with the 6.0.8 updater, then rerun the normal upgrade. Recovery can reactivate configured networking and does not install a missing Agent.
- Manager-only installations can continue without an Agent. Database schema 51, MariaDB 10.11.20 and VPN Agent 5.0.2-hardened.1 are unchanged.

Check the service journal, Manager health, TUN device and network policy first. Respect intentional stops. Use the installation systemd unit for whole-stack restarts. A direct Manager restart can leave the Agent in the previous network namespace. Set INSTALL_DIR for a nonstandard installation.
