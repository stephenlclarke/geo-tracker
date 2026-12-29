#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
cd .build

verify() {
    local checksum="$1" file="$2"
    printf '%s  %s\n' "$checksum" "$file" | shasum -a 256 -c -
}

version=1.14.1
if [[ ! -f maxmind/lib/libmaxminddb.a || ! -f maxmind/NOTICE ]]; then
    curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 "https://github.com/maxmind/libmaxminddb/releases/download/$version/libmaxminddb-$version.tar.gz" -o maxmind.tar.gz
    verify ca5c87d41339f8bc4daabb53e8a9356b3c995f2d2419b85d7bff823b2ecc252d maxmind.tar.gz
    tar xzf maxmind.tar.gz
    (
        cd "libmaxminddb-$version"
        export MACOSX_DEPLOYMENT_TARGET=14.0
        ./configure --disable-shared --enable-static --prefix="$PWD/../maxmind"
        make -C src -j4 install
        cp include/maxminddb*.h ../maxmind/include/
        cp LICENSE NOTICE ../maxmind/
    ) >maxmind.log
fi

database() {
    local kind="$1" digest="$2" file="$1.mmdb"
    if [[ ! -f "$file" ]] || ! verify "$digest" "$file"; then
        curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 "https://download.db-ip.com/free/dbip-$kind-lite-2026-12.mmdb.gz" -o "$file.gz"
        gzip -dc "$file.gz" >"$file.tmp"
        verify "$digest" "$file.tmp"
        mv "$file.tmp" "$file"
    fi
}

database city dc396b232a99182db699de768ac8348556b8c6a4c7c5b2bd50620c521560a9dd
database asn c9d3c3f57a9dc394e754094f5ff8d596857066efd4a5a862afe817bc97b98f66
