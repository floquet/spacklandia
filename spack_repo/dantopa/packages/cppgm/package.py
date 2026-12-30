import os
from spack.package import *


class Cppgm(MakefilePackage):
    """An ultra-fast C and C++ compiler."""

    homepage = "https://github.com/vishvananda/cppgm"
    git = "https://github.com/vishvananda/cppgm.git"

    version("main", branch="main")

    variant("lowir_lib", default=True, description="Build libcppgm_lowir shared/static libraries")

    depends_on("cxx", type="build")
    depends_on("gmake", type="build")
    depends_on("python@3:", type="build")
    depends_on("perl", type="build")
    depends_on("binutils", type=("build", "run"))

    build_directory = "dev"

    @property
    def build_targets(self):
        targets = [
            f"CXX={spack_cxx}",
            f"CPPGM_HOST_CXX={spack_cxx}",
        ]
        if "+lowir_lib" in self.spec:
            targets.append("lowir-library")
        return targets

    def install(self, spec, prefix):
        mkdirp(prefix.bin)
        for tool in ("cppgm", "cppgm++", "lowir"):
            src = join_path("dev", tool)
            if os.path.exists(src):
                install(src, prefix.bin)

        if "+lowir_lib" in spec:
            mkdirp(prefix.lib)
            for ext in ("a", "so", "dylib"):
                lib = join_path("dev", f"libcppgm_lowir.{ext}")
                if os.path.exists(lib):
                    install(lib, prefix.lib)
