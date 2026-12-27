# Copyright Spack Project Developers. See COPYRIGHT file for details.
#
# SPDX-License-Identifier: (Apache-2.0 OR MIT)

from spack.package import *


class Ftlc(Package):
    """Faster Than Light Compiler (FTLC) is a fast C23 and C++23
    compiler with its own runtime and library, generating native
    machine code with whole-program optimization."""

    homepage = "https://rysana.com/ftlc"
    url = "https://github.com/rysana-os/ftlc/archive/refs/tags/0.4.25.tar.gz"
    git = "https://github.com/rysana-os/ftlc.git"

    license("MIT AND (Apache-2.0 WITH LLVM-exception)")

    version("0.4.25", sha256="b1d0110cf153bf208a4c765df5a8afde210cadff5aebffedf4e4a8e40d6f76aa")

    depends_on("cxx", type="build")
    depends_on("gcc@14:", type="build")
