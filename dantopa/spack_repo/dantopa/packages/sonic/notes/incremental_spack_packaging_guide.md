# Incremental Spack Packaging Guide (`MakefilePackage`)

A step-by-step workflow for building and debugging a Spack `package.py` one phase at a time without fighting the entire build pipeline at once.

---

## 1. The Four Phase-Stop Commands (`--until`)

Spack allows you to halt `spack install` immediately after any build phase using `--until <phase>`:

| Step | Command | What Runs | What Stops |
| :--- | :--- | :--- | :--- |
| **1. Stage** | `spack install --until stage <pkg>` | Downloads/copies archive, checks `sha256`, extracts source | Stops before `patch`, `edit`, `build`, `install` |
| **2. Edit** | `spack install --until edit <pkg>` | Applies `patch(...)` files and runs `def edit()` | Stops before `make` (`build`) |
| **3. Build** | `spack install --until build <pkg>` | Runs `make` with `build_targets` | Stops before copying files into `prefix` |
| **4. Install** | `spack install <pkg>` | Runs `def install()`, fixes RPATHs, registers in DB | Full completion |

### Resetting Between Edits to `package.py`
When you modify `package.py` and want to re-test a phase cleanly:
```bash
spack clean <pkg>                  # Removes the staged source directory
spack install --until <phase> <pkg>
```

---

## 2. Step-by-Step Build Progression

### Step 1: Fetch & Stage Only (7-Line Minimal `package.py`)
Start with zero dependencies and zero methods. Just verify that Spack can parse the recipe, concretize the spec, verify the checksum, and unpack the source tree.

```python
from spack.package import *


class Sonic(MakefilePackage):
    """Internal Sonic application."""

    homepage = "https://internal.invalid/sonic"
    url = "file:///path/to/sonic.tar.gz"

    version("0.1.0", sha256="<64-character-sha256>")
```

**Run & Verify:**
```bash
spack spec -I sonic                 # 1. Confirm syntax & concretization
spack install --until stage sonic   # 2. Fetch & unpack, then stop
spack cd sonic                      # 3. Jump into the staged source directory
pwd && ls -la
```

---

### Step 2: Declare Compilers, Dependencies & Edits (`--until edit`)
Once inside `spack cd sonic`, inspect the `Makefile` for required languages, third-party libraries, and hardcoded paths. Add `depends_on(...)` and optional `edit()` rules:

```python
from spack.package import *


class Sonic(MakefilePackage):
    """Internal Sonic application."""

    homepage = "https://internal.invalid/sonic"
    url = "file:///path/to/sonic.tar.gz"

    version("0.1.0", sha256="<64-character-sha256>")

    # Languages & build tools
    depends_on("c", type="build")
    depends_on("cxx", type="build")
    depends_on("gmake", type="build")

    # External libraries (uncomment/add as discovered in Makefile)
    # depends_on("mpi")
    # depends_on("hdf5+cxx")

    def edit(self, spec, prefix):
        # Optional: rewrite hardcoded compiler or paths in Makefile
        # makefile = FileFilter("Makefile")
        # makefile.filter(r"^CXX\s*=.*", f"CXX = {spack_cxx}")
        pass
```

**Run & Verify:**
```bash
spack clean sonic
spack install --until edit sonic
spack cd sonic
git diff || diff -u Makefile.bak Makefile   # Verify FileFilter/patch changes
```

---

### Step 3: Compile Only (`--until build`)
Pass Spack's compiler wrappers (`spack_cc`, `spack_cxx`, `spack_fc`) and any required flags into `make` via `build_targets`:

```python
    @property
    def build_targets(self):
        return [
            f"CC={spack_cc}",
            f"CXX={spack_cxx}",
            # f"FC={spack_fc}",
        ]
```

**Run & Verify:**
```bash
spack clean sonic
spack install --verbose --until build sonic
```

**If Compilation Fails — Drop into the Exact Spack Build Shell:**
```bash
spack build-env sonic -- bash
spack cd sonic
make CC="$CC" CXX="$CXX"            # Test make flags interactively without re-staging
```

---

### Step 4: Copy Artifacts to `prefix` (Full `spack install`)
Once `--until build` produces the compiled binaries and libraries inside the stage directory, inspect what was built (`find . -maxdepth 3 -executable -type f`) and implement `install()`:

```python
    def install(self, spec, prefix):
        # Option A: If the Makefile provides an install rule:
        # make("install", f"PREFIX={prefix}")

        # Option B: Manual installation into Spack prefix directories:
        mkdirp(prefix.bin)
        install("sonic", prefix.bin)

        # If libraries or headers exist:
        # mkdirp(prefix.lib)
        # install("libsonic.so", prefix.lib)
        # mkdirp(prefix.include)
        # install_tree("include", prefix.include)
```

**Run & Verify:**
```bash
spack clean sonic
spack install --verbose sonic
spack find -lv sonic
find "$(spack location -i sonic)" -maxdepth 3
```

---

## 3. Quick Cheat Sheet: Useful Spack Variables Inside `package.py`

| Variable / Helper | Meaning |
| :--- | :--- |
| `spack_cc`, `spack_cxx`, `spack_fc` | Paths to Spack's compiler wrappers (automatically inject `-I` and `-L` for `depends_on`) |
| `prefix`, `prefix.bin`, `prefix.lib`, `prefix.include`, `prefix.share` | Target installation directories (`opt/spack/.../sonic-<ver>-<hash>/...`) |
| `self.spec["hdf5"].prefix.include` | Include directory of a specific dependency (`hdf5`) |
| `self.spec["hdf5"].libs.ld_flags` | Linker flags (`-L... -lhdf5`) for a specific dependency |
| `mkdirp(path)` | Equivalent to `mkdir -p` |
| `install(src, dst_dir)` | Copies a single file into `dst_dir` |
| `install_tree(src_dir, dst_dir)` | Recursively copies an entire directory |
| `FileFilter("Makefile").filter(pattern, repl)` | Regex search-and-replace inside a file during `edit()` or `patch()` |