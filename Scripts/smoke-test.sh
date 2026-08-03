#!/bin/sh

# SPDX-License-Identifier: MIT

set -eu

if [ "$#" -ne 1 ]; then
    echo "Usage: Scripts/smoke-test.sh <owly-binary>" >&2
    exit 64
fi

binary_input=$1
binary_directory=$(CDPATH='' cd -- "$(dirname -- "${binary_input}")" && pwd)
binary="${binary_directory}/$(basename -- "${binary_input}")"
repository_root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
expected_version=${OWLY_EXPECTED_VERSION:-$(tr -d '[:space:]' <"${repository_root}/VERSION")}

if [ ! -x "${binary}" ]; then
    echo "Owly smoke test requires an executable binary: ${binary}" >&2
    exit 66
fi

fixture_root=$(mktemp -d "${TMPDIR:-/tmp}/owly-release-smoke.XXXXXX")
cleanup() {
    case "${fixture_root}" in
        "${TMPDIR:-/tmp}"/owly-release-smoke.*)
            rm -rf "${fixture_root}"
            ;;
    esac
}
trap cleanup EXIT HUP INT TERM

mkdir -p "${fixture_root}/project/cache" "${fixture_root}/project/reports"
printf 'deterministic fixture\n' >"${fixture_root}/project/README.txt"
printf 'cached fixture\n' >"${fixture_root}/project/cache/item.cache"

test "$("${binary}" --version)" = "${expected_version}"
"${binary}" --help | grep -F "USAGE:" >/dev/null
"${binary}" scan "${fixture_root}/project" --json | grep -F '"schemaVersion":1' >/dev/null
"${binary}" doctor "${fixture_root}/project" --json | grep -F '"schemaVersion":1' >/dev/null
"${binary}" explain "${fixture_root}/project/README.txt" --json \
    | grep -F '"schemaVersion":1' >/dev/null

(
    cd "${fixture_root}/project"
    "${binary}" search cache --json | grep -F '"schemaVersion":1' >/dev/null
    "${binary}" clean --dry-run --json | grep -F '"schemaVersion":1' >/dev/null
    "${binary}" report --json | grep -F '"schemaVersion":1' >/dev/null
    "${binary}" report --markdown --output reports/owly-report.md >/dev/null
    test -s reports/owly-report.md
)

"${binary}" rules --json | grep -F '"command":"rules"' >/dev/null
"${binary}" config show --json | grep -F '"command":"config show"' >/dev/null
"${binary}" version --json | grep -F "\"version\":\"${expected_version}\"" >/dev/null

set +e
"${binary}" scan "${fixture_root}/missing" --json >/dev/null 2>&1
missing_status=$?
set -e
test "${missing_status}" -eq 66

echo "Owly release smoke test passed: ${binary}"
