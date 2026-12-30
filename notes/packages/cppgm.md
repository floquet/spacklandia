# Package Design Note: `cppgm`

- **Upstream:** `https://github.com/vishvananda/cppgm`
- **Namespace:** `dantopa` (`dantopa/spack_repo/dantopa/packages/cppgm/package.py`)
- **Build System:** `MakefilePackage` (`build_directory = "dev"`)

## Build & Installation Characteristics

1. **Host Compiler Selection:**
   - `dev/Makefile` requires explicit `CXX` and `CPPGM_HOST_CXX` variables; setting `CC` alone does not override the C++ host compiler.
   - Pass `CXX={spack_cxx}` and `CPPGM_HOST_CXX={spack_cxx}` via `build_targets`.
2. **Optional `lowir` Library:**
   - `make -C dev lowir-library` builds `libcppgm_lowir.a` and `libcppgm_lowir.so`/`.dylib`. Controlled via `+lowir_lib` variant.
3. **Manual Prefix Installation:**
   - No `make install` target exists in `dev/Makefile`. Install binaries (`cppgm`, `cppgm++`, `lowir`) into `prefix.bin` and libraries into `prefix.lib`.
4. **Toolchain Runtime Dependency:**
   - Depends on `binutils` (`type=("build", "run")`) for target assembly and linking.
