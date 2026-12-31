#!/usr/bin/env bash

start_time=$SECONDS
host=$(hostname -s)
repository=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
log="$repository/results/spack-installations-${host}.log"

mkdir -p "$repository/results"

{
    printf "\n%s, %s\n" "$(date)" "${BASH_SOURCE[0]}"
    hostname -s
    pwd

    printf "\n=== Active Spack ===\n"
    echo "SPACK_ROOT: ${SPACK_ROOT:-unset}"
    command -v spack

    printf "\n=== Discovered Spack installations ===\n"

    roots=("$HOME")

    for directory in /opt /usr/local "${SPACK_ROOT:-}" "$@"; do
        if [ -d "$directory" ]; then
            roots+=("$directory")
        fi
    done

    while IFS= read -r executable; do

        root=$(cd "$(dirname "$executable")/.." && pwd -P)

        [ -f "$root/share/spack/setup-env.sh" ] || continue

        printf "\n=== %s ===\n" "$root"

        "$root/bin/spack" --version

        if [ -e "$root/.git" ]; then
            git -C "$root" branch --show-current
            git -C "$root" --no-pager log -1 --oneline
            git -C "$root" remote -v
        fi

        "$root/bin/spack" repo list

    done < <(
        find "${roots[@]}" \
            \( -type f -o -type l \) \
            -path '*/bin/spack' -print |
        sort -u
    )

    printf "\nElapsed: %d seconds\n" "$((SECONDS-start_time))"

} 2>&1 | tee -a "$log"
