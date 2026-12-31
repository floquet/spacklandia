# Package Design Note: `sonic`

- **Namespace:** `dantopa` (`dantopa/spack_repo/dantopa/packages/sonic/package.py`)
- **Build System:** `MakefilePackage` (Linux Makefile alongside Windows Visual Studio `.sln`/`.vcxproj`)
- **Visibility:** Strictly private / internal network only (never commit internal URLs, hostnames, or source paths to public GitHub remotes)

---

## Checklist Before First `spack install sonic`

- [ ] Confirm top-level `Makefile` directory (root vs. `src/` or `linux/`).
- [ ] Identify C / C++ / Fortran standard flags (`-std=c++17`, `-std=f2008`, etc.).
- [ ] Enumerate external libraries (`MPI`, `HDF5`, `Boost`, `BLAS/LAPACK`, etc.) and map to `depends_on(...)`.
- [ ] Verify whether `make install PREFIX=...` exists or if manual `install()` into `prefix.bin` / `prefix.lib` is required.
- [ ] Record build artifacts (`spec`, `graph`, `dependencies`, `list-files`) into `builds/<host>/` once compiled.

## Reference Skeleton (`dantopa/spack_repo/dantopa/packages/sonic/package.py`)

```python
import os
from spack.package import *


class Sonic(MakefilePackage):
    """Internal Sonic simulation application."""

    homepage = "https://internal.invalid/sonic"
    url = "file:///path/to/local/mirror/sonic-0.1.0.tar.gz"

    version("0.1.0", sha256="0" * 64)

    depends_on("c", type="build")
    depends_on("cxx", type="build")
    depends_on("gmake", type="build")

    # Add third-party dependencies discovered during Makefile audit:
    # depends_on("mpi")
    # depends_on("hdf5+cxx")

    def edit(self, spec, prefix):
        # Patch hardcoded compiler definitions or paths if needed:
        # makefile = FileFilter("Makefile")
        # makefile.filter(r"^CXX\s*=.*", f"CXX = {spack_cxx}")
        pass

    @property
    def build_targets(self):
        return [
            f"CC={spack_cc}",
            f"CXX={spack_cxx}",
        ]

    def install(self, spec, prefix):
        mkdirp(prefix.bin)
        if os.path.exists("sonic"):
            install("sonic", prefix.bin)
```
