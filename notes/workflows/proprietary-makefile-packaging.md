# Packaging Proprietary Makefile Projects in Spack (`dantopa` Repo)

Protocol for bringing closed-source or air-gapped C/C++/Fortran repositories (such as `sonic`) into Spack without leaking internal code or relying on external network fetches.

---

## 1. Repository & Build System Audit

Before writing `package.py`, inspect the Linux build surface of the source tree:

1. **Verify Build Driver:**
   - Visual Studio `.sln` and `.vcxproj` files do **not** generate `CMakeLists.txt`. If no `CMakeLists.txt` exists at the root, ignore MSBuild files and target the hand-written or Autotools `Makefile`s via `MakefilePackage`.
2. **Check Compiler & Flag Override Semantics:**
   - Inspect whether the `Makefile` uses conditional assignment (`CXX ?= g++`) or hard assignment (`CXX = g++`).
   - Command-line overrides (`make CXX=...`) override hard assignments inside GNU Make; use `edit(self, spec, prefix)` with `FileFilter` only when sub-Makefiles invoke `$(MAKE)` without forwarding variables or hardcode system paths (`/usr/local`).
3. **Inventory External Libraries:**
   - Scan `#include` headers, Fortran `use` statements, `pkg-config` calls, and `-l<lib>` linker flags.
   - Map every third-party dependency to an explicit `depends_on(...)` directive so Spack injects `-I` and `-L` via compiler wrappers and records provenance in `spack.lock`.
4. **Inspect Installation Targets:**
   - Check `grep -rn "^install:" .` across Makefiles. If no `install` rule exists (or if it writes to `/usr/local`), implement a manual `install(self, spec, prefix)` method copying binaries to `prefix.bin`, libraries to `prefix.lib`, headers to `prefix.include`, and runtime assets to `prefix.share`.

---

## 2. Registering the `dantopa` Local Repository

Ensure Spack recognizes the local repository inside `spacklandia`:

```bash
spack repo add ~/repos-isomer/github/spacklandia/dantopa/spack_repo/dantopa
spack repo list
```

Create a new package skeleton directly inside the `dantopa` namespace:

```bash
spack create --skip-editor -r dantopa -t makefile sonic
```

---

## 3. Air-Gapped Source Acquisition Patterns

### Pattern A: Internal Git Server (Preferred for Active Development)
```python
git = "ssh://git@<internal-git-host>/<org>/sonic.git"
version("develop", branch="develop")
version("1.0.0", tag="v1.0.0")
```

### Pattern B: Local Release Tarball (`file://` URI)
Generate a clean archive excluding `.git`, Visual Studio `.vs/` caches, and build artifacts:

```bash
tar --exclude='.git' --exclude='.vs' --exclude='x64' -czf sonic-1.0.0.tar.gz sonic/
sha256sum sonic-1.0.0.tar.gz
```

Reference the tarball in `package.py`:

```python
url = "file:///opt/spack-mirrors/sonic/sonic-1.0.0.tar.gz"
version("1.0.0", sha256="<64-hex-sha256>")
```

---

## 4. Iterative Staging & Debugging Loop

Never debug `Makefile` quirks via blind `spack install` runs. Use Spack's build environment shell:

```bash
# 1. Stage source into Spack's build stage
spack stage sonic

# 2. Enter the exact environment Spack exposes to build phases
spack build-env sonic -- bash
spack cd sonic

# 3. Test make invocations interactively with Spack compiler wrappers
make -j"$(nproc)" CC="$CC" CXX="$CXX" FC="$FC"
```

### Common Cross-Platform (Visual Studio -> Linux) Pitfalls

| Symptom | Root Cause | Fix |
| :--- | :--- | :--- |
| `No such file or directory` on `#include` | Case-insensitive Windows filesystem hid header casing mismatch (`Foo.H` vs `foo.h`) | Patch `#include` directive in `edit()` via `FileFilter` or fix upstream |
| `/bin/sh: bad interpreter` or `` syntax errors | CRLF (`\r\n`) line endings in helper scripts or Makefiles | Strip CRLF in `edit()` (`filter_file(r"\r$", "", filename)`) |
| Undefined reference to standard/math symbols | MSVC auto-links libraries that require explicit `-lm`, `-lpthread`, or `-ldl` on Linux | Append required system link flags in `build_targets` or `LDFLAGS` |
| Missing runtime data files | Executable searches relative to working directory (`../data`) instead of install prefix | Install data tree to `prefix.share` and configure runtime path or wrapper |
