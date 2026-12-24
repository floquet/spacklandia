# Spacklandia: Build Campaigns, Reaper, and Spack Observatory

**Design memorandum and restart guide**  
Daniel M. Topa — 18 December 2026  
Status: parked design; no new builder implementation has been commissioned or tested.

## 1. Purpose

Develop a reproducible, portable way to build scientific software collections on heterogeneous computing systems, preserve the evidence of every build, expose the resulting software through environment modules, and make the accumulated evidence available for systematic analysis.

The project grew out of practical experience managing HPC software environments across dozens of DOE computers, under considerable pressure to produce results. Those scripts were developed while learning Bash through trial by ordeal. The subsequent post-DOE work extended the approach to personal machines, multiple operating systems, and Docker containers.

The old scripts were effective operational tools, but the objective now is not to rehabilitate them line by line. Preserve their intent, retain the historical data, and develop a small, clean successor.

The research strategy is an existence proof: establish the concept, demonstrate it on real computers, and leave room for more extensive computer-science and engineering work. Do not attempt to solve every infrastructure problem before demonstrating the first useful result.

> Every build is an experiment. Every experiment produces evidence.

> Spacklandia produces the evidence. Spack Observatory interrogates the evidence.

> Reaper: harvest knowledge, not files.

### Immediate priority versus longer-term work

The immediate need is to run SPRNG on isotope for parallel random-number testing and long-duration numerical experiments. That need should not be made contingent on completing the builder, module hierarchy, SQL schema, or distributed infrastructure.

The longer-term builder project is parked by this memorandum. Resume it when it is useful, not as a prerequisite to the SPRNG research.

## 2. Starting state (verified during the discussion)

### 2.1 isotope

isotope is the user's canonical working machine for this effort. It is running Linux Ubuntu 26.04, with an Intel Xeon E5-2697 v2 (Ivy Bridge) CPU. It supports AVX but not AVX2, BMI1/BMI2, or FMA. Its Spack architecture reports `linux-ubuntu26.04-ivybridge`.

Four Spack checkouts were identified:

| Instance | Checkout | Observed revision / status |
|---|---|---|
| Main | `~/spack` | `3a1be26`, develop |
| Genesis | `~/spacktivity/genesis` | `1e5dbf2`, develop |
| Historical | `~/spacktivity/spack-isotope` | `b3a8d00`, develop |
| Package development | `~/spacktivity/spack-development` | Fresh clone; revision not yet recorded |

The new development instance was cloned successfully from Spack's GitHub repository. Its isolation, package repository, compiler detection, and build configuration have not been established. Do not source it on the assumption that these are already done.

At the time of inspection, the active instance was `~/spack`, with no active environment. Its named environments are `toolchain-gcc`, `toolchain-intel`, and `toolchain-llvm`. Its configured installation root is `$spack/opt/spack`. These environments and existing installations must not be contaminated by the experimental builder.

### 2.2 SPRNG: good news

SPRNG is **already installed** in genesis. It was invisible to a query against the main Spack instance. This is a concrete use case for Observatory: hostname alone cannot distinguish installations on a machine with multiple Spack roots.

| Property | Observed value |
|---|---|
| Package | SPRNG 5.0 |
| Spec | `sprng@5.0+fortran+mpi` |
| Build system | Autotools |
| Architecture | linux-ubuntu26.04-ivybridge |
| Compiler | GCC 16.2.0 for C, C++, Fortran |
| Compiler short hash | `qhdgdwg` |
| MPI | MPICH 5.0.2 |
| MPI short hash | `2g3e27i` |
| SPRNG full DAG hash | `ty3irhdrphtzkasveltlrw2q74nsixus` |
| Patch identifiers | `435b83b,f25bce0` |
| Installation prefix | `/home/dantopa/spacktivity/genesis/opt/spack/linux-ivybridge/sprng-5.0-ty3irhdrphtzkasveltlrw2q74nsixus` |

The following commands established the installation and its dependency tree:

```bash
"$HOME/spacktivity/genesis/bin/spack" find -lp /ty3irhd
"$HOME/spacktivity/genesis/bin/spack" find -ld /ty3irhd
```

**What is proved:** Spack reports an installed, patched SPRNG build, including Fortran and MPI support.

**What is not yet proved:** A user application has successfully linked to and executed this installation in this session; parallel stream behavior, long-run correctness, and Lmod deployment remain to be tested.

Immediate continuation (read-only first):

```bash
s="$HOME/spacktivity/genesis/bin/spack"
"$s" find -lp /qhdgdwg /2g3e27i
sprng_prefix=$("$s" location -i /ty3irhd)
printf 'SPRNG prefix: %s\n' "$sprng_prefix"
find "$sprng_prefix" -maxdepth 3 -type f | sort
```

Inspect headers, library names, and any installed demonstration programs before constructing the link line. Use the compiler and MPI from the recorded DAG, not whichever happen to be active in another Spack installation. Then compile a minimal serial test and a minimal MPI test, record seeds and stream identifiers, and verify actual execution. There is no need to rebuild SPRNG merely to begin these experiments.

### 2.3 Upstream package contributions

All three opened PRs had 24 of 24 checks passing, as reported by GitHub CLI in this session. No code changes were indicated at that point. Their merge status was reported as UNKNOWN; none had been merged in the observed results.

| PR | Contribution | Observed state |
|---|---|---|
| [8260](https://github.com/spack/spack-packages/pull/8260) | SPRNG: restore MPI Fortran and modern C++ build compatibility | Open; updated commit `6c7b277`; requested patch documentation included |
| [8267](https://github.com/spack/spack-packages/pull/8267) | SLATE: workaround for Intel oneAPI 2026.2.0 compiler failures | Open |
| [8268](https://github.com/spack/spack-packages/pull/8268) | STRUMPACK: workaround for Intel oneAPI 2026.2.0 compiler failure | Open; review required |

SPRNG's PR renames legacy functions that collide with `std::ignore` (C++17-era build context) and `std::identity` (C++20); the comments explain why these patches are needed. It also sets F77 to the MPI Fortran compiler, alongside FC, and removes obsolete binding checks. This is a useful case study for recording recipe and patch provenance.

The working copy of spack-packages was at `~/repos-isotope/github/spack-packages`. Its branch and exact revision must be verified before connecting a new instance to it. The published PR and the checkout used by a build are not interchangeable evidence.

### 2.4 Separate issue: developer-tool bootstrap on older CPUs

The main Spack instance on isotope failed to run `spack style` because its developer-tool bootstrap selected a Python environment under `linux-x86_64_v3`. Python exited with status -4, consistent with SIGILL. The CPU lacks the required instruction extensions.

Investigation of revision `3a1be26` found:

- `lib/spack/spack/bootstrap/environment.py` lists a developer-tools-x86_64_v3-linux-gnu mirror.
- `share/spack/templates/bootstrap/spack.yaml` sets generic targets, host_compatible:false, reuse:true, and disallows building Python and python-venv.
- Developer-tool bootstrap uses a separate mirror selection from the generic bootstrap sources; disabling the GitHub Actions sources did not solve this failure.
- The bootstrap schema supports `bootstrap:dev:enable_source`, which was set to true in the main-instance session. That is not itself a complete fix.
- The generated environment inspected was `~/.local/state/spack/bootstrap/environments/python3.14-x86_64-7d8fd/spack.yaml`.
- The system Python displayed venv help; successful environment creation was not separately tested.

The normal concretizer reported host_compatible:true and correctly detected Ivy Bridge. Do not change the ordinary target settings indiscriminately, or assume clearing caches repairs bootstrap. A later fix should address the generated bootstrap configuration and compatible source/binary selection, with a reproducible issue report if warranted. No final workaround was verified.

The upstream CI style check for PR 8260 passed. Local developer-tool bootstrap is therefore not a blocker for either that PR or using the existing SPRNG installation.

## 3. Historical assets and lessons

### 3.1 The original operating model

During the DOE work, a package list drove builds of scientific libraries such as PETSc. For each package, Spack commands recorded the specification, graph, package information, dependencies, and installed state. Build output was captured in a per-package transcript, ultimately under a per-host directory. Grep was the primary analysis mechanism.

That operational model mattered: it supported questions about heterogeneous HPC installations when comparable evidence was otherwise scarce. The new design should make those questions easier, not abandon the useful text artifacts.

The old scripts reveal an existing separation of responsibilities:

| Historical script | Role |
|---|---|
| phase-01.sh | Operating-system preparation |
| spack-prep.sh | Provisioning Spack and directories |
| set-environment.sh | Compiler, MPI, Python and LLVM selection |
| master-spack-build.sh | Orchestration |
| slave-spack-build.sh | Scientific builds |
| slave-python-build.sh | Python packages |
| build-environment.sh | Package collection |
| header-reaper.sh | Numbered steps, timing, file provenance |
| test-reaper.sh | Harvesting installations, configurations and YAML |
| master.sh, quick-python.sh | Python build workflows |

The eleven supplied historical Bash scripts passed syntax-only inspection in the earlier discussion. They were not executed. These are historical reference material, not templates to copy blindly. One early provisioning script contains password-related comments; sanitize any historical material before new publication.

### 3.2 Tramp steamer lessons

The old implementation was written under pressure. Its weaknesses are design requirements for the successor, not reasons to discard the underlying concept.

| Historical weakness | Required improvement |
|---|---|
| Same package repeated through info/spec/install blocks | Single authoritative list or manifest |
| Repeated or independent concretizations | Resolve once; derive subsequent work from concrete specs |
| Bare package names as filenames | Use campaign identifiers and concrete DAG hashes |
| Host alone as provenance | Host plus exact Spack instance, revisions and configuration |
| Uncoordinated background commands | Bound concurrency or stay serial until measured need exists |
| Probes running before and during installations | Distinguish intended DAG, pre-build state and post-build state |
| `spack install ... \| tee logfile 2>&1` | Redirect stderr before tee; capture both pipeline statuses |
| Filenames literally containing `2>&1` | Quote filenames, not redirection syntax |
| No reliable exit status | Record actual command exit codes and elapsed time |
| Text headers in JSON output files | Preserve valid pure JSON; store provenance separately |
| Repeated copies of lists/scripts | One canonical source; archival snapshots clearly identified as such |
| Automatic `git add -A` and commits | Publish only deliberately scoped reviewed artifacts |
| Dependence on current directory for Git | Use `git -C "$pSpacklandia" ...` |
| Broad sweeps of all YAML | Capture relevant configuration scopes and effective values |
| Global configuration changes | Verify instance-level isolation before edits |

Keep the script enunciator (timestamp plus script name), hostname and absolute working directory, command echoing, elapsed time, informative errors, and clear progress reporting. Do not require the human operator to type the same spec, identifier, or output folder twice.

### 3.3 Repository archaeology

The active Spacklandia repository is `floquet/spacklandia` on GitHub. On isotope its location is given by `$pSpacklandia`, observed as `/home/dantopa/repos-isotope/github/spacklandia`.

At the end of the synchronization work, main was clean, pushed and aligned with origin/main at `fd180eb`. That is the baseline for the parked builder project; recheck it before editing.

Existing structure (selected):

```text
spacklandia/
    beamer/
    builds/
        isotope/
            list-files/
            dependencies/
            find/
            graph/
            info/
            install/
            spec/
    dantopa/
    experiments/
        petsc-intel/
        upcxx/
    notes/
    pull-requests/
    scripts/
        spack-installer.sh
        install/
            spack-installer.sh
            experiment.sh
            list-tpl-test.txt
            list-tpl-compilers.txt
            list-tpl-infrastructure.txt
            list-tpl-science.txt
            list-tpl-numerical.txt
            list-tpl-hardware.txt
            list-tpl-parallel.txt
        gemini/
    yaml/
        isomer/genesis/...
```

Two installer revisions exist. The later top-level revision dropped some features and contains a list-files naming mismatch and an invalid-looking final function invocation. The nested revision has an automatic Git add/commit within the package loop and neither installer establishes reliable pipeline/command results. The recommendation is **start anew**, preserving these as historical material. Avoid accidentally invoking an old installer in a different repo.

The following additional repositories were identified:

- `floquet/builds`: historical scripts and build results.
- `floquet/spack_yaml`: README and isomer/genesis hierarchy, apparently a newer archive; duplication with Spacklandia has not been verified.
- `floquet/spack-packages`: package recipe development.
- `dantopa/spack-observatory` on GitLab: separate inventory and analysis project.

### 3.4 Reaper's historical archive

The post-DOE Reaper (2021–2022) lives in:

```text
~/repos-isotope/github/builds/scripts-spack/reaper/
    header-reaper.sh
    header-reaper.zsh
    test-reaper.sh
    test-reaper.zsh
```

Its destination was `builds/results-spack/`, including the Bash layout:

```text
results-spack/echo/<configuration>/<spack-tag>/<timestamp>/yamls/
```

Other paths include architecture, machine, OS, distribution and container labels. The archive contains observations from ehecoatl, xiuhcoatl and quaxolotl, involving native macOS and multiple Linux distributions. These are personal post-DOE experiments, not a recovered DOE dataset.

The acquisition method swept every YAML beneath ~/.spack and SPACK_ROOT. Observed filename frequencies include 7,824 repo.yaml files, 300 spack.yaml files, 216 modules.yaml files, 188 packages.yaml files, 156 config.yaml files, and 148 compilers.yaml files. The subset under yamls/.spack contains 67 compilers.yaml, 36 config.yaml, 36 bootstrap.yaml, 33 spec.yaml, and 4 packages.yaml, among others.

This is "desperate accumulation" transformed into a useful retrospective dataset. The problem with indiscriminate acquisition is that package-repository metadata and test fixtures overwhelm the meaningful configuration decisions.

Preserve this archive in place. Do not import everything into Git or a new database uncritically. A future historical-ingestion experiment can classify files by origin/scope, detect byte-identical files, and extract semantically relevant information without losing the original path. Review for sensitive values before publication.

## 4. Architecture: division of responsibility

| Component | Responsibility | Boundary |
|---|---|---|
| Spacklandia | Version-controlled campaign definitions and orchestration | Defines and executes the experiment |
| Spack | Concretizes, builds, installs and maintains a software database | Source of installed and concrete package facts |
| Reaper | Acquires evidence and captures provenance | Can operate without Observatory or SQL |
| Spack Observatory | Ingests, indexes, compares and queries observations | Analysis, not installation orchestration |
| Lmod | Makes installed software available to applications | Deployment interface |
| Mirrors | Source archives and, where appropriate, compatible binaries | Transport and offline build support |
| Scientific applications | Verify and use installed libraries | Application tests separate from installation status |

An installation is not the same thing as an application test. A successful concretization is not the same thing as a successful installation. Keep these facts independently reportable.

Observatory must not be a runtime dependency of the builder. A remote system, including an offline HPC node, should be able to emit a self-contained campaign record. Evidence can be imported later. Similarly, a Reaper inventory of an existing installation must not require the builder or force a rebuild.

The first demonstration needs only simple Bash, ordinary Spack commands, plain files and JSON. Python and SQLite can handle ingestion downstream. There is no requirement for a daemon, web application, new package manager, or distributed execution service.

## 5. Configuration and isolation

### 5.1 What must remain isolated

A separate Spack checkout is necessary for some experiments, but not sufficient for isolation. User configuration, state, caches, package-repository clones, compiler settings, and bootstrap data may otherwise be shared.

Before the first new build, inventory and verify:

- Exact Spack executable and checkout revision.
- User, site, system and environment configuration scopes in effect.
- State and data directories, bootstrap root, install-tree root, staging area and logs/cache locations.
- Upstream installation trees and any reuse settings.
- Active named or directory environment, if any.
- Effective package repository order, namespaces and recipe origins.
- Module output roots and active module search paths.
- Shared mirrors intentionally allowed for source reuse.

For development, choose explicit isolated roots and a clean invocation context. Do not silently switch the user's main shell to a different Spack instance. Write a single canonical initializer in Spacklandia only after the procedure has been proven. Then select an instance deliberately; verify the effective settings before any mutating command.

Use the existing spack-packages working copy for package development when suitable, rather than duplicating recipes or modifying the main managed builtin repository. Pin or record the exact recipe commit and dirty state. Check namespace/repository precedence; do not assume registering two copies of builtin is harmless. A working tree may change, so record a reviewed diff (or require a clean commit) for reproducibility.

Specific option names and configuration schemas must be checked against the actual Spack revision when implementation starts. No unverified setup commands are being prescribed here.

### 5.2 Intent versus outcome

Keep authored manifests separate from harvested YAML. The existing yaml/ directory is an archive. It is not the obvious place for canonical campaign manifests.

Proposed additive structure:

```text
spacklandia/
    campaigns/
        sprng/
            spack.yaml
        petsc/
            spack.yaml
    scripts/                 # existing historical scripts preserved
        campaign/            # proposed home for new implementation
    builds/                  # existing records preserved
    experiments/
    notes/
    yaml/                    # discovered historical YAML
```

This is a proposal. The exact new script location and naming have not been selected.

Prefer native Spack environment manifests over inventing another package-list configuration language. An environment expresses the abstract package requirements, compiler/MPI choices, variants and other constraints. Its lockfile captures the concrete dependency graph. A build campaign is one execution of a definition, with its own time, host and outcome.

A campaign may be a single package, a compiler toolchain, a collection of scientific libraries, or a complete scientific application environment. Do not force unrelated historical TPL lists into one giant environment; separate collections whose dependency constraints or experimental purposes differ.

A later migration can derive the new environment definitions from the seven existing categorized TPL lists, then retire redundant live lists only after verifying equivalent intent.

### 5.3 Toolchain selection

Centralize shared requirements; avoid manually repeating a compiler version or MPI implementation in independent scripts. Environments can use shared configuration deliberately, but the first experiment should remain self-contained and easy to inspect.

For First Light, use the existing SPRNG build's requirements as a starting point: SPRNG 5.0 with Fortran and MPI, GCC 16.2.0, MPICH 5.0.2, Ivy Bridge on isotope. These are observed facts, not proof that another revision can immediately concretize the same abstract constraints. Copy no DAG hash into a manifest as a substitute for understanding the desired experiment.

## 6. Build campaign: unit of work

### 6.1 Identity and artifact layout

The old per-host hierarchy is useful. Extend it so that repeated experiments and different Spack instances cannot overwrite one another.

Proposed layout:

```text
builds/
    <host>/
        <instance-id>/
            <UTC-campaign-id>/
                provenance.json
                manifest/
                    spack.yaml
                    spack.lock
                configuration/
                    effective/
                    blame/
                    sources/
                inventory/
                    before.json
                    after.json
                spec/
                    <name>-<dag-hash>.txt
                    <name>-<dag-hash>.json
                graph/
                    <name>-<dag-hash>.dot
                info/
                    <name>.txt
                install/
                    campaign.log
                verification/
                    <test-id>.log
                modules/
                    inventory.txt
                results.json
```

This retains the historic builds/<host> convention rather than imposing an extra spack-output directory. The proposal is not implemented. The campaign ID should be unique even when two jobs start in the same second; use UTC and, if needed, a generated suffix. Record the exact canonical Spack root in provenance; a basename alone may collide. If the path moves, preserve an instance identity distinct from the path.

Name concrete package artifacts from the actual concrete DAG hash, not manually entered package names and versions. Package information describes the recipe, not necessarily a particular build; it can be collected once per relevant recipe revision.

Artifacts are immutable after completion, except for explicit append-only corrections or a documented recovery process. Re-running a campaign produces a new observation. Never overwrite a failed attempt with a successful attempt.

The archived manifest/lockfile are evidence copies, not second editable sources of truth. The repository's campaign definition remains the authoritative input. Store a digest or equivalent provenance for the copies.

### 6.2 Execution sequence

A minimal orchestrator should perform these steps:

1. Validate arguments and selected definition; echo the script path, host, working directory, and UTC start time.
2. Verify the intended Spack instance and isolation boundaries before any installation.
3. Create a unique campaign output location, with guarded path checks.
4. Collect provenance and the pre-build inventory.
5. Work from the authored manifest, using a deliberate campaign workspace if Spack needs to generate or modify a lockfile.
6. Concretize once. Capture command, elapsed time, result, concrete lockfile, and machine-readable graph data.
7. If concretization fails, preserve the evidence, mark installation as not attempted, and end that campaign.
8. Install the concretized environment without silently reconcretizing. Record the install transcript, real exit status, and elapsed time.
9. Obtain the post-build installed inventory, even after a build failure when the installation database remains readable.
10. Collect per-root concrete specs and graphs from the resolved DAG, not independent solves of ambiguous abstract requests.
11. Record package information and, if useful, the dependency relation for each root.
12. Run any appropriate application verification cases on successfully installed components.
13. Generate or verify modules if the campaign includes a module deployment step.
14. Finalize the result summary, preserving partial results and all relevant failures.
15. Review the evidence; commit/publish intentionally and separately from installation.

For the initial single-package experiment, serial orchestration is entirely adequate. Parallelism inside a Spack build is different from running multiple simultaneous Spack commands. Avoid launching competing concretizations while the installer is also changing the database. Controlled concurrency can be a later enhancement, preferably measured rather than assumed.

### 6.3 Logging and failure semantics

Keep terminal output visible and capture both stdout and stderr. The essential Bash pattern is:

```bash
# Illustration only: not a complete installer.
spack install 2>&1 | tee "$logfile"
statuses=("${PIPESTATUS[@]}")
install_status=${statuses[0]}
tee_status=${statuses[1]}
```

Capture PIPESTATUS immediately, before another command replaces it. If using errexit, structure the pipeline within an explicit conditional or otherwise ensure both statuses can be captured even on failure. Check both statuses; a successful install with a failed transcript is a different situation from a failed install.

Use shell arrays for command arguments, quote paths, and print the actual command using safe formatting (e.g. printf %q). Never use eval on a package list. Record raw elapsed seconds as well as a readable duration. Reserve nonzero process exit status for campaign failure, while distinguishing skipped, failed, not attempted, installed, reused, and verification-failed package outcomes in the durable record.

A long-running experiment should be restartable from its definition, not by guessing which lines of an old script to comment out. For interrupted builds, mark an incomplete campaign explicitly; do not fabricate a final successful result. A subsequent campaign can reuse installations if that is part of its recorded policy.

### 6.4 Git publication

No automatic git add -A, commit or push during the builder loop. The build must not stage unrelated changes, and Git's working directory must be explicit. Large logs may be unsuitable for permanent ordinary Git storage; decide later which raw data and summaries to retain in Git versus an external evidence store.

Keep the single authoritative builder source under Spacklandia. A PATH entry or launcher may refer to it, not maintain a second copy. Maintain the user's directory-return rule: shell commands that change directory should return to their initial directory; prefer absolute paths, git -C, or a subshell to avoid changing it in the first place.

## 7. Reaper 2.0: purposeful acquisition

The Reaper is the evidence collector. It should work against any selected Spack instance, including one the builder did not create. It can collect before/after snapshots for campaigns or periodic independent observations.

Collect three classes of evidence:

1. **Configuration**: effective values and their sources; relevant original authored files.
2. **Inventory**: installed concrete specs, dependency relationships and architecture.
3. **Experiments**: input manifests, resolved lockfiles, actual commands, timestamps, output and results.

Candidate acquisition commands to verify against the selected revision:

| Command/artifact | Purpose |
|---|---|
| spack arch | Detected architecture |
| spack --version and Git revision | Tool identity |
| spack find --json | Machine-readable installed specs |
| spack find -ld | Human-readable dependency view |
| spack find -lp | Human-readable prefixes |
| spack repo list | Active recipe repository locations |
| spack config get <section> | Effective settings |
| spack config blame <section> | Scope/file provenance |
| spack compiler list | Discovered compilers |
| spack env status | Active environment |
| spack.yaml, spack.lock | Abstract intent and concretized DAG |
| spack info <package> | Package/recipe description |
| spack graph (concrete spec) | Dependency visualization |
| Module listing and selected modulefiles | Deployment evidence |

Use the effective configuration alongside precisely identified source files. Do not archive every YAML under SPACK_ROOT, installed prefixes, or Spack test repositories. A large collection of fixtures is not a picture of the active configuration.

Store machine-readable output as valid JSON, with diagnostic stderr captured independently and return status checked. Write to a temporary file, validate, and publish it only when complete. An absent or failed probe is a fact, not evidence that the inventory is empty.

Protect credentials and sensitive data: configuration may include mirror tokens, private endpoints, identifiers, site details or internal paths. Collect authorized operational knowledge only; never collect another user's credentials or publish private site details without authorization. Redact appropriately and record that redaction occurred. Keep raw sensitive evidence out of public Git repositories. Preserve enough sanitized provenance for interpreting the results.

## 8. Observatory integration

The Spack Observatory already has a working initial experiment: archived output of spack find --json from isomer, and loading raw specification objects into SQLite.

Earlier work recorded a sample of 325 specifications, with keys including name, version, hash, arch, dependencies, external, namespace, parameters, patches, annotations, provided_virtuals, and package_hash. The sample was under snapshots/isomer/20261217T043638Z.json. That is a useful existing ingestion contract; verify the repository state when resuming.

### 8.1 Separation of storage and analysis

Do not couple campaign execution to a particular database schema. Raw JSON is the interchange evidence; SQLite is a derived index that can be rebuilt. Preserve raw snapshots with checksums and provenance. Version appropriate source JSON and schema definitions while keeping the generated SQLite database outside Git.

Proposed data model (conceptual, not SQL DDL):

| Relation | Represents |
|---|---|
| hosts | Machine identity and observed architecture |
| instances | Distinct Spack installations/checkouts |
| snapshots | Inventory observation at a time and instance |
| specs | Concrete specs identified by DAG hash, with raw payload |
| observations | Which specs were present in which snapshot |
| dependencies | Parent/child hash relationships and dependency types |
| campaigns | Build attempt and manifest/lockfile provenance |
| campaign_roots | Requested roots and resolved concrete identities |
| command_results | Phase, argv, time, exit status, evidence references |
| repositories | Recipe source revision, path, namespace, dirty state |
| verifications | Application test outcomes |
| modules | Module names, corresponding installed specs, roots |

Do not assume two machines with the same hash share a physical installation. A DAG hash identifies a concrete configuration, while the instance/snapshot/prefix relationship identifies an observed installation. Build attempt ID, concrete package hash, installation location, campaign execution ID, and snapshot time answer different questions. Keep them separate.

Use schema versioning for evidence envelopes, define the difference between null and absent values, and reject malformed JSON with an intelligible error. Avoid inventing values for unavailable fields. Ingestion should be idempotent for an unchanged observation; interrupted or repeated imports must not fabricate extra build attempts.

### 8.2 Proposed evidence contract for the builder

A minimal provenance.json might look like the following **illustrative record** (not the result of an actual new campaign):

```json
{
  "schema_version": 1,
  "campaign_id": "example-utc-campaign",
  "campaign_definition": "sprng",
  "host": "isotope",
  "spack_instance": "spack-development",
  "spack_root": "/home/dantopa/spacktivity/spack-development",
  "spack_revision": null,
  "recipe_repositories": [],
  "architecture": "linux-ubuntu26.04-ivybridge",
  "started_utc": null
}
```

A corresponding results.json would identify phase outcomes, timestamps, exit codes, artifact paths, and the concrete root hashes if resolved. Never publish this illustrative record as an observation; every value in a real record must be obtained from the actual invocation. Use a serializer rather than hand-built shell-quoted JSON.

For First Light a campaign envelope plus raw inventory files and the lockfile is sufficient. Extract per-command timings and normalized dependency tables later when the query needs justify them.

### 8.3 Questions that justify the infrastructure

- Where is SPRNG installed on isotope, and which exact compiler and MPI were used?
- Which Spack instance offers a given library, and what is its prefix?
- Which packages depend on hypre? Which dependency types are involved?
- Which PETSc installations include a particular STRUMPACK configuration?
- Which machines have successful builds with Intel versus GCC?
- Which compiler/architecture combinations fail an otherwise comparable build?
- How do dependency DAGs differ between two toolchains?
- What changed between two observations of the same installation?
- Which builds include locally patched recipes?
- Which packages are exposed through Lmod, and which have passed an application test?
- Which packages are shared among hosts, which are host-specific, and which sources must be mirrored to reproduce them?

Build-time comparisons require qualifications: host, concurrency, reused dependencies, cached binaries, build flags, versions, and whether timing includes dependency work. Do not rank compilers on unqualified wall-time data.

## 9. Lmod and applications

Spack creates installations; modules expose them. The goal is to let a scientist select a coherent toolchain and application library without manually constructing dozens of PATH, library and include variables.

For the first module demonstration:

1. Identify the current module system (Lmod or Tcl Environment Modules) on the chosen machine.
2. Select an isolated module output tree associated with the actual Spack instance.
3. Configure modules using the Spack revision's supported schema.
4. Generate or refresh modulefiles for the selected concrete software.
5. Inspect the module hierarchy and names.
6. In a clean shell, use only the intended module search tree; load the compiler, MPI and SPRNG as the hierarchy requires.
7. Verify actual compiler/MPI paths and SPRNG include/library discovery.
8. Re-run the same application test used before module deployment.
9. Record the module list, loaded module identities, resolved executable paths and test result.

Do not assume an automatic module hierarchy is correct. Module generation is distinct from module loading, and a successful module load is distinct from a successful numerical test. Preserve these independent outcomes.

Longer term, investigate compiler/MPI hierarchical module layouts, user-facing naming/version policies, default module selection, and coexistence of multiple independent toolchains. No global MODULEPATH edits should be required for First Light.

## 10. Incremental development roadmap

| Experiment | Purpose | Evidence / exit criterion |
|---|---|---|
| 0: Recover SPRNG | Unblock immediate science | Existing genesis spec, prefix, compiler, MPI identified; serial and MPI executable verified separately |
| 1: Manual First Light | Prove end-to-end procedure | One selected development instance, one manifest, one lockfile, install transcript, before/after inventories, result |
| 2: Canonical runner | Turn demonstrated commands into a small reusable script | One manifest drives all steps; no duplicate spec inputs; logs and real failure status |
| 3: Reaper | Independent observation of already-installed software | Structured inventory plus effective configuration and provenance from selected instance |
| 4: Observatory ingest | Connect build evidence to useful queries | Import demonstrator and answer where SPRNG is installed, how built, and dependency identity |
| 5: Module deployment | Demonstrate application access | Module load followed by successful application test |
| 6: Second host | Test portability | Same definition processed on another host with its own evidence; differences preserved |
| 7: Multi-package campaign | Expand to genuine scientific collections | Small TPL list or PETSc environment, reliable failure recording, controlled reuse |
| 8: Historical ingest | Learn from the old Reaper archive | Classify one old snapshot; query meaningful configuration items without sweeping fixtures |
| 9: Scaling | Explore DOE-style distributed operation | Explicit requirements for offline data transfer, mirror management and bounded concurrency |

The numbering is proposed and not a commitment to execute all experiments before doing useful work. In particular, Lmod is an independent demonstration and may be moved earlier if it solves an immediate need.

### A small First Light acceptance test

The new builder has proved its initial purpose when:

- One operator selects one isolated instance and one campaign definition.
- The selected Spack revision and package recipe revisions are recorded without extra manual transcription.
- One environment is resolved and its concrete closure preserved.
- Installation succeeds or fails with a truthful, durable result.
- A transcript and machine-readable inventory survive either outcome.
- An installed root can be found by hash and linked to the campaign and its evidence.
- An Observatory query finds the result without scraping filenames.
- A second invocation does not overwrite the first or disturb other installations.
- A minimal application test, if requested, has a separately recorded outcome.

Only then generalize the runner. No speculative infrastructure should be a prerequisite for this existence proof.

## 11. Restart checklist

When returning to this project:

1. Read this memo and inspect the current status of Spacklandia; do not assume its December 2026 state still holds.
2. Confirm the immediate scientific need and whether the genesis SPRNG tests have been completed.
3. Recheck the four Spack instances. Inspect the exact revision of the new development checkout.
4. Review relevant source configuration and establish explicit isolation before modifying anything.
5. Confirm the package repository checkout and PR state; use an approved recipe revision for the new campaign.
6. Choose a home for authored campaign definitions and the new canonical builder; preserve the historical scripts.
7. Agree on the smallest evidence layout, run one manual campaign, and inspect its output before writing orchestration.
8. Design the runner from the demonstrated steps, test error cases, and commit the source deliberately.
9. Collect Reaper snapshots and integrate a minimal Observatory query.
10. Demonstrate application use through modules when appropriate; expand only after First Light.

Suggested read-only baseline commands (execute on isotope; no directory changes):

```bash
printf '%s:%s\n' "$(hostname -s)" "$PWD"
git -C "$pSpacklandia" status --short --branch
git -C "$pSpacklandia" --no-pager log -1 --oneline
for root in "$HOME/spack" "$HOME/spacktivity/"*; do
    [[ -d "$root/.git" ]] || continue
    printf '\n%s\n' "$root"
    git -C "$root" --no-pager log -1 --oneline
done
"$HOME/spacktivity/genesis/bin/spack" find -lp /ty3irhd
```

The local environment and any paths named here are historical observations of isotope, not locations accessible to the author of this memorandum. No new isolated configuration or campaign has been implemented. No existing repository content was edited to produce this memo.

## 12. Open decisions (deliberately deferred)

- Exact instance identifier and isolated state/configuration layout.
- Final directory names for new campaign tooling.
- Whether to use a single common manifest with host-specific includes or separate definitions for materially different experiments.
- When and how to permit reuse and binary caches, especially across older CPUs.
- What portion of campaign evidence belongs in ordinary Git and what belongs in a separate archive.
- Minimal metadata envelope and schema evolution strategy.
- Whether to implement the generic runner entirely in Bash or use a small structured-data helper.
- How to deduplicate and classify historical Reaper YAML without losing provenance.
- Module naming and hierarchy policy across compiler and MPI combinations.
- Offline mirror transport and later distributed execution model.
- Repair/report of isotope's developer-tool bootstrap defect.

These are legitimate future design decisions, not prerequisites to using SPRNG.

## Closing perspective

The first generation of scripts moved cargo across a fleet of HPC systems under pressure. The second generation should make that experience reproducible, interrogable and portable. Keep the human-readable records that made grep useful, add structured evidence that makes SQL useful, and let one small, successful build campaign establish the approach.

The scientific contribution is the demonstration that the software environments themselves can be treated as observable experimental objects.

For now: get SPRNG running, collect numerical results, and return to the builder when ready.
