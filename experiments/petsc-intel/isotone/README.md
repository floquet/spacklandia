# Intel PETSc: SLATE compiler failure

## Objective

Build PETSc 3.26.1 with a comprehensive Intel oneAPI
scientific software toolchain.

## Configuration

- Date: 2026-12-13
- Host: isotone
- Architecture: Skylake
- OS: Ubuntu 26.04
- PETSc: 3.26.1 (elduxd5)
- Intel oneAPI: 2026.2.0
- Intel MPI: 2021.19.0
- Intel MKL: 2026.2.0
- SLATE: 2025.05.28 (vtw5wwj)

## Concretization

Successful selection of Intel MKL as the provider of
BLAS, LAPACK and ScaLAPACK.

No OpenBLAS, Netlib ScaLAPACK or LLVM package dependencies.

See [concretization](petsc-intel-final-spec.txt).

## Installation

All attempted dependency installations succeeded except SLATE.
STRUMPACK and PETSc remain unbuilt.

See [installation log](petsc-intel-install.txt).

## Failure signature

- Translation unit: gesv_rbt.cc
- Compiler: Intel icpx 2026.2.0
- Phase: code generation
- Pass: Greedy Register Allocator
- Routine: llvm::SplitEditor::deleteRematVictims()
- Signal: SIGSEGV
- Exit status: 139

## Independent reproduction

The Intel-generated crash reproducer reproduces the failure
outside Spack.

Original reproducer preserved without modification.

## Optimization experiment

Only the explicit optimization-level argument in the
generated compiler invocation was changed.

| Optimization | Exit status | Result |
|---|---:|---|
| -O3 | 139 | SIGSEGV |
| -O2 | 139 | SIGSEGV |
| -O1 | 139 | SIGSEGV |
| -O0 | 0 | Success |

### Evidence

- [Original invocation](icpx-5291c9d51b/gesv_rbt-c1262e.sh)
- [-O3 log](icpx-5291c9d51b/reproduce-O3.log)
- [-O2 log](icpx-5291c9d51b/reproduce-O2.log)
- [-O1 log](icpx-5291c9d51b/reproduce-O1.log)
- [-O0 log](icpx-5291c9d51b/reproduce-O0.log)

## Preliminary conclusion

The evidence indicates a reproducible compiler backend defect.

Disabling optimization is a candidate workaround.
The experiment retains other explicit backend flags from
the original reproducer.

A complete SLATE build and numerical validation remain pending.

## Upstream reporting

Candidate Spack issue and Intel compiler bug report.
Neither has been submitted.

## Surgical optimization workaround

Three successive build experiments identified three translation units
that trigger crashes in the Intel oneAPI 2026.2.0 register allocator.

| Translation unit | Failure location |
|---|---|
| src/gesv_rbt.cc | SplitEditor::deleteRematVictims |
| src/posv_mixed_gmres.cc | SplitEditor::deleteRematVictims |
| matgen/generate_matrix_ge.cc | InlineSpiller::postOptimization |

The workaround applies -O0 exclusively to these three translation
units, conditional on IntelLLVM version 2026.2.0.

### Build results

| Experiment | Result |
|---|---|
| [One-file workaround](slate-workaround-build.log) | Failure |
| [Two-file workaround](slate-workaround-02-build.log) | Failure at 99% |
| [Three-file workaround](slate-workaround-03-build.log) | Success, exit status 0 |

All three shared libraries compiled and linked successfully:

- libslate.so
- libslate_matgen.so
- libslate_lapack_api.so

### Candidate patch

[slate-oneapi-2026.2.0.patch](slate-oneapi-2026.2.0.patch)

The successful incremental build establishes compilation and linking
feasibility. A clean Spack build, installation, numerical validation,
and downstream STRUMPACK and PETSc builds remain outstanding.

## Independent SLATE installation

The patched SLATE recipe successfully completed a clean Spack
source build and installation in 3m17s.

- Original SLATE hash: vtw5wwj
- Patched SLATE hash: dcqvers
- Patch hash: f0f49b3

Evidence:
- [Patched concretization](petsc-intel-patched-spec.txt)
- [Installation log](petsc-intel-patched-install.txt)

## STRUMPACK 8.1.0 compiler failure

The subsequent STRUMPACK build encountered another Intel oneAPI
2026.2.0 compiler crash in src/BLR/BLRMatrixMPI.cpp.

Unlike SLATE, this failure occurred during IR optimization,
specifically the correlated-propagation pass.

The stack trace identifies:

- llvm::AttributeList::getAttributeAtIndex()
- llvm::Argument::getRange()
- llvm::LazyValueInfoImpl

### Optimization dependence

| Optimization | Exit status |
|---|---:|
| -O3 | 139 |
| -O2 | 139 |
| -O1 | 139 |
| -O0 | 0 |

Only the explicit optimization level in the compiler-generated
reproducer was changed.

### Surgical workaround

Apply -O0 exclusively to src/BLR/BLRMatrixMPI.cpp when
the C++ compiler is IntelLLVM 2026.2.0.

| Compilation flags | Translation units |
|---|---:|
| -O3 | 139 |
| -O3 -O0 | 1 |
| Total | 140 |

The workaround affects 0.71% of the translation units.

The resumed build completed successfully with exit status 0,
including the MPI test executables.

Evidence:
- [CMake reconfiguration](strumpack-cmake-reconfigure.log)
- [Successful build](strumpack-workaround-build.log)
- [Candidate patch](strumpack-oneapi-2026.2.0.patch)

Independent Spack installation and numerical validation remain
pending. Scotch discovery and MPI launcher diagnostics also
remain unresolved.

## Successful complete Intel PETSc installation

Date: 2026-12-13
Host: isotone

Both compiler workarounds have now been validated through
independent Spack source builds and installations.

| Package | Installed hash | Build/install time |
|---|---|---:|
| SLATE 2025.05.28 | dcqvers | 3m17s |
| STRUMPACK 8.1.0 | gfblkue | 1m26s |
| PETSc 3.26.1 | 756a4lg | 2m53s |

STRUMPACK patch hash: 2f66395.

The complete PETSc dependency chain installed successfully
with Intel oneAPI 2026.2.0, Intel MPI 2021.19.0,
and Intel MKL 2026.2.0.

Installation exit status: 0.

Evidence:
- [Final concretization](petsc-intel-patched-02-spec.txt)
- [Successful installation](petsc-intel-patched-02-install.txt)

Build and installation compatibility established.
Numerical correctness and parallel runtime validation remain pending.

## Target architecture experiment

Host: isotone
Compiler: Intel oneAPI 2026.2.0
Translation unit: src/gesv_rbt.cc

| Target CPU argument | Optimization | Exit status |
|---|---|---:|
| skylake | -O3 | 139 |
| ivybridge | -O3 | 139 |

Changing only the explicit target CPU argument did not
eliminate the compiler crash. Other target-specific flags
were retained.

The successful build on isotope remains unexplained.

There is insufficient evidence to restrict the workarounds
by target architecture. Retain the existing package-version
and compiler-version restrictions.

Further architecture investigations are deferred.
