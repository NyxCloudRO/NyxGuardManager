# Patched MariaDB 10.11.20

This amd64 image starts with the digest-pinned official MariaDB 10.11.20 Ubuntu Jammy image. The rebuild installs Ubuntu's `libc6` and `libc-bin` at `2.35-0ubuntu3.19`. The MariaDB server and gosu binary hashes match the pinned upstream image.

- MariaDB Server source, license and supplied Debian packaging are maintained by [MariaDB Server](https://github.com/MariaDB/server/tree/mariadb-10.11.20).
- Base image packaging is maintained by [MariaDB Docker](https://github.com/MariaDB/mariadb-docker). The exact base digest, package pins and additional build commands are in the [Dockerfile](Dockerfile).
- The Ubuntu glibc source for the installed version is at [Launchpad](https://launchpad.net/ubuntu/+source/glibc/2.35-0ubuntu3.19). Package license and copyright notices remain in the image under `/usr/share/doc`.

Use the database reference in the [release policy](../internal/release-policy.json) with Manager 6.0.0.
