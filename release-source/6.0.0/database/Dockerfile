FROM mariadb:10.11.20@sha256:aed943ea1f5904cc600bc1459fb25fe09b1a4cf76b6c1ef9a65af57a8b9f1738

ARG NYXGUARD_SOURCE_REVISION
# The official MariaDB image predates Ubuntu's libc update in USN-9730-1.
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    libc6=2.35-0ubuntu3.19 libc-bin=2.35-0ubuntu3.19 \
    && rm -rf /var/lib/apt/lists/*

LABEL org.opencontainers.image.revision="${NYXGUARD_SOURCE_REVISION}" \
      org.nyxguard.database.security-notice="USN-9730-1"
