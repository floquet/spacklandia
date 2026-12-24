# sprng: restore build compatibility with modern GCC and MPI

## Summary

Restore SPRNG 5.0 buildability with modern GCC and MPICH toolchains, including Fortran support.

## Changes

- Remove obsolete MPI library-name requirements.
- Configure both `FC` and `F77` using the MPI Fortran compiler wrapper.
- Resolve C++ namespace collisions involving `ignore` and `identity`.

No random number generation algorithms are modified.

## Verification

- Successful experimental installation on isotone.
- Successful independent installation from pristine source on isotope using the proposed recipe and patches.
- Compiler: GCC 16.2.0.
- MPI: MPICH 5.0.1 and 5.0.2.

## Additional findings

Numerical verification revealed two separate upstream issues:

- LCG and LCG64 Fortran test executables have conflicting installation filenames. All four staged executables pass their respective reference tests.
- All four MLFG interfaces reproduce the distributed historical reference sequence (`mlfg.old.data`) but fail against the designated reference sequence (`mlfg.data`).

These findings are documented but intentionally left outside the scope of this build-compatibility PR.

## Scope

This PR restores buildability. It does not claim complete numerical certification of SPRNG 5.0.
