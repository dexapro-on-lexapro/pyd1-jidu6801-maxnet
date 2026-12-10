#!/bin/bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
    printf 'Usage: bash openwrt/build-release.sh IMAGEBUILDER.tar.zst PYD1_PREVIEW2.tar.gz OUTPUT_DIR\n' >&2
    exit 2
fi
project="$(cd "$(dirname "$0")/.." && pwd)"
recipe="$project/openwrt"
imagebuilder="$(realpath "$1")"
base_installer="$(realpath "$2")"
output="$(realpath "$3")"
builder=pyd1-jidu6801-openwrt-builder:25.12.6
asset=pyd1-jidu6801-maxnet-openwrt-25.12.6-preview.1.tar.gz
test -d "$output"
printf '%s  %s\n' 8ce0da1e2fb3d0454ebeb1e3df5705f2145e09ffe6f00d5077c18369719daf83 "$imagebuilder" | sha256sum -c -
printf '%s  %s\n' 41e0c437bdcbd7437c8ea93eb91c07814c0573010d2cf67e591ecfb6049154ed "$base_installer" | sha256sum -c -

job="$(mktemp -d "$(dirname "$output")/work.XXXXXX")"
chmod 755 "$job"
mkdir "$job"/{ram,persistent,files,packages,stock}
cp -a "$recipe/files/." "$job/files/"
tar -xzf "$base_installer" -C "$job/stock"
stock="$job/stock/pyd1-install"
(cd "$stock" && sha256sum -c SHA256SUMS)
mkdir -p "$project/build"
cp "$stock/bin/"{pyd1-stage,pyd1-trial} "$project/build/"
bash "$recipe/ui/prepare.sh" "$job/files" "$job/packages"

if ! docker image inspect "$builder" >/dev/null 2>&1; then
    docker build --platform linux/amd64 --tag "$builder" "$recipe"
fi
docker run --rm --platform linux/amd64 --cpus 2 \
    --mount "type=bind,source=$imagebuilder,target=/imagebuilder.tar.zst,readonly" \
    --mount "type=bind,source=$job/files,target=/opt/pyd1/files,readonly" \
    --mount "type=bind,source=$recipe/packages.txt,target=/opt/pyd1/packages.txt,readonly" \
    --mount "type=bind,source=$job/packages,target=/extra-packages,readonly" \
    --mount "type=bind,source=$job/ram,target=/out" \
    --mount "type=bind,source=$recipe,target=/recipe,readonly" \
    --entrypoint /bin/bash "$builder" /recipe/build-image.sh
docker run --rm --platform linux/amd64 --cpus 2 \
    --mount "type=bind,source=$job/ram,target=/base,readonly" \
    --mount "type=bind,source=$recipe,target=/recipe,readonly" \
    --mount "type=bind,source=$job/persistent,target=/out" \
    --entrypoint /bin/bash "$builder" /recipe/pack-persistent.sh
docker run --rm --platform linux/amd64 --cpus 2 \
    --mount "type=bind,source=$project,target=/project,readonly" \
    --mount "type=bind,source=$job/persistent,target=/persistent,readonly" \
    --mount "type=bind,source=$stock/bin/pyd1_handoff.ko,target=/pyd1_handoff.ko,readonly" \
    --mount "type=bind,source=$output,target=/out" \
    --entrypoint /bin/bash "$builder" /project/openwrt/package-stock.sh \
        /persistent /pyd1_handoff.ko "/out/$asset"
(cd "$output" && sha256sum "$asset" > "$asset.sha256")
printf 'Build artifacts in %s\n' "$output"
