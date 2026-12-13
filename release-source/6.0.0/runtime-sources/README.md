# Runtime source notices

The Manager and hardened VPN Agent include glibc derived from Debian Bookworm glibc `2.36-9+deb12u15` with selected Ubuntu backports. The [build recipe](build-glibc.sh) gives the complete source input URLs, their SHA-256 values, the applied changes and the package build instructions. See the glibc source for the LGPL and other applicable notices.

The [database build notes](../database/README.md) identify the separate Ubuntu Jammy glibc and MariaDB Server sources. Upstream package license and attribution files are retained in the corresponding container.

## Exact source package references

| Distributed component | Source package |
| --- | --- |
| Manager and Agent custom glibc 2.36-9+deb12u15+nyxguard2 | [Debian glibc 2.36-9+deb12u15](https://packages.debian.org/source/bookworm/glibc) and the Ubuntu backport archive identified in the [exact build recipe](build-glibc.sh). The recipe names the source-file changes and their checksums. |
| Database glibc 2.35-0ubuntu3.19 | [Exact Jammy glibc source](https://launchpad.net/ubuntu/+source/glibc/2.35-0ubuntu3.19). |
| Database MariaDB 10.11.20 | [Exact upstream Ubuntu Jammy package source](https://archive.mariadb.org/mariadb-10.11.20/repo/ubuntu/pool/main/m/mariadb/mariadb_10.11.20%2Bmaria~ubu2204.dsc) and the associated source archive in the same directory. |
| Agent WireGuard tools | [Debian wireguard 1.0.20210914-1 source](https://snapshot.debian.org/package/wireguard/1.0.20210914-1/). |
| Agent nftables | [Debian nftables 1.0.6-2+deb12u2 source](https://snapshot.debian.org/package/nftables/1.0.6-2%2Bdeb12u2/). |
| Agent iproute2 | [Debian iproute2 6.1.0-3 source](https://snapshot.debian.org/package/iproute2/6.1.0-3/). |

The [package source index](package-source-index.json) records exact versioned source locations, packaging inputs for local modifications, and the affected image packages. The Manager executes curl 8.24.0 and Node.js 22.24.0. Package records can also identify components carried from the base image.
