#!/bin/sh
set -eu

tar -xzf openresty.tar.gz
tar -xzf geoip2.tar.gz
module="$(pwd)/ngx_http_geoip2_module-3.4"
cd openresty-1.31.9.1
git apply /tmp/nyx-access-password.patch

./configure \
	--prefix=/etc/nginx \
	--sbin-path=/usr/sbin/nginx \
	--modules-path=/usr/lib/nginx/modules \
	--conf-path=/etc/nginx/nginx.conf \
	--pid-path=/var/run/nginx.pid \
	--lock-path=/var/run/nginx.lock \
	--error-log-path=/var/log/nginx/error.log \
	--http-log-path=/var/log/nginx/access.log \
	--http-client-body-temp-path=/var/cache/nginx/client_temp \
	--http-proxy-temp-path=/var/cache/nginx/proxy_temp \
	--http-fastcgi-temp-path=/var/cache/nginx/fastcgi_temp \
	--http-uwsgi-temp-path=/var/cache/nginx/uwsgi_temp \
	--http-scgi-temp-path=/var/cache/nginx/scgi_temp \
	--user=nginx --group=nginx \
	--with-cc-opt=-O2 --with-compat --with-threads --without-pcre2 \
	--with-http_addition_module --with-http_auth_request_module --with-http_dav_module \
	--with-http_flv_module --with-http_gunzip_module --with-http_gzip_static_module \
	--with-http_mp4_module --with-http_random_index_module --with-http_realip_module \
	--with-http_secure_link_module --with-http_slice_module --with-http_ssl_module \
	--with-http_stub_status_module --with-http_sub_module \
	--with-http_v2_module --with-http_v3_module \
	--with-mail --with-mail_ssl_module \
	--with-stream --with-stream_realip_module --with-stream_ssl_module \
	--with-stream_ssl_preread_module --add-dynamic-module="$module"

make -j4
make install DESTDIR=/output
