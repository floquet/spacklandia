# Spack on a new machine: external storage and local initialization

**Date:** 2026-12-18  
**Project:** Spacklandia / Systems / Spack Observatory  
**Reference host:** isomer (Ubuntu 26.04), Genesis

## Purpose

Configure a new machine to keep large temporary builds and persistent download archives off the OS disk and out of RAM-backed temporary storage. Keep host-specific paths separate from common shell initialization, and preserve the independence of multiple Spack instances.

This is a working runbook: Sections 1–5 reproduce the verified discovery and initialization on isomer. Sections 6–8 are proposed configuration and validation steps, not yet performed on that host.

## 1. Storage policy

| Resource | Purpose | Lifetime |
|---|---|---|
| Install tree | Installed applications and libraries | Persistent |
| Build stage | Expanded sources, object files and temporary build products | Temporary; preserve failed builds when investigating |
| Source cache | Downloaded archives and source repositories | Persistent, reusable |
| Source mirror | An intentionally maintained collection of sources | Persistent, shareable |
| Miscellaneous cache | Spack metadata and other caches | Managed separately |

Do not treat the mirror as a build stage. Do not treat a source mirror as an installed package store. Do not change the install tree just to redirect build staging.

The triggering incident was a successful 14-image SPRNG/OpenCoarrays computation accompanied by repeated Hydra warnings:

```text
hwloc/libxml: Failed to read input file `/tmp/hydra_hwloc_xmlfile_atTz7o': Invalid argument
```

The system-wide tmpfs still had free blocks, but a 64 KiB write failed with Disk quota exceeded. The quota command itself could not report the tmpfs quota. The main consumer was approximately 12 GB of Spack stages, including 6.3 GB of Rust sources and builds. After moving a large stage, /tmp utilization decreased from 80% to 39%. The Hydra rerun still needs verification. See the separate isomer-hwloc-tmpfs-quota.md incident note.

Adding RAM is not a substitute for moving potentially very large compilation work off tmpfs.

## 2. Identify the machine and external device

On the target machine:

```bash
hostname -s
lsblk -o NAME,SIZE,FSTYPE,FSAVAIL,MOUNTPOINTS
df -h /tmp /
findmnt -no OPTIONS /tmp
```

On isomer, the verified device is /dev/sda1, mounted at /mnt/T7-Shield, an ext4 filesystem. On 2026-12-18 it reported 1.8T total, 221G used and 1.5T available.

Other machines have their own mount points. Isotone has Tethys; determine its actual mount point rather than copying the isomer path. Check isotope and other hosts independently.

Check that the drive is mounted, not merely that its mount-point directory exists. Never create a directory beneath an absent external filesystem: doing so can write directly onto the OS filesystem.

```bash
mountpoint -q /mnt/T7-Shield && echo "External filesystem mounted"
```

For Linux, use mountpoint; adapt the check for other operating systems. For persistent mounts, identify the drive by UUID rather than assuming the device will always be /dev/sda1.

## 3. Common versus host-local initialization

The existing arrangement uses a host bootstrap and the common Systems repository:

```text
~/.isomer.sh
    -> $pInit/master.sh
    -> ~/.local-isomer.sh   (optional)
```

Add the following after the common initialization in the host bootstrap file (only once):

```bash
# Optional machine-specific configuration.
local_init="${HOME}/.local-${HOSTNAME}.sh"
if [[ -r "${local_init}" ]]; then
    source "${local_init}"
fi
unset local_init
```

The machine-specific file is deliberately outside the shared initialization repository. It can be disabled without rewriting shared scripts.

Example ~/.local-isomer.sh:

```bash
#!/usr/bin/env bash
printf '%s, %s\n' "$(date)" "${BASH_SOURCE[0]}"

# Machine-local Spack storage.
spacktivity="/mnt/T7-Shield"

if mountpoint -q "${spacktivity}"; then
    export spacktivity
    export spack_mirror="${spacktivity}/spack_mirror"
    export spack_overflow="${spacktivity}/tmp/${USER}/spack-stage"
else
    printf 'Spack external storage is not mounted: %s\n' "${spacktivity}" >&2
    unset spacktivity spack_mirror spack_overflow
fi
```

On a new host, change the one authoritative mount-point value and adapt the relative directory layout only if necessary.

Reload the host configuration, using the existing sr function or sourcing the host bootstrap directly. Confirm the local script's enunciator appears.

```bash
printf 'spacktivity    = %s\n' "$spacktivity"
printf 'spack_mirror   = %s\n' "$spack_mirror"
printf 'spack_overflow = %s\n' "$spack_overflow"
```

Verified on isomer:

```text
spacktivity    = /mnt/T7-Shield
spack_mirror   = /mnt/T7-Shield/spack_mirror
spack_overflow = /mnt/T7-Shield/tmp/dantopa/spack-stage
```

If disabling the local script in an existing shell, unset the three variables or start a new shell; commenting out a source line does not automatically remove previously exported variables.

## 4. Verify storage before configuration

The directories already exist on isomer. On a newly mounted external drive, create them only after validating the mount and the paths. A private staging directory is desirable.

```bash
if [[ -n "${spacktivity:-}" ]] && mountpoint -q "$spacktivity" &&
   [[ -n "${spack_mirror:-}" && -n "${spack_overflow:-}" ]]; then
    for d in "$spack_mirror" "$spack_overflow"; do
        ls -ld "$d"
        test -w "$d" && echo "Writable"
    done
    df -h "$spacktivity"
else
    echo "External Spack storage is unavailable; stop here."
fi
```

Reference results:
- mirror writable, mode 775;
- stage writable, mode 700;
- 1.5 TB reported free.

There are historical stages on the T7 (9.5 GB at the time of inspection). Do not purge them indiscriminately. They can be valuable records of unsuccessful builds.

## 5. Identify the Spack instance and existing configuration

On the intended host, select the intended Spack installation using the normal initialization procedure. Avoid accidental changes to other Spack instances.

```bash
echo "SPACK_ROOT = $SPACK_ROOT"
spack --version
spack env status
spack config blame config |
    grep -A 3 -E 'source_cache:|misc_cache:|build_stage:'
spack mirror list
spack config scopes config
```

Verified on isomer:

```text
SPACK_ROOT = /home/dantopa/spacktivity/genesis
build_stage:
- $tempdir/$user/spack-stage
- $state_home/stage
source_cache: $data_home/downloads
misc_cache: $cache_home/$spack_instance_id/cache
spack-public [s ] https://mirror.spack.io
```

The settings came from etc/spack/defaults/base/config.yaml under Genesis. Merely exporting the storage shell variables has not changed Spack's effective configuration.

The last command, config scopes config, is the next planned inspection. Record the site, user, environment and command-line scopes. Do not edit the checked-in defaults. The site scope can be instance-specific, but verify its actual location and whether a higher-priority scope overrides it.

## 6. Proposed first test: apply external staging to one command

This is a proposed nonpersistent test for the current Spack series. It uses a temporary custom scope containing only a build-stage override; it neither modifies the default configuration nor affects the other instances. The double colon replaces the inherited list rather than leaving /tmp as a fallback.

Run only after verifying the intended Spack instance and the external mount. An example for this Linux environment:

```bash
(
    set -e
    : "${spacktivity:?External storage not configured}"
    : "${spack_overflow:?External stage not configured}"
    mountpoint -q "$spacktivity"
    test -d "$spack_overflow"
    test -w "$spack_overflow"

    scope=$(mktemp -d "$HOME/.spack-stage-scope.XXXXXX")
    trap 'rm -f -- "$scope/config.yaml"; rmdir -- "$scope"' EXIT

    printf 'config:\n  build_stage::\n  - "%s"\n' "$spack_overflow" \
        > "$scope/config.yaml"

    "$SPACK_ROOT/bin/spack" -C "$scope" config blame config |
        grep -A 3 'build_stage:'
)
```

The output should contain only the external stage in the effective list. Confirm this before executing any build. The scope is removed when the subshell exits.

For a real build, the same scope must remain active for the install command. Retain the selected configuration for the duration of the build and check that the expected stage appears on the external disk. Use a small disposable test, not an hours-long compiler build. These commands assume the host path contains no YAML-special quotation characters, as on isomer.

### Permanent design to decide after testing

Possible approaches:
1. An instance-specific site config, provided it does not contain a permanently active path to a removable mount.
2. An explicitly selected machine-local custom configuration scope, activated only when the drive is mounted.
3. A shared Spacklandia build launcher that validates the selected instance and mount, generates a temporary scope, and records it with the build provenance.

The third approach is a good long-term fit for the build orchestrator. For interactive use, an optional scope may be more convenient. Do not silently fall back to /tmp for large builds when the drive is removed; prefer a clear diagnostic or an explicitly approved disk-backed fallback.

## 7. Recover the historical mirror-feeding function

The previous function was defined in Systems/init/spack-tethys.sh:

```bash
feed_spack_mirror()
{
    echo "rsync from \${SPACK_ROOT} = ${SPACK_ROOT}"
    echo "rsync to   \${spack_mirror} = ${spack_mirror}"

    rsync -vauh \
        "${SPACK_ROOT}/var/spack/cache/_source-cache/archive/." \
        "${spack_mirror}/_source-cache/archive/."
}
```

It had the right intent: consolidate expensive downloads on persistent external storage and reduce repeated network transfers across machines. However:

- rsync -vauh copies; it does not free the original disk space.
- The old input directory applies to older Spack layouts; the current configured source cache is $data_home/downloads.
- A local directory of source files is not automatically a configured Spack mirror.
- Do not blindly rsync over existing mirror contents, mix different directory formats, or delete the original archives.

Before migrating anything, identify the expanded cache directory, inspect its structure and compare it with the external mirror structure. For example, on isomer (the usual XDG data default, not yet verified as the effective path):

```bash
du -sh "$HOME/.local/share/spack/downloads" "$spack_mirror"
find "$spack_mirror" -maxdepth 2 -type d | head -30
```

Use rsync --dry-run before a real copy. Verify copied files and that Spack actually finds them through the intended configuration before removing originals. Preserve failed build logs, and ensure no active builds are accessing the old cache.

A separate persistent source cache on the external drive is another option, especially for active downloading. Keep that directory distinct from the mirror until their layouts and desired semantics have been verified. Set config:source_cache only in the selected configuration scope. Consult the local command help before registering the filesystem mirror (spack mirror add --help); preserve the public mirror as an optional source.

Do not change SPACK_DATA_HOME broadly: that can redirect environments, GPG files and other persistent state as well as downloads. Target the actual settings instead.

The mature replacement for feed_spack_mirror belongs in the common Systems initialization or a single canonical executable; the machine-local file defines the paths and never needs its own copy of the implementation.

## 8. Acceptance tests

A new machine is ready only after checking:

- [ ] Correct hostname and Spack instance selected.
- [ ] External filesystem mounted and writable.
- [ ] Machine-local init runs and exports the expected paths.
- [ ] Effective build-stage list uses the chosen disk-backed path; no accidental /tmp fallback.
- [ ] Small build demonstrably stages there and succeeds.
- [ ] Source cache and mirror locations are independently verified; cached archives can be reused.
- [ ] Other Spack instances are unaffected.
- [ ] Without the external drive, the chosen failure or fallback policy behaves as intended.
- [ ] SPRNG/OpenCoarrays application runs without the original Hydra warnings.
- [ ] Configuration and relevant metadata are recorded without credentials.

## 9. Relationship to the long-term projects

Systems owns common initialization and the machine-local interface. Spacklandia owns reproducible package lists, build orchestration and runbooks. Spack Observatory collects facts about deployments and build outcomes. Do not duplicate operational truth across these projects.

A future build manifest should record host, Spack commit, package-repository commit, selected configuration scopes, concrete specs, staging filesystem, start/end times, exit codes, and logs. A mirror inventory should record its role, size and accessible mount without collecting credentials.

This is the first step toward reproducible machine onboarding: configure the machine once, select the Spack instance explicitly, validate the storage, and run the same build process on every host.

## References

- Spack configuration: https://spack.readthedocs.io/en/latest/configuration.html
- Spack path and storage settings: https://spack.readthedocs.io/en/latest/config_yaml.html
- Spack data locations: https://spack.readthedocs.io/en/latest/where_spack_writes_data.html
- Spack command reference: https://spack.readthedocs.io/en/latest/command_index.html

Documentation consulted for configuration behavior; actual host results are from the isomer terminal transcript. Check against the installed Spack revision because develop changes over time.

## Resume here

Run `spack config scopes config` on isomer and verify the location of Genesis's site scope. Then test the temporary configuration in section 6. Do not migrate the source cache or remove archives until the build stage is demonstrably working.
