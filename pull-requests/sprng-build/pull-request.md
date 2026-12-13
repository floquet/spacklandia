## Summary

This PR restores build compatibility for SPRNG 5.0 with modern GCC and MPICH toolchains, including Fortran support.

Four successive build failures were identified and corrected on isotone. The resulting recipe and patches were independently verified on isotope using pristine SPRNG 5.0 source.

No random number generation algorithms are modified.

## Reproducer

```bash
spack install sprng@5.0 +fortran +mpi %gcc@16.2 ^mpich
```

## Environment and provenance

Experiments conducted on December 12, 2026.

| Component | isotone | isotope |
|---|---|---|
| CPU | Intel Core i7-8700B @ 3.20 GHz | Intel Xeon E5-2697 v2 @ 2.70 GHz |
| Microarchitecture | Coffee Lake | Ivy Bridge |
| Architecture | x86_64 | x86_64 |
| Spack target | skylake | ivybridge |
| Physical sockets | 1 | 1 |
| Physical cores | 6 | 12 |
| Logical CPUs | 12 | 24 |
| L3 cache | 12 MiB | 30 MiB |
| Operating system | Ubuntu 26.04.1 LTS | Ubuntu 26.04.1 LTS |
| Linux kernel | 7.0.0-48-generic | 7.0.0-43-generic |
| Spack | 1.3.0.dev0 | 1.3.0.dev0 |
| GCC | 16.2.0 | 16.2.0 |
| MPICH | 5.0.1 | 5.0.2 |
| SPRNG | 5.0 | 5.0 |

Full hardware and operating system provenance:

- [isotone](https://github.com/floquet/spacklandia/blob/204036c/pull-requests/sprng-build/provenance/isotone-hardware.txt)
- [isotope](https://github.com/floquet/spacklandia/blob/204036c/pull-requests/sprng-build/provenance/isotope-hardware.txt)

Spack core revisions:

- isotone: `0228c34b9e12811b7774d39fbdb1fcef0c8d749e`
- isotope: `1e5dbf21fefede4a83b3d990a0639bd0e62bb23d`

Spack package repository revisions:

- isotone: `f6ec9110c904807ead765930d95fc15445a06a94`
- isotope: `2bfca204c0cc9a4a9ca9ec3f45da58acb750f0ea`

SPRNG 5.0 source archive SHA-256:

```
9172a495472cc24893e7489ce9b5654300dc60cba4430e436ce50d28eb749a66
```

## Failure 1: Obsolete MPI library requirements

The original recipe fails before configuration:

```text
  File ".../sprng/package.py", line 59, in mpicxx_check
    raise RuntimeError(msg)
RuntimeError: SPRNG requires a mpi Cxx bindings to build
```

**Cause:** The recipe requires legacy MPI library names, including `mpi_cxx`. The deprecated MPI C++ bindings were removed from the MPI standard in MPI 3.0.

**Correction:** Remove the obsolete `mpicxx_check` hook. SPRNG uses the C MPI interface from C++.

[Original failure log](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/spack-stage-sprng-5.0-22voxekacfivuw2o7gquoerig7fsgixz-t6ges47d.log#L14-L17)

## Failure 2: Fortran 77 compiler configuration

After bypassing the obsolete MPI library check, configuration fails:

```text
checking for dummy main to link with Fortran 77 libraries... unknown
configure: error: linking to Fortran libraries from C fails
See `config.log' for more details
```

**Cause:** The recipe sets `FC` to the MPI Fortran compiler wrapper but does not set `F77`. Consequently, the Autoconf Fortran 77 checks do not receive the required MPI compiler and linker configuration.

**Correction:** Configure both Fortran compiler variables:

```python
if "+fortran" in self.spec:
    configure_args.append("FC={0}".format(self.spec["mpi"].mpifc))
    configure_args.append("F77={0}".format(self.spec["mpi"].mpifc))
```

[Configuration failure log](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/spack-stage-sprng-5.0-2cg7yrt4vkdzauyddadio6ebziehoksr-zk439zoi.log#L84-L91)

[Autoconf diagnostic log](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/config-2cg7yrt.log)

## Failure 3: C++ namespace collision involving `ignore`

With configuration corrected, compilation proceeds to `check/lfg/check_gen.cpp`:

```text
check_gen.cpp: In function 'int check_gen()':
check_gen.cpp:20:16: error: reference to 'ignore' is ambiguous
   20 | #define report ignore
      |                ^~~~~~
check_gen.cpp:91:5: note: in expansion of macro 'report'
   91 |     report("PASSED: Integer generator passed the reproducibility test\n");
      |     ^~~~~~
```

**Cause:** SPRNG's test reporting function `ignore` conflicts with `std::ignore`.

**Correction:** Rename the local function to `sprng_ignore` and update the corresponding `report` macro in all twelve affected C++ verification sources.

[Compilation failure log](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/spack-stage-sprng-5.0-qee346e4oh7bz7lhbs2uygqqlu33moot-ptqe34mo.log#L347-L377)

[Patch: sprng-ignore.patch](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/patches/sprng-ignore.patch)

## Failure 4: C++ namespace collision involving `identity`

After resolving the `ignore` collision, compilation proceeds to `TESTS/collisions.cpp`:

```text
collisions.cpp: In function 'int main(int, char**)':
collisions.cpp:95:26: error: reference to 'identity' is ambiguous
   95 |     result = KS(V,NTESTS,identity);
      |                          ^~~~~~~~
```

**Cause:** SPRNG's local `identity` function conflicts with `std::identity`, introduced in C++20.

**Correction:** Rename the function to `sprng_identity` in both the serial and MPI collision tests.

[Compilation failure log](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/spack-stage-sprng-5.0-qee346e4oh7bz7lhbs2uygqqlu33moot-35ekberg.log#L455-L466)

[Patch: sprng-identity.patch](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/patches/sprng-identity.patch)

## Verification

### Experimental installation: isotone

After applying the four corrections, SPRNG successfully compiled and installed.

```text
[+] qee346e sprng@5.0
```

Elapsed installation time: 3m32s for the final resumed build.

This experimental installation included manual modifications to the staged source.

### Independent installation: isotope

The validated corrections were incorporated into the package recipe and two permanent patches.

Both patches were checked against pristine SPRNG 5.0 source before deployment.

The installation was then repeated independently:

```bash
spack install --keep-stage --no-cache \
    sprng@5.0 +fortran +mpi %gcc@16.2 ^mpich
```

Result:

```text
[+] ty3irhd sprng@5.0
Installation exit status: 0
```

Elapsed installation time: 14m34s.

Full installation hash:

```
ty3irhdrphtzkasveltlrw2q74nsixus
```

No manual modifications to the staged source were required.

[Experimental concretization specification](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/provenance/sprng-qee346e.json)

[Independent concretization transcript](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/provenance/sprng-isotope.ansi)

[Independent installation transcript](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/sprng-isotope-install.ansi)

## Additional findings outside the scope of this PR

Subsequent numerical verification identified two additional issues in the distributed SPRNG test infrastructure.

### LCG and LCG64 Fortran executable naming collision

Both generator families build executables named `check.flcg` and `check_sim.flcg`.

All four staged executables pass against their respective reference sequences. However, the installed executables reproduce LCG64 rather than LCG sequences.

[Diagnostic evidence](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/sprng-isotope-lcg-collision.txt)

### MLFG reference sequence discrepancy

All four staged MLFG verification executables exhibit the following behavior:

| Interface | mlfg.data | mlfg.old.data |
|---|---|---|
| C++ default | FAIL | PASS |
| C++ simple | FAIL | PASS |
| Fortran default | FAIL | PASS |
| Fortran simple | FAIL | PASS |

The reason for the reference sequence discrepancy remains unresolved. Neither the generator implementation nor the reference data has been modified.

[Diagnostic evidence](https://github.com/floquet/spacklandia/blob/1b0189d/pull-requests/sprng-build/logs/sprng-isotope-mlfg-reference.txt)

These findings are presented for maintainer discussion and are intentionally excluded from the proposed build corrections.

## Supporting documentation

The complete engineering record, including original recipes, proposed recipes, patches, build logs, concrete specifications, platform provenance and numerical verification results, is preserved in:

[SPRNG 5.0 build investigation](https://github.com/floquet/spacklandia/tree/204036c/pull-requests/sprng-build)

## Scope and limitations

This PR restores compilation and installation with the tested GCC and MPICH configurations.

It does not claim comprehensive numerical certification, independent MPI runtime validation, or compatibility with untested compiler and MPI implementations.
