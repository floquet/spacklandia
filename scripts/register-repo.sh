#!/usr/bin/env bash
# Register this host's spacklandia overlay repository with Spack.

if ! command -v spack >/dev/null 2>&1; then
    echo "error: spack is not initialized in this shell." >&2
    exit 1
fi

host_short="$(hostname -s)"
repo_dir="${HOME}/repos-${host_short}/github/spacklandia/spack_repo/dantopa"

if [[ ! -f "${repo_dir}/repo.yaml" ]]; then
    echo "error: repo.yaml not found at ${repo_dir}" >&2
    exit 1
fi

spack repo remove dantopa >/dev/null 2>&1 || true
spack repo add "${repo_dir}"
spack repo list
