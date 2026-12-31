# Workstation Toolchain & Architecture Matrix

Reference matrix for Spack target microarchitectures and compiler baselines across local workstations.

| Host | OS | CPU Microarchitecture | Primary Compilers | Key Spack Stacks |
| :--- | :--- | :--- | :--- | :--- |
| `isomer` | Ubuntu 26.04 (`resolute`) | Intel Alder Lake | `GCC 15.2.0`, `GCC 16.2.0` | `mpich 5.0.2`, `OpenCoarrays 2.11.0`, `SPRNG 5.0` |
| `isotope` | Ubuntu 26.04 (`resolute`) | Intel Ivy Bridge | `GCC 15.2.0`, `GCC 16.2.0` | `mpich 5.0.2`, `OpenCoarrays 2.11.0`, `SPRNG 5.0`, `pagmo2 2.18.0` |
| `isotone` | Linux | Host-specific target | `GCC` / Intel (`petsc-intel`) | `PETSc`, `UPC++` |

## Cross-Host Concretization Rules

1. **Never share binary buildcaches across incompatible microarchitectures** (`alderlake` binaries emit AVX2/BMI2 instructions that fault with `SIGILL` on `ivybridge`).
2. **Pin compiler specs explicitly** in environment YAML files (`yaml/<host>/`) so Spack does not silently mix system `/usr/bin/gcc` with Spack-built `gcc@16.2.0`.
