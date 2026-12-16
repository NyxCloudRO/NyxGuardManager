#!/bin/sh
set -eu

build() {
    backend=$1
    mkdir "$backend"
    tar -xf /native/curl.tar.xz --strip-components=1 -C "$backend"
    cd "$backend"

    if [ "$backend" = gnutls ]; then
        # Existing Debian consumers were linked to the GnuTLS-specific ABI.
        sed -i 's/^CURL_@CURL_LIBCURL_VERSIONED_SYMBOLS_PREFIX@@CURL_LIBCURL_VERSIONED_SYMBOLS_SONAME@/CURL_GNUTLS_3/' lib/libcurl.vers.in
        sed -i 's/^libcurl_la_LDFLAGS = /libcurl_la_LDFLAGS = -release gnutls /' lib/Makefile.in
        set -- --with-gnutls --without-openssl
    else
        set -- --with-openssl --without-gnutls
    fi

    ./configure "$@" --disable-static --disable-docs --disable-manual \
        --enable-versioned-symbols --enable-ldap --enable-ldaps \
        --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt --with-ca-path=/etc/ssl/certs \
        --with-gssapi --with-nghttp2 --with-libssh2 --with-libpsl --with-libidn2 \
        --with-zlib --with-brotli --with-zstd
    make -j2

    if [ "$backend" = gnutls ]; then
        install -m 0644 lib/.libs/libcurl-gnutls.so.4 /output/libcurl-gnutls.so.4
        readelf -d /output/libcurl-gnutls.so.4 | grep -Eq 'SONAME.*\[libcurl-gnutls\.so\.4\]'
        readelf -V /output/libcurl-gnutls.so.4 | grep -q 'Name: CURL_GNUTLS_3'
    else
        install -m 0644 lib/.libs/libcurl.so.4 /output/libcurl.so.4
        install -m 0755 src/.libs/curl /output/curl
        readelf -V /output/libcurl.so.4 | grep -q 'Name: CURL_OPENSSL_4'
    fi
}

mkdir /output
( build openssl )
( build gnutls )
