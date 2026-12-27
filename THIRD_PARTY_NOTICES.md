# NyxGuard Manager third-party notices

NyxGuard Manager uses independently licensed material. Its [proprietary agreement](LICENSE.md) applies to the original material identified in that agreement. Each third-party component retains its own copyright and license terms, including any rights to obtain source, modify or redistribute that component.

This notice identifies major components and exact license or source references available for the Manager 6.0.4 distribution. It accompanies the [release manifest](release-manifest.json), which identifies the distributed images. Package-level notices also apply.

The [6.0.4 runtime source references](release-source/6.0.1/runtime-sources/README.md) identify versioned inputs and build instructions.

## Manager application and runtime

| Component | Notices and source information |
|---|---|
| Nginx Proxy Manager | [MIT notice](third-party/licenses/nginx-proxy-manager-MIT.txt) and [upstream project](https://github.com/NginxProxyManager/nginx-proxy-manager). |
| Node.js 22.24.0 | [Release license and bundled notices](third-party/licenses/node-v22.24.0.txt) and [versioned source](https://github.com/nodejs/node/tree/v22.24.0). The Node.js notice covers independently licensed bundled code as well as the project itself. |
| React and other frontend dependencies | [React MIT license](https://github.com/facebook/react/blob/main/LICENSE). Bundled dependencies carry their individual terms. The Manager image includes the flag-art MIT notice and Inter font attribution and SIL Open Font License text in the frontend assets. |
| OpenResty 1.31.9.1, NGINX and LuaJIT | [OpenResty release copyright and bundled license notices](third-party/licenses/openresty-v1.31.9.1.txt) and [release source archive](https://openresty.org/download/openresty-1.31.9.1.tar.gz). The separately built GeoIP2 module retains its [versioned license text](third-party/licenses/ngx_http_geoip2_module-3.4.txt). |
| curl 8.24.0 and Expat 2.11.0 | [curl license](third-party/licenses/curl-8.24.0.txt) and [source](https://github.com/curl/curl/tree/curl-8_24_0). [Expat license](third-party/licenses/libexpat-2.11.0.txt) and [source release](https://github.com/libexpat/libexpat/releases/tag/R_2_11_0). The Manager distribution includes locally built libraries, so retained operating-system package metadata can display a different version from the running executable. |
| SQLite and bindings | [SQLite public-domain dedication](https://sqlite.org/copyright.html). The bindings retain their separate licenses, including [better-sqlite3](https://github.com/WiseLibs/better-sqlite3/blob/v12.6.2/LICENSE) and [node-sqlite3](https://github.com/TryGhost/node-sqlite3/blob/v5.1.7/LICENSE). |
| Certbot and backend dependencies | [Certbot](https://github.com/certbot/certbot) is licensed under Apache 2.0. The Python, npm and operating-system dependencies retain their individual terms. See package notices and the licenses distributed with each dependency. |

## Agent and database images

| Component | Notices and source information |
|---|---|
| Hardened VPN Agent | Debian package copyright files include notices for WireGuard tools, nftables, and other system utilities. [WireGuard tools source and license](https://git.zx2c4.com/wireguard-tools/) · [Debian WireGuard tools packaging](https://packages.debian.org/source/bookworm/wireguard). The separate Node.js runtime has the same versioned notices linked above. |
| Custom glibc in Manager and Agent | [Source identification and build recipe](release-source/6.0.0/runtime-sources/README.md) identify the Debian source version, selected backports, input checksums and packaging steps. The library and its accompanying components retain the applicable GNU Lesser GPL and other terms. |
| MariaDB 10.11.20 | [Versioned MariaDB Server source](https://github.com/MariaDB/server/tree/mariadb-10.11.20) and [database package and build details](release-source/6.0.0/database/README.md). MariaDB Server remains under GPLv2. |
| Ubuntu glibc in patched MariaDB | [Exact Jammy source package version](https://launchpad.net/ubuntu/+source/glibc/2.35-0ubuntu3.19) and the [pinned rebuild recipe](release-source/6.0.0/database/Dockerfile). The retained package notices identify the applicable terms. |

## Optional monitoring

Manager supplies an importable dashboard definition and integration guidance. Operators deploy the Prometheus and Grafana services separately, under their respective terms. [Prometheus license](https://github.com/prometheus/prometheus/blob/main/LICENSE) · [Grafana licensing](https://grafana.com/licensing/)

For a third-party notice or source inquiry, use the official contact information published on the [NyxCloud website](https://nyxcloud.ro/). Include the component name, version and image digest so that the request can be matched to the distribution.

## Navigation font

IBM Plex Sans is bundled locally under the [SIL Open Font License 1.1](third-party/licenses/ibm-plex-sans.txt).
