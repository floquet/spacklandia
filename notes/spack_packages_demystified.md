# Spack Packages Demystified: Working with Makefile Codebases

A practical, no-nonsense guide to how Spack orchestrates multi-Makefile repositories, discovers dependencies statically, runs tests, and manages its directory layout.

---

## 1. How Spack Views a Large Makefile Codebase

In a large codebase, you should expect a **tree of Makefiles**—one top-level coordinator Makefile that recursively hands off work to sub-Makefiles in individual directories (`src/`, `lib/`, `tests/`), or a single root Makefile that pulls in smaller `.mk` rule fragments. Either way, there is almost always one main entry point at the root.

* **Invoking the Makefiles:** Spack does not try to untangle sub-Makefiles itself. You point Spack at the single top-level Makefile and hand it the list of targets and variables (such as which compiler to use) that you would normally type at the command line, and Spack lets the root Makefile orchestrate the rest of the tree.
* **Setting up tests:** Spack separates **build-time tests** from **install-time smoke tests**:
  * **Build-time tests:** Tell Spack which `make` target runs the test suite (e.g., `make check` or `make test`) right after compiling, before anything gets copied to its final installation home.
  * **Post-install smoke tests:** Tell Spack to run the freshly installed binary against a tiny sanity input to prove it launches and links properly in its final prefix.

---

## 2. Pointing Spack at the Master Makefile

In `MakefilePackage`, you point Spack to a non-root master `Makefile` using a single class attribute—`build_directory`—or omit it completely if the master `Makefile` sits at the repository root:

```python
class Sonic(MakefilePackage):
    ...
    # Only needed if the master Makefile is NOT in the root directory
    build_directory = "src"
```

### How Spack Resolves the Entry Point
* **Master `Makefile` is at the repository root:** Omit `build_directory`. `MakefilePackage` defaults to running `make` in the top-level staged directory.
* **Master `Makefile` is in a subdirectory (e.g., `src/` or `linux/`):** Set `build_directory = "src"`. Spack automatically runs `make -C src ...` for `build()`, `install()`, and `check()`.
* **Master file has a non-standard name (e.g., `Makefile.linux`):** Pass `-f Makefile.linux` inside `build_targets`:
  ```python
  @property
  def build_targets(self):
      return ["-f", "Makefile.linux", f"CXX={spack_cxx}"]
  ```

---

## 3. Running the Build Phase After Staging

Once `spack install --until stage <pkg>` succeeds, you can trigger the Makefile sequence and stop immediately after compilation—before attempting `make install`:

```bash
spack install --until build <pkg>
```

### What Happens Under the Hood
1. **Skips `fetch` and `stage`:** Spack reuses the unpacked source already sitting in the stage directory.
2. **Enters `build_directory`:** Spack moves into `build_directory` (or the repository root by default) and runs `make -j<N>` using Spack's compiler wrappers (`CC`, `CXX`, `FC`).
3. **Stops before `install`:** Execution halts right after compilation finishes so you can inspect the built artifacts before implementing `def install(self, spec, prefix):`.

---

## 4. Static Dependency Discovery (No Trial-and-Error)

You do not need to rely on compiler blowups to guess `depends_on(...)` lines. Every external dependency leaves a static footprint in three places inside the staged source tree:

1. **Linker flags & library variables in the Makefiles:**
   Scan all `Makefile`s and `.mk` fragments for `-l<name>`, `LDFLAGS`, `LIBS`, `pkg-config`, or external path variables (`MPI_HOME`, `HDF5_DIR`, `BOOST_ROOT`). Every `-l` flag maps directly to a Spack `depends_on(...)` package.
2. **External `#include` headers and Fortran `use` modules:**
   Any `#include <...>` or `use <module>` outside the language standard library and your own internal headers is a Spack dependency (e.g., `#include <mpi.h>` $\to$ `depends_on("mpi")`, `#include <hdf5.h>` $\to$ `depends_on("hdf5")`, `use netcdf` $\to$ `depends_on("netcdf-fortran")`).
3. **Visual Studio `.vcxproj` files (if present):**
   MSBuild project files store an explicit XML list of external dependencies under `<AdditionalIncludeDirectories>` and `<AdditionalDependencies>`.

### One-Shot Audit Commands (Run Inside `spack cd <pkg>`)

```bash
# 1. All external library flags and paths across Makefiles
grep -rnE '(-l[a-zA-Z0-9_+-]+|pkg-config|_DIR|_ROOT|_HOME)' --include='*Makefile*' --include='*.mk' .

# 2. All system/third-party headers and Fortran modules
grep -rnE '^[[:space:]]*(#include[[:space:]]*<|use[[:space:]]+)' src/ \
  | sed -E 's/.*(#include[[:space:]]*<[^>]+>|use[[:space:]]+[a-zA-Z0-9_]+).*/\1/' \
  | sort -u

# 3. Visual Studio's explicit dependency list (if .vcxproj files exist)
grep -rnE '<Additional(IncludeDirectories|Dependencies)>' --include='*.vcxproj' .
```

Filter out standard library headers (`<vector>`, `<cstdio>`, `iso_fortran_env`, etc.) and internal project headers; every remaining entry becomes one `depends_on(...)` declaration in `package.py`.

---

## 5. Spack's Directory Layout & How to Reveal It

Spack creates four distinct directories across a package's lifecycle. Use `spack location` to print the exact path of each one:

| Directory Role | What Spack Puts Inside | Default Location | Command to Reveal Path |
| :--- | :--- | :--- | :--- |
| **Package Recipe (`package.py`)** | Your `package.py` and any `.patch` files | `<repo_root>/packages/<pkg>/` | `spack location -p <pkg>` |
| **Stage Directory** | Temporary build workspace, logs (`spack-build-out.txt`, `spack-build-env.txt`), and extracted source | `$tempdir/$user/spack-stage/spack-stage-<pkg>-.../` | `spack location -s <pkg>` |
| **Source Directory** | The unpacked source tree *inside* the stage directory (`spack-src/`) | `<stage_dir>/spack-src/` | `spack location -S <pkg>` |
| **Install Prefix** | Final compiled binaries, libraries, headers, and `.spack` metadata | `$SPACK_ROOT/opt/spack/<arch>/<compiler>/<pkg>-<ver>-<hash>/` | `spack location -i <pkg>` |

*(Spack also caches downloaded archives/mirrors under `$SPACK_ROOT/var/spack/cache/` and writes module files under `$SPACK_ROOT/share/spack/modules/` or `lmod/`.)*

### Quick Navigation & Inspection Commands

```bash
# Jump directly into the unpacked source tree (spack-src/)
spack cd <pkg>

# Jump into the outer stage directory (to inspect spack-build-out.txt or spack-build-env.txt)
cd "$(spack location -s <pkg>)"

# Jump into the final installed prefix
spack cd -i <pkg>

# Print all four paths for <pkg> at once
for flag in -p -s -S -i; do
    echo "$flag : $(spack location $flag <pkg> 2>/dev/null || echo 'not created yet')"
done
```

> **HPC Tip:** On HPC systems where `/tmp` has limited space, override `build_stage:` in `~/.spack/config.yaml` to point Spack's stage directories to a larger scratch or project filesystem.