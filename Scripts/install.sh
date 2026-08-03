#!/bin/sh

# SPDX-License-Identifier: MIT

set -eu

install_prefix="${PREFIX:-/usr/local}"
script_directory=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)

if [ ! -x "${script_directory}/owly" ]; then
    echo "Error: the Owly executable is missing from ${script_directory}" >&2
    exit 66
fi

if [ ! -d "${script_directory}/Owly_StorageCore.bundle" ]; then
    echo "Error: Owly_StorageCore.bundle is missing from ${script_directory}" >&2
    exit 66
fi

release_version=$("${script_directory}/owly" --version)
if ! printf '%s\n' "${release_version}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "Error: the packaged Owly binary returned an invalid version." >&2
    exit 65
fi

release_directory="${install_prefix}/libexec/owly/${release_version}"
launcher_path="${install_prefix}/bin/owly"

install -d "${release_directory}" "${install_prefix}/bin"
install -m 755 "${script_directory}/owly" "${release_directory}/owly"
cp -R "${script_directory}/Owly_StorageCore.bundle" "${release_directory}/"

{
    printf '%s\n' '#!/bin/sh'
    printf 'exec "%s" "$@"\n' "${release_directory}/owly"
} >"${launcher_path}"
chmod 755 "${launcher_path}"

echo "Owly ${release_version} installed at ${launcher_path}"
