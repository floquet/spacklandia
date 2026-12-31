# From Spack Packaging to a Numerical Observatory

Daniel M. Topa — DanLan  
31 December 2026

## 1. Motivation

The first FTLC packaging effort has been an education in the distinction between a successful local build and a portable scientific software package. The objective is not merely to distribute a compiler. It is to develop a laboratory in which emerging software can be installed, examined, tested, compared, and understood.

> Spack can be an instrument for evaluating emerging scientific software as well as distributing established software.

FTLC is an exploratory standalone C/C++ compiler package, not a proposed compiler for Spack's dependency toolchain. Inclusion remains a decision for Spack's maintainers. The public review of [FTLC package PR #8679](https://github.com/spack/spack-packages/pull/8679) exposed assumptions that were invisible in our workstation environment.

## 2. Lessons from FTLC 0.4.25

| Observation | Lesson | Prevention |
|---|---|---|
| Missing `-pthread` on older glibc | Recent libc versions can mask missing link flags. | Test against older userland environments and explicitly declare thread linkage. |
| Static libc unavailable in CI | A workstation's installed development libraries are not universal. | Avoid unnecessary mandatory static linkage; test minimal environments. |
| GCC 14 internal compiler error | A documented minimum version is not an experimentally established minimum. | Establish a tested lower boundary before submitting a compiler constraint. |
| `cmp` unavailable in CI | An executable found in the developer's PATH is not necessarily a declared dependency. | Audit external commands; declare `diffutils` as a build dependency. |
| Missing `SYS_pidfd_open` with older kernel headers | Recent kernel headers can conceal portability defects. | Test older headers; seek an upstream portability correction. |
| Limited upstream development history | Reproducibility is not evidence of provenance or trustworthiness. | Investigate maintainership, authorship, release history, and licensing early. |

The reviewer supplied corrections for the last two build obstacles and reported a successful GCC 15.3 build with a working C++ smoke test in the sandbox. We applied or planned the corresponding recipe changes and raised the lower compiler requirement to GCC 15.2. Final CI validation and upstream provenance clarification remain pending at the time of this note.

### Experimental evidence

| Bootstrap compiler | Observation |
|---|---|
| GCC 14.3.0 | Internal compiler error in FTLC `src/front/sema_library.cpp:4561:97`, reproduced on isomer. |
| GCC 14.4.0 | Same internal compiler error reported in Spack CI. |
| GCC 15.1.0 | GCC installation itself failed in libgomp on Ubuntu 26.04; FTLC compatibility was not tested. |
| GCC 15.2.0 | FTLC stage 0 completed on isomer; compilation of `unity.cpp` took 77.86 seconds and used approximately 5.63 GiB peak RSS. |
| GCC 15.3 | Reviewer reported a complete build and functional C++ smoke test after suggested portability corrections. |
| GCC 16.2.0 | Successful local bootstrap and self-hosting experiments. |

The evidence is recorded in the [FTLC Observatory](https://github.com/floquet/ftlc-observatory). We must distinguish a passed bootstrap stage from a complete installation. A failed attempt to build GCC 15.1 is not evidence that FTLC is incompatible with GCC 15.1.

## 3. Reproducibility, portability, correctness, and provenance

These are different scientific questions.

- **Reproducibility:** Can the same build and experiment be repeated under documented conditions?
- **Portability:** Can the software be built and run under different supported conditions?
- **Correctness:** Does the software produce results consistent with mathematical or independently computed references?
- **Provenance:** Who develops the software, where did it originate, and what is its maintenance history?

A self-hosting compiler, even one exhibiting binary fixed-point behavior, has not thereby proved its correctness, security, or suitability for production use.

### Package contribution checklist

- [ ] Identify upstream authorship, maintainership, license, and release history.
- [ ] Pin a release and checksum.
- [ ] Audit build dependencies, including external executables.
- [ ] Establish compiler and architecture constraints using evidence.
- [ ] Run package style checks.
- [ ] Build from the actual Spack recipe rather than only a separate reproduction script.
- [ ] Test in a representative minimal environment, preferably the actual Spack CI image.
- [ ] Run a small functional test of the installed package.
- [ ] Record both successful and unsuccessful experiments.
- [ ] Submit and respond to review without introducing unrelated changes.

## 4. A persistent DanLan container laboratory

A dedicated SSD on each Linux host can hold local Podman image and container storage. The naming convention is `podman-$HOSTNAME`. This is proposed storage, not a collection of separate Git repositories.

| Host | Experimental role |
|---|---|
| isomer | Modern Intel x86-64 workstation; primary development and numerical experiments. |
| isotope | Ivy Bridge x86-64; an older native microarchitecture and valuable portability boundary. |
| isotone | Another native x86-64 generation; independent confirmation and performance comparison. |
| Future ARM node | Native AArch64 build, correctness, and comparison experiments. |

The existing Spack Observatory remains the collection point. Use a common versioned test procedure and record the machine, container image, source revision, concretized spec, compiler identity, and results. Images are reproducible build artifacts rather than Git content. Containerfiles, manifests, scripts, and result records belong in Git.

Begin with the exact Spack CI image (identify its registry reference and pin the digest), and a current Ubuntu 26.04 environment. Add an older userland or another compiler when a specific hypothesis requires it. Avoid an indiscriminate Cartesian product of every compiler, image, and host.

Containers share the host kernel and normally execute natively on the host architecture. Different userland libraries and kernel headers can be compared, but different running kernel versions require virtual machines or different hosts. Running an ARM image through emulation is useful for some functional tests, not a substitute for native ARM performance measurement.

The FTLC package currently targets x86-64-v3 Linux; a native ARM node is a broader scientific investment, not evidence that this FTLC recipe supports ARM. The existing recipe excludes unsupported processors, including isotope's Ivy Bridge generation.

## 5. The numerical observatory

The compelling opportunity is to extend the Spack Observatory beyond package construction. The same mathematical problem can be submitted to several native machines, compilers, library versions, optimization settings, and floating-point models. The resulting numerical evidence becomes part of the research record.

| Research subject | Experimental question |
|---|---|
| Zernike and other disk polynomials | Which recurrence or evaluation strategy is stable at high order? |
| Least squares and SVD | How do conditioning, rank decisions, and residuals vary with algorithms and precision? |
| Special functions | How accurate are values against independent high-precision references, especially near singularities and zeros? |
| Monte Carlo and Sobol experiments | What do convergence, statistical uncertainty, and throughput reveal? |
| Coarray Fortran and MPI | How do synchronization, placement, communication, and scaling change with hardware? |
| SIMD and compiler optimization | When do vectorization and optimization improve throughput, and at what numerical cost? |
| Integer arithmetic | Which bounds, intermediate products, kind selections, and interfaces threaten overflow? |

### Principles of numerical experiments

1. Specify the mathematical problem and reference result before evaluating implementations. Use analytic results where available; otherwise compute and document a sufficiently precise independent reference.
2. Record absolute, relative, and, where appropriate, ULP error. Handle zeros, subnormals, infinities, and NaNs deliberately rather than blindly dividing by a reference value.
3. Record rounding mode, compiler flags, floating-point contraction/FMA behavior, fast-math settings, library versions, and relevant processor features. Distinguish strict floating-point and relaxed optimization experiments.
4. Separate reproducibility from correctness: bitwise equality is informative but neither necessary nor sufficient for numerical accuracy.
5. Keep a standing Integer Watch List: kinds, representable ranges, widening before arithmetic, intermediate overflow, loop bounds, reduction counts, indexing, and C interoperability.
6. Record random-number generator, seed provenance, sample count, and uncertainty for stochastic experiments. Independent streams need not produce identical trajectories to give statistically consistent results.
7. For timing, use native execution, repeat measurements, record CPU placement and available resources, and distinguish CPU performance from storage and container startup overhead. Avoid benchmarking while other intensive experiments compete for the same resources.
8. Retain negative results as evidence. A compiler crash, unsupported architecture, or failed build is an observation, not a result to conceal or reinterpret.

## 6. First scientific experiments

1. Reproduce the FTLC stage 0 compatibility test in the actual Spack CI environment, followed by complete recipe installation and a small C/C++ smoke test if appropriate.
2. Establish a common C/Fortran numerical test suite on native x86-64. Begin with arithmetic, special function references, and a modest least-squares problem.
3. Add a native AArch64 machine and repeat the architecture-independent tests without changing the mathematical problem.
4. Compare compiler optimization levels and strict versus relaxed floating-point options. Record error as well as performance.
5. Introduce the existing Zernike, coarray Monte Carlo, and least-squares research as the experimental framework matures.

## 7. Working discipline

One canonical repository. One common procedure. Native machines as computational resources, not filing cabinets. A result is recorded, staged with `git add -A`, committed, and pushed. Human intervention is for choosing the scientific question and interpreting evidence, not managing fragments.

> Humans should be dreaming and thinking. Not counting.

> Spack is not magic. It is discipline and common sense, institutionalized in software.

The objective is a durable numerical laboratory, not simply a larger collection of installed software. We should be able to ask a question, formulate an experiment, deploy it across the available machines, and study the result with confidence.

## References

- [Spack FTLC package review, PR #8679](https://github.com/spack/spack-packages/pull/8679)
- [FTLC Observatory](https://github.com/floquet/ftlc-observatory)
- [Spack documentation](https://spack.readthedocs.io/en/latest/)
- [Podman documentation](https://docs.podman.io/)
