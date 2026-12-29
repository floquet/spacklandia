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
if ! command -v spack >/dev/null 2>&1; then
    sub_step "Sourcing ${HOME}/spacktivity/genesis/share/spack/setup-env.sh"
    source "${HOME}/spacktivity/genesis/share/spack/setup-env.sh"
else
    sub_step "Spack already initialized."
fi

new_step "Load Spack OpenCoarrays and SPRNG packages"
CAF_HASH="/f3bx4xz"     # opencoarrays@2.11.0 (gcc@16.2.0 + mpich@5.0.2)
SPRNG_HASH="/tncglga"   # sprng@5.0 (gcc@16.2.0 + mpich@5.0.2)
sub_step "spack load ${CAF_HASH}    # opencoarrays@2.11.0"
spack load "${CAF_HASH}"
sub_step "spack load ${SPRNG_HASH}  # sprng@5.0"
spack load "${SPRNG_HASH}"

new_step "Configure environment paths"
export SPRNG_ROOT="${HOME}/spacktivity/genesis/opt/spack/linux-alderlake/sprng-5.0-tncglgacp5hle4b6ed6rge75z3no2eaj"
export TMPDIR="${HOME}/spack-tmp"
mkdir -p "${TMPDIR}"
sub_step "SPRNG_ROOT = ${SPRNG_ROOT}"
sub_step "TMPDIR     = ${TMPDIR}"

new_step "Verify active CAF + SPRNG toolchain"
sub_step "spack:   $(spack --version)"
sub_step "caf:     $(command -v caf)"
sub_step "mpifort: $(mpifort --version | head -n 1)"

display_total_elapsed_time
