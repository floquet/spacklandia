# Step 0: Create a Private Spack Repo on HPC

**Goal:** Create an isolated, private Spack repository on shared HPC storage so `sonic` never enters a public GitHub repo.

## 1. Create & Register the Repo

Pick a shared filesystem path (e.g., `$WORK/spack-sonic` or `/projects/<group>/spack-sonic`), not `/tmp`:

```bash
spack repo create "$WORK/spack-sonic" sonic_repo
spack repo add "$WORK/spack-sonic"
```

## 2. Create the Blank `sonic` Package

```bash
spack create --skip-editor -r sonic_repo -t makefile sonic
```

## 3. Verify

```bash
spack repo list
ls -l "$WORK/spack-sonic/packages/sonic/package.py"
```

**Done with Step 0** once `sonic_repo` appears in `spack repo list` and `package.py` exists. Proceed to **Step 1 (`step-1-stage-sonic.md`)**.