#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

start_time=$SECONDS
repository="$HOME/repos-${HOSTNAME}/github/spacklandia"
log="${repository}/results/spack-installations-${HOSTNAME}.log"

cd "$repository" || exit 1
mkdir -p results

{
    printf "\n%s\n" "$(date)"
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

    printf "\nElapsed: %02d:%02d:%02d (HH:MM:SS)\n" \
        "$(( (SECONDS-start_time)/3600 ))" \
        "$(( (SECONDS-start_time)%3600/60 ))" \
        "$(( (SECONDS-start_time)%60 ))"

} 2>&1 | tee -a "$log"
