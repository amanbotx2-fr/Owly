#!/bin/bash

# SPDX-License-Identifier: MIT

set -euo pipefail

repository_root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
release_version=$(tr -d '[:space:]' <"${repository_root}/VERSION")
release_name="owly-${release_version}"
artifact_root="${repository_root}/.build/release-artifacts"
validation_root=$(mktemp -d "${TMPDIR:-/tmp}/owly-release-validation.XXXXXX")

cleanup() {
    case "${validation_root}" in
        "${TMPDIR:-/tmp}"/owly-release-validation.*)
            rm -rf "${validation_root}"
            ;;
    esac
}
trap cleanup EXIT HUP INT TERM

validate_archive_entries() {
    local archive_path=$1
    local archive_name
    local entries_path
    local duplicates_path

    archive_name=$(basename -- "${archive_path}")
    entries_path="${validation_root}/${archive_name}.entries"
    duplicates_path="${validation_root}/${archive_name}.duplicates"

    tar -tzf "${archive_path}" >"${entries_path}"
    LC_ALL=C sort "${entries_path}" | uniq -d >"${duplicates_path}"

    if [[ -s "${duplicates_path}" ]]; then
        echo "Archive contains duplicate entries: ${archive_name}" >&2
        cat "${duplicates_path}" >&2
        exit 1
    fi

    while IFS= read -r archive_entry; do
        case "${archive_entry}" in
            /*)
                echo "Archive contains an absolute path: ${archive_entry}" >&2
                exit 1
                ;;
        esac

        case "/${archive_entry}/" in
            *"/../"*)
                echo "Archive contains a parent-directory component: ${archive_entry}" >&2
                exit 1
                ;;
        esac
    done <"${entries_path}"
}

(
    cd "${artifact_root}"
    shasum -a 256 -c SHA256SUMS
)

for archive_path in "${artifact_root}"/*.tar.gz; do
    validate_archive_entries "${archive_path}"
done

for architecture in arm64 x86_64 universal; do
    destination="${validation_root}/${architecture}"
    mkdir -p "${destination}"
    tar -xzf \
        "${artifact_root}/${release_name}-${architecture}-apple-darwin.tar.gz" \
        -C "${destination}"
    binary="${destination}/${release_name}/owly"
    bundle="${destination}/${release_name}/Owly_StorageCore.bundle"

    test -x "${binary}"
    test -d "${bundle}"
    codesign --verify --strict "${binary}"

    case "${architecture}" in
        arm64)
            lipo "${binary}" -verify_arch arm64
            ;;
        x86_64)
            lipo "${binary}" -verify_arch x86_64
            ;;
        universal)
            lipo "${binary}" -verify_arch arm64 x86_64
            "${repository_root}/Scripts/smoke-test.sh" "${binary}"
            ;;
    esac
done

source_destination="${validation_root}/source"
mkdir -p "${source_destination}"
tar -xzf "${artifact_root}/${release_name}-source.tar.gz" -C "${source_destination}"
test -f "${source_destination}/${release_name}/Package.swift"
test -f "${source_destination}/${release_name}/LICENSE"
test -f "${source_destination}/${release_name}/SECURITY.md"
test -f "${source_destination}/${release_name}/SUPPORT.md"
test -f "${source_destination}/${release_name}/CODE_OF_CONDUCT.md"
test -f "${source_destination}/${release_name}/docs/RELEASE.md"
test -f "${source_destination}/${release_name}/examples/sample-report.html"
test -x "${source_destination}/${release_name}/Scripts/validate-release-readiness.sh"

formula_sha=$(sed -n 's/^[[:space:]]*sha256 "\([[:xdigit:]]*\)"/\1/p' \
    "${repository_root}/Formula/owly.rb")
universal_sha=$(shasum -a 256 \
    "${artifact_root}/${release_name}-universal-apple-darwin.tar.gz" | awk '{print $1}')
test -n "${formula_sha}"
test "${formula_sha}" = "${universal_sha}"

echo "Owly ${release_version} release validation passed."
