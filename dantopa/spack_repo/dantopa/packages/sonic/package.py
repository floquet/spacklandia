import os
from spack.package import *


class Sonic(MakefilePackage):
    """Internal Sonic application (private local package)."""

    homepage = "https://internal.invalid/sonic"
    url = "file:///path/to/local/mirror/sonic-0.1.0.tar.gz"

    version("0.1.0", sha256="0000000000000000000000000000000000000000000000000000000000000000")

    depends_on("c", type="build")
    depends_on("cxx", type="build")
    depends_on("gmake", type="build")

    # Uncomment and extend as Makefile dependencies are audited:
    # depends_on("mpi")
    # depends_on("hdf5+cxx")
    # depends_on("blas")
    # depends_on("lapack")

    def edit(self, spec, prefix):
        # Example: override hardcoded compiler or strip CRLF endings if needed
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
