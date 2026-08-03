#!/bin/bash

# SPDX-License-Identifier: MIT

set -uo pipefail

repository_root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
release_version=$(tr -d '[:space:]' <"${repository_root}/VERSION")
validation_root="${repository_root}/.build/release-readiness"
log_root="${validation_root}/logs"
module_cache="${validation_root}/module-cache"
package_cache="${repository_root}/.build/swiftpm-cache"
package_config="${validation_root}/swiftpm-config"
package_security="${validation_root}/swiftpm-security"
symbol_scratch="${validation_root}/symbol-build"
results=()
failures=0

rm -rf "${validation_root}"
mkdir -p \
    "${log_root}" \
    "${module_cache}" \
    "${package_cache}" \
    "${package_config}" \
    "${package_security}"

swift_environment=(
    env
    "CLANG_MODULE_CACHE_PATH=${module_cache}"
    "SWIFTPM_MODULECACHE_OVERRIDE=${module_cache}"
)

swiftpm_options=(
    --disable-sandbox
    --cache-path "${package_cache}"
    --config-path "${package_config}"
    --security-path "${package_security}"
)

run_check() {
    local identifier=$1
    local label=$2
    shift 2
    local log_file="${log_root}/${identifier}.log"

    printf 'RUN   %s\n' "${label}"
    if (cd "${repository_root}" && "$@") >"${log_file}" 2>&1; then
        results+=("PASS|${identifier}|${label}")
    else
        results+=("FAIL|${identifier}|${label}")
        failures=$((failures + 1))
    fi
}

check_version_alignment() {
    [[ "${release_version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
    grep -F "public static let version = \"${release_version}\"" \
        Sources/StorageCore/OwlyCore.swift >/dev/null
    grep -F "/v${release_version}/owly-${release_version}-universal-apple-darwin.tar.gz" \
        Formula/owly.rb >/dev/null
    grep -F "assert_equal \"${release_version}\\n\"" Formula/owly.rb >/dev/null
    test -f "docs/releases/v${release_version}.md"
    grep -F "## [${release_version}]" CHANGELOG.md >/dev/null
    grep -F "Owly v${release_version} is ready for public publication." README.md >/dev/null
    grep -F "default: v${release_version}" .github/workflows/release.yml >/dev/null
    grep -F "git tag -a v${release_version} -m \"Owly v${release_version}\"" \
        docs/RELEASE_CHECKLIST.md >/dev/null
    formula_sha=$(sed -n 's/^[[:space:]]*sha256 "\([[:xdigit:]]*\)"/\1/p' Formula/owly.rb)
    [[ "${formula_sha}" =~ ^[0-9a-f]{64}$ ]]
    [[ "${formula_sha}" != "0000000000000000000000000000000000000000000000000000000000000000" ]]
    if rg -n -i 'release[ -]candidate|screenshot placeholder|temporary release notes|draft wording' \
        README.md SECURITY.md docs/INSTALLATION.md docs/screenshots docs/releases/v2.0.0.md; then
        return 1
    fi
}

generate_symbol_graphs() {
    rm -rf "${symbol_scratch}"
    "${swift_environment[@]}" swift package \
        "${swiftpm_options[@]}" \
        --scratch-path "${symbol_scratch}" \
        dump-symbol-graph \
        --minimum-access-level public
    find "${symbol_scratch}" -name '*.symbols.json' -type f -print -quit | grep -q .
}

audit_implementation_markers() {
    if rg -n '\b(TODO|FIXME)\b' Sources Tests Package.swift; then
        return 1
    fi
}

run_check version "Version alignment" check_version_alignment
run_check debug-build "Debug build" \
    "${swift_environment[@]}" swift build "${swiftpm_options[@]}"
run_check release-build "Release build" \
    "${swift_environment[@]}" swift build --configuration release "${swiftpm_options[@]}"
run_check tests "Test suite" \
    "${swift_environment[@]}" swift test "${swiftpm_options[@]}"
run_check swiftlint "SwiftLint strict" \
    swiftlint lint --strict --quiet --cache-path "${validation_root}/swiftlint-cache"
run_check swift-format "swift-format strict" \
    swift format lint --recursive --strict Sources Tests Package.swift
run_check symbol-graphs "Public symbol graphs" generate_symbol_graphs
run_check markdown "Markdown and local links" \
    ruby Scripts/validate-markdown.rb "${repository_root}"
run_check rule-resources "JSON rules and duplicate audit" \
    ruby Scripts/validate-rule-resources.rb "${repository_root}"
run_check benchmarks "Release benchmarks" \
    "${swift_environment[@]}" swift test \
        --configuration release \
        --filter PerformanceTests \
        "${swiftpm_options[@]}"
run_check whitespace "Git whitespace audit" git diff --check
run_check markers "TODO/FIXME audit" audit_implementation_markers

printf '\nOwly v%s Release Readiness\n' "${release_version}"
printf '%s\n' '----------------------------------------'
for result in "${results[@]}"; do
    status=${result%%|*}
    remainder=${result#*|}
    label=${remainder#*|}
    printf '%-5s %s\n' "${status}" "${label}"
done
printf '%s\n' '----------------------------------------'
printf 'Checks: %d  Passed: %d  Failed: %d\n' \
    "${#results[@]}" \
    "$((${#results[@]} - failures))" \
    "${failures}"

if ((failures > 0)); then
    printf '\nFailure logs\n' >&2
    for result in "${results[@]}"; do
        status=${result%%|*}
        remainder=${result#*|}
        identifier=${remainder%%|*}
        label=${remainder#*|}
        [[ "${status}" == "FAIL" ]] || continue
        printf '\n%s\n' "${label}" >&2
        matching_log="${log_root}/${identifier}.log"
        if [[ -f "${matching_log}" ]]; then
            rg -n 'error:| failed|FAIL' "${matching_log}" | tail -80 >&2 || true
            printf '%s\n' '--- final output ---' >&2
            tail -40 "${matching_log}" >&2
        else
            printf 'See %s for command logs.\n' "${log_root}" >&2
        fi
    done
    exit 1
fi

printf 'Result: ready for platform and publication QA.\n'
