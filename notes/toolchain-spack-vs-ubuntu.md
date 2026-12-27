# Toolchain Architecture: Spack vs. System Ubuntu Packages

**Host:** `isomer` (`linux-alderlake`) / `isotope` (`linux-ivybridge`)
**Active Stack:** Spack `GCC 16.2.0` + `MPICH 5.0.2` + `OpenCoarrays 2.11.0` + `SPRNG 5.0`

## Why Spack Is Required Over System `apt` Packages

1. **Strict Compiler & MPI ABI Alignment (`GCC 16.2.0` + `MPICH 5.0.2` + `OpenCoarrays 2.11.0`)**
   - Fortran `.mod` files and Coarray runtime libraries (`libcaf_mpi.a`) are tightly coupled to both the exact compiler major/minor version and the underlying MPI implementation.
   - System `/usr/bin/caf` links against Ubuntu's OpenMPI (`GCC 15.2.0`), triggering `osc_ucx_component` query errors during one-sided Coarray initialization.
   - Spack compiles `OpenCoarrays 2.11.0` directly against `MPICH 5.0.2` and `GCC 16.2.0` in a hash-locked dependency graph (`spack load /f3bx4xz`).

2. **Libraries Absent from Ubuntu Repositories (`SPRNG 5.0`)**
   - Ubuntu does not package `SPRNG 5.0` built against our `GCC 16.2.0` / `MPICH 5.0.2` ABI.
   - Spack builds `SPRNG 5.0` from source (`spack load /tncglga`) and exports `SPRNG_ROOT` cleanly so `mSPRNG` binds via `iso_c_binding` without header or ABI drift.

3. **Cross-Host Reproducibility & Rollback Isolation**
   - `apt upgrade` mutates `/usr` globally and can silently break `.mod` compatibility mid-project.
   - Spack isolates each build by cryptographic hash under `~/spacktivity/genesis/`, keeping `isomer` and `isotope` synchronized without touching OS packages.

4. **Explicit Build Provenance**
   - `grumble-env-setup.sh` logs exact Spack hashes, `SPRNG_ROOT`, `compiler_version()`, and `compiler_options()` on every run.
