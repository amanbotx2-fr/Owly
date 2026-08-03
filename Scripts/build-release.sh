#!/bin/bash

# SPDX-License-Identifier: MIT

set -euo pipefail

repository_root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
release_version=$(tr -d '[:space:]' <"${repository_root}/VERSION")
release_name="owly-${release_version}"
build_root="${repository_root}/.build/release-packaging"
artifact_root="${repository_root}/.build/release-artifacts"
stage_root="${build_root}/stage"
package_cache="${OWLY_SWIFTPM_CACHE_PATH:-${repository_root}/.build/swiftpm-cache}"
package_config="${build_root}/swiftpm-config"
package_security="${build_root}/swiftpm-security"
fixed_timestamp="202601010000.00"

if [[ ! "${release_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "VERSION is not a stable semantic version: ${release_version}" >&2
    exit 65
fi

if ! grep -F "public static let version = \"${release_version}\"" \
    "${repository_root}/Sources/StorageCore/OwlyCore.swift" >/dev/null; then
    echo "VERSION and OwlyCore.version do not match." >&2
    exit 65
fi

rm -rf "${build_root}" "${artifact_root}"
mkdir -p \
    "${build_root}" \
    "${artifact_root}" \
    "${stage_root}" \
    "${package_cache}" \
    "${package_config}" \
    "${package_security}"

build_architecture() {
    local architecture=$1
    local scratch_path="${build_root}/build-${architecture}"
    local module_cache="${build_root}/module-cache-${architecture}"

    mkdir -p "${module_cache}"

    CLANG_MODULE_CACHE_PATH="${module_cache}" \
        SWIFTPM_MODULECACHE_OVERRIDE="${module_cache}" \
        swift build \
        --configuration release \
        --disable-sandbox \
        --triple "${architecture}-apple-macosx13.0" \
        --scratch-path "${scratch_path}" \
        --cache-path "${package_cache}" \
        --config-path "${package_config}" \
        --security-path "${package_security}" \
        -Xswiftc -gnone

    local product_directory="${scratch_path}/${architecture}-apple-macosx/release"
    test -x "${product_directory}/owly"
    test -d "${product_directory}/Owly_StorageCore.bundle"

    # The linker omits timestamp-bearing debug symbols so independent builds remain reproducible.
    codesign --force --sign - --timestamp=none "${product_directory}/owly"
    codesign --verify --strict "${product_directory}/owly"
}

prepare_binary_stage() {
    local architecture=$1
    local source_binary=$2
    local source_bundle=$3
    local destination="${stage_root}/${architecture}/${release_name}"

    mkdir -p "${destination}"
    cp "${source_binary}" "${destination}/owly"
    ditto "${source_bundle}" "${destination}/Owly_StorageCore.bundle"
    cp "${repository_root}/LICENSE" "${destination}/LICENSE"
    cp "${repository_root}/README.md" "${destination}/README.md"
    cp "${repository_root}/Scripts/install.sh" "${destination}/install.sh"
    chmod 755 "${destination}/owly" "${destination}/install.sh"
}

normalize_tree() {
    local tree_path=$1
    chmod -R u=rwX,go=rX "${tree_path}"
    find "${tree_path}" -exec touch -h -t "${fixed_timestamp}" {} +
}

create_archive() {
    local tree_path=$1
    local archive_path=$2
    local tree_parent
    local tree_name
    local file_list="${build_root}/archive-files.txt"

    tree_parent=$(dirname -- "${tree_path}")
    tree_name=$(basename -- "${tree_path}")
    (
        cd "${tree_parent}"
        find "${tree_name}" -print | LC_ALL=C sort >"${file_list}"
        COPYFILE_DISABLE=1 tar --no-recursion --no-xattrs -cf - -T "${file_list}"
    ) | gzip -n -9 >"${archive_path}"
}

prepare_source_stage() {
    local destination="${stage_root}/source/${release_name}"

    mkdir -p "${destination}"
    for path in Sources Tests Resources docs examples Scripts Formula .github; do
        ditto "${repository_root}/${path}" "${destination}/${path}"
    done
    for file in \
        Package.swift Package.resolved README.md PRODUCT.md CHANGELOG.md CONTRIBUTING.md \
        SECURITY.md SUPPORT.md CODE_OF_CONDUCT.md LICENSE VERSION .gitignore \
        .swift-format .swiftlint.yml; do
        cp "${repository_root}/${file}" "${destination}/${file}"
    done
}

build_architecture arm64
build_architecture x86_64

arm64_products="${build_root}/build-arm64/arm64-apple-macosx/release"
x86_64_products="${build_root}/build-x86_64/x86_64-apple-macosx/release"

prepare_binary_stage \
    arm64 \
    "${arm64_products}/owly" \
    "${arm64_products}/Owly_StorageCore.bundle"
prepare_binary_stage \
    x86_64 \
    "${x86_64_products}/owly" \
    "${x86_64_products}/Owly_StorageCore.bundle"
prepare_binary_stage \
    universal \
    "${arm64_products}/owly" \
    "${arm64_products}/Owly_StorageCore.bundle"

universal_binary="${stage_root}/universal/${release_name}/owly"
lipo -create \
    "${arm64_products}/owly" \
    "${x86_64_products}/owly" \
    -output "${universal_binary}"
codesign --force --sign - --timestamp=none "${universal_binary}"
codesign --verify --strict "${universal_binary}"
lipo "${universal_binary}" -verify_arch arm64 x86_64

prepare_source_stage

for architecture in arm64 x86_64 universal; do
    normalize_tree "${stage_root}/${architecture}/${release_name}"
    create_archive \
        "${stage_root}/${architecture}/${release_name}" \
        "${artifact_root}/${release_name}-${architecture}-apple-darwin.tar.gz"
done

normalize_tree "${stage_root}/source/${release_name}"
create_archive \
    "${stage_root}/source/${release_name}" \
    "${artifact_root}/${release_name}-source.tar.gz"

(
    cd "${artifact_root}"
    shasum -a 256 \
        "${release_name}-arm64-apple-darwin.tar.gz" \
        "${release_name}-x86_64-apple-darwin.tar.gz" \
        "${release_name}-universal-apple-darwin.tar.gz" \
        "${release_name}-source.tar.gz" >SHA256SUMS
)

echo "Release artifacts written to ${artifact_root}"
