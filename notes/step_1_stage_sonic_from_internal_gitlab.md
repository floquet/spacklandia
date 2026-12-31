# Step 1: Stage `sonic` from Internal GitLab

**Goal:** Clone `sonic` from your internal GitLab into Spack's staging directory and stop there. Do not compile or install yet.

## 1. Minimal `package.py`

Put **only** these lines in `dantopa/spack_repo/dantopa/packages/sonic/package.py` (no `url`, no `sha256`, no dependencies, no methods):

```python
from spack.package import *


class Sonic(MakefilePackage):
    """Internal Sonic application."""

    homepage = "https://gitlab.example.com/group/sonic"
    git = "ssh://git@gitlab.example.com/group/sonic.git"

    version("main", branch="main")
```

* **Git URI rule:** Use `ssh://git@host/group/sonic.git` (forward slash after host, **not** `git@host:group/sonic.git`).
* **HTTPS alternative:** `git = "https://gitlab.example.com/group/sonic.git"`
* **Branch/Tag:** Change `branch="main"` to match your default branch (e.g., `branch="develop"` or `tag="v1.0.0"`).

## 2. Run Stage Only

```bash
spack clean sonic
spack install --until stage sonic
```

*(If your internal GitLab uses a self-signed HTTPS cert, run `spack -k install --until stage sonic`.)*

## 3. Verify Success

```bash
spack cd sonic && pwd && ls -la
```

**Done with Step 1** as soon as `ls -la` lists your `sonic` source files.