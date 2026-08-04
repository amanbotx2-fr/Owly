#!/bin/bash

# SPDX-License-Identifier: MIT

set -uo pipefail

repository_root=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
baseline_root="${repository_root}/docs/v2.1/baselines/v2.0.0"
validation_root="${repository_root}/.build/v2.1-baseline-validation"
log_root="${validation_root}/logs"
module_cache="${validation_root}/module-cache"
results=()
failures=0

rm -rf "${validation_root}"
mkdir -p "${log_root}" "${module_cache}"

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

validate_manifest() {
    ruby -rjson -rdigest -e '
      root = ARGV.fetch(0)
      manifest_path = ARGV.fetch(1)
      manifest = JSON.parse(File.read(manifest_path))
      raise "unexpected baseline version" unless manifest.fetch("baselineVersion") == "2.0.0"
      manifest.fetch("artifacts").each do |artifact|
        path = File.join(root, artifact.fetch("path"))
        raise "missing artifact: #{artifact.fetch("path")}" unless File.file?(path)
        actual = Digest::SHA256.file(path).hexdigest
        expected = artifact.fetch("sha256")
        raise "artifact changed: #{artifact.fetch("path")}" unless actual == expected
      end
    ' "${repository_root}" "${baseline_root}/manifest.json"
}

validate_json_snapshots() {
    ruby -rjson -e '
      expected = {
        "applications.json" => "applications",
        "clean.json" => "clean",
        "doctor.json" => "doctor",
        "explain.json" => "explain",
        "packs.json" => "packs",
        "report.json" => "report",
        "scan.json" => "scan",
        "search.json" => "search",
        "validate-rules.json" => "validate-rules"
      }
      root = ARGV.fetch(0)
      files = Dir[File.join(root, "*.json")].sort
      raise "unexpected JSON snapshot set" unless files.map { |path| File.basename(path) } == expected.keys.sort
      files.each do |path|
        document = JSON.parse(File.read(path))
        name = File.basename(path)
        raise "#{name}: schemaVersion changed" unless document.fetch("schemaVersion") == 1
        raise "#{name}: command changed" unless document.fetch("command") == expected.fetch(name)
      end
    ' "${baseline_root}/json"
}

validate_bundled_rules() {
    ruby -rjson -rdigest -e '
      repository = ARGV.fetch(0)
      baseline_path = ARGV.fetch(1)
      lines = File.readlines(baseline_path, chomp: true).reject(&:empty?)
      raise "expected 159 baseline rules, found #{lines.length}" unless lines.length == 159
      identifiers = {}
      lines.each do |line|
        digest, identifier, relative_path = line.split("\t", 3)
        raise "malformed rule baseline line" if [digest, identifier, relative_path].any?(&:nil?)
        raise "duplicate baseline identifier: #{identifier}" if identifiers.key?(identifier)
        identifiers[identifier] = relative_path
        path = File.join(repository, relative_path)
        raise "missing baseline rule: #{relative_path}" unless File.file?(path)
        document = JSON.parse(File.read(path))
        raise "rule identifier changed: #{relative_path}" unless document.fetch("id") == identifier
        actual = Digest::SHA256.hexdigest(JSON.generate(document))
        raise "baseline rule changed: #{identifier}" unless actual == digest
      end

      current_files = Dir[File.join(repository, "Resources/rules/**/*.json")].sort
      raise "bundled registry lost rules" if current_files.length < lines.length
    ' "${repository_root}" "${baseline_root}/bundled-rules.tsv"
    ruby "${repository_root}/Scripts/validate-rule-resources.rb" "${repository_root}"
}

validate_performance_baseline() {
    ruby -rjson -e '
      document = JSON.parse(File.read(ARGV.fetch(0)))
      raise "performance baseline version changed" unless document.fetch("baselineVersion") == "2.0.0"
      raise "fixture sizes changed" unless document.fetch("fixtureSizes") == [10, 100, 1000, 10000, 100000]
      raise "iteration counts changed" unless document.fetch("iterations") == [25, 10, 3, 2, 1]
      registry = document.fetch("releaseRuleRegistry")
      raise "registry rule count changed" unless registry.fetch("productionRules") == 159
      raise "registry pattern count changed" unless registry.fetch("productionPathPatterns") == 348
      document.fetch("debugMillisecondsPerIteration").each_value do |values|
        raise "incomplete performance series" unless values.length == 5
        raise "invalid performance sample" unless values.all? { |value| value.is_a?(Numeric) && value.positive? }
      end
    ' "${baseline_root}/performance.json"
}

build_cli() {
    env \
        "CLANG_MODULE_CACHE_PATH=${module_cache}" \
        "SWIFTPM_MODULECACHE_OVERRIDE=${module_cache}" \
        swift build --disable-sandbox
}

validate_command_help() {
    local binary="${repository_root}/.build/debug/owly"
    local generated="${validation_root}/command-help.txt"
    local command
    local commands=(
        scan
        doctor
        explain
        search
        applications
        rules
        packs
        validate-rules
        clean
        report
        config
        version
    )

    test -x "${binary}"
    {
        printf '===== owly --help =====\n'
        "${binary}" --help
        printf '\n'
        for command in "${commands[@]}"; do
            printf '===== owly %s --help =====\n' "${command}"
            "${binary}" "${command}" --help
            printf '\n'
        done
    } >"${generated}"

    diff -u "${baseline_root}/command-help.txt" "${generated}"
}

validate_version_baseline() {
    local binary="${repository_root}/.build/debug/owly"
    local baseline_version
    local current_release_version

    baseline_version=$(ruby -rjson -e 'puts JSON.parse(File.read(ARGV.fetch(0))).fetch("baselineVersion")' \
        "${baseline_root}/manifest.json")
    current_release_version=$(tr -d '[:space:]' <"${repository_root}/VERSION")

    grep -F "${baseline_version}" "${baseline_root}/version.txt" >/dev/null
    if [[ "${current_release_version}" == "${baseline_version}" ]]; then
        test "$("${binary}" --version)" = "${baseline_version}"
    fi
}

validate_public_api() {
    local symbol_graph

    env \
        "CLANG_MODULE_CACHE_PATH=${module_cache}" \
        "SWIFTPM_MODULECACHE_OVERRIDE=${module_cache}" \
        swift package \
            --disable-sandbox \
            --scratch-path "${repository_root}/.build" \
            dump-symbol-graph \
            --minimum-access-level public

    symbol_graph=$(find "${repository_root}/.build" \
        -path '*/symbolgraph/StorageCore.symbols.json' \
        -type f \
        -print | LC_ALL=C sort | head -1)
    test -n "${symbol_graph}"

    ruby -rjson -rdigest -e '
      graph = JSON.parse(File.read(ARGV.fetch(0)))
      baseline = File.readlines(ARGV.fetch(1), chomp: true).each_with_object({}) do |line, values|
        next unless line.include?("=")
        key, value = line.split("=", 2)
        values[key] = value
      end
      rows = graph.fetch("symbols").map do |symbol|
        kind = symbol.fetch("kind").fetch("identifier")
        path = symbol.fetch("pathComponents").join(".")
        declaration = symbol.fetch("declarationFragments", []).map do |fragment|
          fragment.fetch("spelling", "")
        end.join
        "#{kind}\t#{path}\t#{declaration}"
      end.sort
      payload = rows.join("\n") + "\n"
      raise "public symbol count changed" unless rows.length == Integer(baseline.fetch("symbolCount"))
      raise "public API digest changed" unless Digest::SHA256.hexdigest(payload) == baseline.fetch("sha256")
    ' "${symbol_graph}" "${baseline_root}/public-api.txt"
}

run_check manifest "Baseline artifact hashes" validate_manifest
run_check json "JSON baseline schemas" validate_json_snapshots
run_check rules "Bundled rule baseline" validate_bundled_rules
run_check performance "Performance baseline structure" validate_performance_baseline
run_check build "Baseline CLI build" build_cli
run_check help "Command help baseline" validate_command_help
run_check version "Version output baseline" validate_version_baseline
run_check api "StorageCore public API baseline" validate_public_api

printf '\nOwly v2.1 Compatibility Baselines\n'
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
        tail -80 "${log_root}/${identifier}.log" >&2
    done
    exit 1
fi

printf 'Result: v2.0.0 compatibility baseline preserved.\n'
