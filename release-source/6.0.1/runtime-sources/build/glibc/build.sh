#!/bin/sh
set -eu

export DEBIAN_FRONTEND=noninteractive
export DEB_BUILD_OPTIONS='nocheck parallel=4'
export DEB_BUILD_PROFILES=nobiarch

apt-get -qq update
apt-get install -y --no-install-recommends \
    autoconf bison build-essential ca-certificates curl debhelper file gawk gettext gperf \
    libaudit-dev libcap-dev libgd-dev libselinux1-dev linux-libc-dev netbase \
    patchutils python3 quilt rdfind symlinks

work=$(mktemp -d)
cd "$work"
debian_security=https://deb.debian.org/debian-security/pool/updates/main/g/glibc
debian_version=2.36-9+deb12u15
package_version=${debian_version}+nyxguard2

fetch() {
    filename=$1
    url=$2
    checksum=$3
    curl --fail --silent --show-error --location --retry 3 --max-time 120 --output "$filename" "$url"
    printf '%s  %s\n' "$checksum" "$filename" | sha256sum --check
}

fetch glibc_2.36.orig.tar.xz \
    https://deb.debian.org/debian/pool/main/g/glibc/glibc_2.36.orig.tar.xz \
    a543c02070d46ccaf866957efd13f10c924daa74c86a90a0254db09a92a708ee
fetch "glibc_$debian_version.dsc" "$debian_security/glibc_$debian_version.dsc" \
    9990603d1c3cb9c732d6a78d47f01311cf6b874db1bb859f74744ab8033a6500
fetch "glibc_$debian_version.debian.tar.xz" "$debian_security/glibc_$debian_version.debian.tar.xz" \
    d1c14cfb165f1c81f5adf11a8bc49f51362ca476ff411f7569401c57e0677ed1
fetch ubuntu-backports.tar.xz https://launchpadlibrarian.net/870634515/glibc_2.35-0ubuntu3.14.debian.tar.xz \
    670206faef3f6baa3bbee01128c2a496d6aa5559c636fc6809ff111b2fd73ef4

dpkg-source -x "glibc_$debian_version.dsc" source
cd source

# Bookworm uses its native binutils package for this same-architecture build.
sed -i 's/binutils-for-host (>= 2\.38)/binutils (>= 2.38)/g' debian/control debian/control.in/main

backport_source() {
    advisory=$1
    source_file=$2
    upstream_patch="$work/$advisory.patch"
    tar -xOJf "$work/ubuntu-backports.tar.xz" "debian/patches/$advisory.patch" > "$upstream_patch"
    filterdiff -i "*/$source_file" "$upstream_patch" > "debian/patches/$advisory.nyxguard.patch"
    test -s "debian/patches/$advisory.nyxguard.patch"
    printf '%s.nyxguard.patch\n' "$advisory" >> debian/patches/series
}

backport_source CVE-2026-5450 stdio-common/vfscanf-internal.c
backport_source CVE-2026-5928 libio/wgenops.c

cat > debian/changelog.new <<EOF
glibc ($package_version) bookworm-security; urgency=medium

  * Backport the production fixes for CVE-2026-5450 and CVE-2026-5928.

 -- NyxGuard Build <build@nyxguard.invalid>  Fri, 11 Dec 2026 10:00:00 +0000

EOF
cat debian/changelog >> debian/changelog.new
mv debian/changelog.new debian/changelog
dpkg-buildpackage -B -uc -us

mkdir /output
for component in libc6 libc-bin libc-dev-bin libc6-dev; do
    cp "../${component}_${package_version}_$(dpkg --print-architecture).deb" "/output/$component.deb"
done
