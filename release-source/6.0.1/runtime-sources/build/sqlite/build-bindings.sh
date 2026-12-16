#!/bin/sh
set -eu

source_dir=/native
archive=$source_dir/sqlite-autoconf-3550000.tar.gz
app=/app/node_modules
builder=/usr/lib/node_modules/npm/node_modules/node-gyp/bin/node-gyp.js

test "$(node -p 'process.versions.modules')" = 127
test "$(node -p 'require("/app/node_modules/better-sqlite3/package.json").version')" = 12.6.2
test "$(node -p 'require("/app/node_modules/sqlite3/package.json").version')" = 5.1.7
mkdir /output

# Use each binding's original compile options and JavaScript surface.
tar -xzf "$archive" sqlite-autoconf-3550000/sqlite3.c sqlite-autoconf-3550000/sqlite3.h sqlite-autoconf-3550000/sqlite3ext.h
for source in sqlite3.c sqlite3.h sqlite3ext.h; do
    cp "$source_dir/sqlite-autoconf-3550000/$source" "$app/better-sqlite3/deps/sqlite3/$source"
done

cd "$app/better-sqlite3"
node "$builder" rebuild --nodedir=/usr --python=/usr/bin/python3 --jobs=2
install -m 0644 build/Release/better_sqlite3.node /output/better_sqlite3.node

cd "$app/sqlite3"
cp "$archive" deps/
GYP_DEFINES=sqlite_version=3550000 node "$builder" rebuild --nodedir=/usr --python=/usr/bin/python3 --jobs=2
install -m 0644 build/Release/node_sqlite3.node /output/node_sqlite3.node
