# Host Build Capture Protocol (`builds/<host>/`)

Standardized diagnostic capture stored under `spacklandia/builds/<host>/` (`isomer`, `isotope`, `isotone`) whenever a core package or environment is built or updated.

## Directory Contract

Each host directory under `builds/<host>/` maintains seven canonical subdirectories:

| Subdirectory | Command Generating Artifact | Purpose |
| :--- | :--- | :--- |
| `spec/` | `spack spec -Il <spec>` | Concretized DAG hashes, variants, compiler, and target microarchitecture |
| `graph/` | `spack graph --ascii <spec>` | Visual dependency topology check |
| `dependencies/` | `spack dependencies -i <spec>` | Direct and transitive runtime/link dependencies |
| `info/` | `spack info <pkg>` | Recipe metadata, variants, and version table at build time |
| `install/` | `spack install --verbose <spec>` | Full build log (`tee`) for provenance and PR submissions |
| `find/` | `spack find -lv <spec>` | Installed prefix verification and variant confirmation |
| `list-files/` | `find $(spack location -i <spec>) -maxdepth 4` | Exact installed file tree (`bin/`, `lib/`, `include/`, `share/`) |

## Capture Helper Snippet

```bash
capture_spack_build() {
    local host="$1"
    local pkg="$2"
    local spec="$3"
    local base="$HOME/repos-isomer/github/spacklandia/builds/${host}"

    spack spec -Il "$spec"        > "${base}/spec/${pkg}.txt"
    spack graph --ascii "$spec"   > "${base}/graph/${pkg}.txt"
    spack dependencies -i "$spec" > "${base}/dependencies/${pkg}.txt"
    spack info "$pkg"             > "${base}/info/${pkg}.txt"
    spack find -lv "$spec"        > "${base}/find/${pkg}.txt"
    find "$(spack location -i "$spec")" -maxdepth 4 | sort > "${base}/list-files/${pkg}.txt"
}
```
