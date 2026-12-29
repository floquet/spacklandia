#!/usr/bin/env bash
printf "%s\n" "$(date), $(tput bold)${BASH_SOURCE[0]}$(tput sgr0)"

# Invocation: source ./spack-env-caf-sprng.sh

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

new_step "Verify host and directory"
sub_step "$(hostname):$(pwd)"

new_step "Initialize Spack"
if [ "$(type -t spack)" != function ]; then
    sub_step "ERROR: Spack is not initialized."
    return 1
else
    sub_step "Spack already initialized."
fi

new_step "Load Spack GCC, OpenCoarrays and SPRNG packages"
CAF_SPEC="opencoarrays@2.11.0 %gcc@16.2.0 ^mpich@5.0.2"
SPRNG_SPEC="sprng@5.0+fortran~mpi %gcc@16.2.0"
GCC_CAF=$(spack find --format "{^gcc.name}/{^gcc.hash}" "${CAF_SPEC}") || return 1
GCC_SPRNG=$(spack find --format "{^gcc.name}/{^gcc.hash}" "${SPRNG_SPEC}") || return 1

if [[ -z "${GCC_CAF}" || "${GCC_CAF}" != "${GCC_SPRNG}" || "${GCC_CAF}" == *$'\n'* ]]; then
    sub_step "ERROR: Cannot establish a unique common GCC dependency."
    return 1
fi

GCC_SPEC="${GCC_CAF}"
sub_step "spack load ${GCC_SPEC}"
spack load "${GCC_SPEC}" || return 1
sub_step "spack load ${CAF_SPEC}    # opencoarrays@2.11.0"
spack load "${CAF_SPEC}" || return 1
sub_step "spack load ${SPRNG_SPEC}  # sprng@5.0"
spack load "${SPRNG_SPEC}" || return 1

new_step "Configure environment paths"
SPRNG_ROOT=$(spack location -i "${SPRNG_SPEC}") || return 1
export SPRNG_ROOT
export TMPDIR="${HOME}/spack-tmp"
mkdir -p "${TMPDIR}"
sub_step "SPRNG_ROOT = ${SPRNG_ROOT}"
sub_step "TMPDIR     = ${TMPDIR}"

new_step "Verify active CAF + SPRNG toolchain"
sub_step "spack:   $(spack --version)"
sub_step "gcc:     $(command gcc --version | head -n 1)"
sub_step "g++:     $(command g++ --version | head -n 1)"
sub_step "gfortran: $(command gfortran --version | head -n 1)"
sub_step "caf:     $(command -v caf)"
sub_step "mpifort: $(mpifort --version | head -n 1)"

display_total_elapsed_time
