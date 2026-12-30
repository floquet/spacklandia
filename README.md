# spacklandia

Reproducible Spack package recipes, environment specifications, build telemetry, and operational documentation across workstations (`isomer`, `isotope`, `isotone`).

## Repository Layout

```text
spacklandia/
├── beamer/                  # LaTeX Beamer slide decks on Spack & HPC toolchains
├── builds/                  # Captured build outputs, specs, dependency graphs, and file manifests per host
│   ├── isotone/             #   dependencies, find, graph, info, install, list-files, spec
│   └── isotope/             #   dependencies, find, graph, info, install, list-files, spec
├── dantopa/
│   └── spack_repo/
│       └── dantopa/         # Local custom Spack repository namespace (`dantopa`)
├── environments/            # Managed Spack environment definitions (`spack.yaml`)
├── experiments/             # Compiler and solver isolation tests (`petsc-intel`, `upcxx`)
├── issues/                  # Upstream bug reproductions and diagnostics (`upcpp`)
├── notes/                   # Architecture, packaging playbooks, and host runbooks
│   ├── hosts/               #   Host-specific toolchain baselines (`isomer`, `isotope`, `isotone`)
│   ├── packages/            #   Package design notes (`sonic`, `cppgm`, `sprng`)
│   └── workflows/           #   Offline/air-gapped packaging and build capture protocols
├── pull-requests/           # Upstream Spack package patches, logs, provenance, and recipes (`sprng-build`)
├── results/                 # Verified environment test outputs and benchmark logs
├── scripts/                 # Automation scripts (`gemini/`, `install/`)
└── yaml/                    # Host-scoped bootstrap configurations (`isomer/genesis`)
```

## Core Conventions

1. **Deterministic Build Capture:** Every production build on `isomer`, `isotope`, or `isotone` records `spack spec -Il`, `spack graph`, `spack find -lv`, `spack info`, and `spack location` artifacts under `builds/<host>/`.
2. **Namespace Isolation:** Custom and proprietary packages reside under `dantopa/spack_repo/dantopa/packages/<pkg>/package.py` so upstream Spack updates never collide with local recipes.
3. **Compilable Baselines:** Environment scripts (`spack-caf.sh`, `spack-caf-sprng.sh`) pin concrete spec hashes and compiler versions (`GCC 15.2.0`, `GCC 16.2.0`, `MPICH 5.0.2`, `OpenCoarrays 2.11.0`, `SPRNG 5.0`).
