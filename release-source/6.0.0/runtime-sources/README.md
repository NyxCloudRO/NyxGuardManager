# Runtime source notices

The Manager and hardened VPN Agent include glibc derived from Debian Bookworm glibc `2.36-9+deb12u15` with selected Ubuntu backports. The [build recipe](build-glibc.sh) gives the complete source input URLs, their SHA-256 values, the applied changes and the package build instructions. See the glibc source for the LGPL and other applicable notices.

The [database build notes](../database/README.md) identify the separate Ubuntu Jammy glibc and MariaDB Server sources. Upstream package license and attribution files are retained in the corresponding container.
