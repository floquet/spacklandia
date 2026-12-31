#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation: ./survey-build-systems.sh [repo_dir_1] [repo_dir_2] ...

# Initialize counters

counter=0
subcounter=0
start_time=${SECONDS}

# Count steps in batch process
function new_step() {
    counter=$((counter + 1))
    subcounter=0
    echo ""
    echo "Step ${counter}: ${1}"
}
function sub_step() {
    subcounter=$((subcounter + 1))
    echo ""
    echo "  Substep ${counter}.${subcounter}: ${1}"
}

# Function to print total elapsed time
function display_total_elapsed_time() {
    local total_elapsed_time=$((SECONDS - start_time))
    local total_minutes=$((total_elapsed_time / 60))
    local total_seconds=$((total_elapsed_time % 60))
    echo ""
    printf "Total elapsed time: %02d:%02d (MM:SS)\n" "$total_minutes" "$total_seconds"
}

#### actions go here

# Default to current working directory if no repo paths are passed
if [ "$#" -eq 0 ]; then
    repos=( "." )
else
    repos=( "$@" )
fi

for repo in "${repos[@]}"; do
    if [ ! -d "$repo" ]; then
        new_step "Skipping missing directory: ${repo}"
        continue
    fi

    repo_abs="$(cd "$repo" && pwd)"
    new_step "Surveying repository: ${repo_abs}"

    sub_step "GNU Make files (Makefile, makefile, GNUmakefile, *.mk)"
    find "$repo_abs" -path '*/.git' -prune -o -type f \
        \( -iname 'makefile' -o -name 'GNUmakefile' -o -name '*.mk' \) \
        -print | sort

    sub_step "CMake files (CMakeLists.txt, *.cmake)"
    find "$repo_abs" -path '*/.git' -prune -o -type f \
        \( -name 'CMakeLists.txt' -o -name '*.cmake' \) \
        -print | sort

    sub_step "Visual Studio / MSBuild files (*.sln, *.vcxproj, *.vcxproj.filters)"
    find "$repo_abs" -path '*/.git' -prune -o -type f \
        \( -iname '*.sln' -o -iname '*.vcxproj' -o -iname '*.vcxproj.filters' \) \
        -print | sort

    sub_step "Other build drivers (configure*, meson.build, SConstruct, premake*)"
    find "$repo_abs" -path '*/.git' -prune -o -type f \
        \( -name 'configure' -o -name 'configure.ac' -o -name 'meson.build' \
           -o -name 'SConstruct' -o -iname 'premake*' \) \
        -print | sort

    sub_step "Makefile compiler variables & install targets summary"
    while IFS= read -r mf; do
        echo "    [Makefile] ${mf}"
        grep -nE '^[[:space:]]*(CC|CXX|FC|F77|F90|MPICC|MPICXX|MPIFC|PREFIX|DESTDIR)[[:space:]]*[:?+]?=' "$mf" \
            | sed 's/^/      /'
        grep -nE '^[[:space:]]*install[[:space:]]*:' "$mf" \
            | sed 's/^/      /'
    done < <(find "$repo_abs" -path '*/.git' -prune -o -type f \
        \( -iname 'makefile' -o -name 'GNUmakefile' \) -print | sort)
done

display_total_elapsed_time
