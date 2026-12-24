# Spack on a new machine: external storage and local initialization

**Date:** 2026-12-18–19 (updated 2026-12-19)  
**Project:** Spacklandia / Systems / Spack Observatory  
**Reference host:** isomer (Ubuntu 26.04), Genesis

## Purpose

Configure a new machine to keep large temporary builds and persistent download archives off the OS disk and out of RAM-backed temporary storage. Keep host-specific paths separate from common shell initialization, and preserve the independence of multiple Spack instances.

This runbook records the verified configuration procedure on isomer and the initial local setup on isotone. Both normal and simulated absent-drive configuration queries passed on Genesis. An actual fetch/build with the new configuration and a physical disconnect/reconnect test remain to be performed.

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

Other machines have their own mount points. Isotone was verified to have the 3.6 TB ext4 Tethys drive mounted at /mnt/tethys, with 3.4 TB available. Its storage root is /mnt/tethys/spacktivity, one level below the mount point. Check isotope and other hosts independently.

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

On a new host, change the one authoritative mount-point value and adapt the relative directory layout only if necessary. Note that the mount point and storage root are not necessarily the same. The mount check on isotone must be performed on /mnt/tethys, not /mnt/tethys/spacktivity.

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

Verified on isotone (Spack root /home/dantopa/spacktivity/spack-isotone):

```text
spacktivity    = /mnt/tethys/spacktivity
spack_mirror   = /mnt/tethys/spacktivity/spack_mirror
spack_overflow = /mnt/tethys/spacktivity/tmp/dantopa/spack-stage
```

Its local init is ~/.local-isotone.sh, sourced optionally by ~/.isotone.sh. The local script checks mountpoint -q /mnt/tethys before exporting the three paths. The overflow directory was created with mkdir -p -m 700.

If disabling the local script in an existing shell, unset the three variables or start a new shell; commenting out a source line does not automatically remove previously exported variables. Once the optional Spack include is configured, it is activated by the presence of the configuration directory on the drive, not by sourcing the shell script. Commenting out the shell source line alone does not disable an already configured external Spack scope.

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

On isomer, the scope listing confirmed:

```text
spack    /home/dantopa/spacktivity/genesis/etc/spack/
user     /home/dantopa/.config/spack/
site     /home/dantopa/spacktivity/genesis/etc/spack/site/
system   /etc/spack/
layout   /home/dantopa/spacktivity/genesis/etc/spack/layout/
defaults /home/dantopa/spacktivity/genesis/etc/spack/defaults/
```

There are additional included scopes (spack:isolate, spack:standard_scopes, defaults:linux and defaults:base). The site directory belongs to Genesis; the user scope can affect other instances. Do not edit the Git-tracked defaults. Inspect the existing site directory and preserve other settings before adding anything. On Genesis, the site directory initially held README.md only; the mirror command added mirrors.yaml.

## 6. Configure external storage: verified procedure

### 6.1 Register the existing local source mirror

First examine the mount, directories and mirror structure. Run configuration-changing commands only while the external drive is mounted and the intended instance is active. On isomer the mirror contains _source-cache/archive/, the content-addressed archive structure expected by this Spack version.

```bash
hostname
echo "$SPACK_ROOT"
ls -la "$spack_mirror"
spack config scopes mirrors

spack mirror add --scope site --type source local-storage "file://${spack_mirror}"
spack mirror list
```

Verified:

```text
local-storage [s ] file:///mnt/T7-Shield/spack_mirror
spack-public  [s ] https://mirror.spack.io
```

The first command writes an instance-specific registration, not a user-wide setting. The file at $SPACK_ROOT/etc/spack/site/mirrors.yaml contained:

```yaml
mirrors:
  local-storage:
    url: file:///mnt/T7-Shield/spack_mirror
    binary: false
    source: true
```

The host-local shell variable spack_mirror remains the input to registration; the YAML stores the expanded value. The mirror is source-only, not a binary build cache. A mirror listing proves registration, not a successful archive retrieval.

### 6.2 Redirect source downloads and build stage

Keep the writable cache separate from the curated mirror so that Spack cache cleanup does not delete the mirror. The operating system and installed packages remain on the internal drive.

After rechecking the mount, create the external directories if necessary. Inspect any existing config.yaml before overwriting it. The following is the initial setup as executed on isomer:

```bash
mkdir -p "$spacktivity/spack_downloads" \
         "$spacktivity/spack_config"

cat > "$spacktivity/spack_config/config.yaml" <<EOF
config:
  build_stage::
  - "$spack_overflow"
  source_cache: "$spacktivity/spack_downloads"
EOF
```

The double colon overrides the inherited stage list, removing /tmp rather than simply adding another candidate.

Test the scope explicitly, before enabling it automatically:

```bash
spack -C "$spacktivity/spack_config" config blame config |
    grep -A 2 -E 'build_stage:|source_cache:'
```

Verified result:

```text
/mnt/T7-Shield/spack_config/config.yaml:2  build_stage:
/mnt/T7-Shield/spack_config/config.yaml:3  - /mnt/T7-Shield/tmp/dantopa/spack-stage
/mnt/T7-Shield/spack_config/config.yaml:4  source_cache: /mnt/T7-Shield/spack_downloads
.../etc/spack/layout/config.yaml:2        install_tree:
.../etc/spack/layout/config.yaml:3          root: $spack/opt/spack
```

Both storage settings are effective, with the installed package tree unchanged.

### 6.3 Make the external scope automatic and removable

The design uses an optional include on the external drive and a required, lower-priority internal fallback. Spack checks the optional include's presence, not just a shell variable, so the external settings disappear when that directory is unavailable. The fallback uses $state_home/stage instead of the RAM-backed /tmp.

Inspect $SPACK_ROOT/etc/spack/site before proceeding. On a fresh instance with no include.yaml or fallback config.yaml, the following commands create both. If either exists, merge the entries deliberately, preserving all unrelated configuration.

```bash
site="$SPACK_ROOT/etc/spack/site"

mkdir -p "$site/storage-fallback"

cat > "$site/storage-fallback/config.yaml" <<'EOF'
config:
  build_stage::
  - $state_home/stage
EOF

cat > "$site/include.yaml" <<EOF
include:
- path: "$spacktivity/spack_config"
  optional: true
- path: "$site/storage-fallback"
EOF
```

The first include takes precedence over the second. Each instance has its own site include file and fallback; the drive's configuration can be reused by separately opted-in instances on the same host.

Verify without -C:

```bash
spack config blame config |
    grep -A 2 -E 'build_stage:|source_cache:'
spack mirror list
```

The same external stage and cache appeared automatically; the install tree was unchanged.

### 6.4 Put the mirror registration on the external drive

Move the local mirror definition into the optional configuration scope. This avoids leaving a stale mirror registration when the drive is absent. The -i flag prompts before replacing an existing file; on another host inspect and merge any existing mirror definitions rather than overwrite them.

```bash
mv -i "$SPACK_ROOT/etc/spack/site/mirrors.yaml" \
      "$spacktivity/spack_config/mirrors.yaml"
spack mirror list
```

Verified: local-storage and spack-public remained listed.

The final layout is:

```text
/mnt/T7-Shield/
├── spack_config/
│   ├── config.yaml
│   └── mirrors.yaml
├── spack_downloads/
├── spack_mirror/
│   └── _source-cache/
└── tmp/dantopa/spack-stage/

$SPACK_ROOT/etc/spack/site/
├── README.md
├── include.yaml
└── storage-fallback/
    └── config.yaml
```

All three external storage settings are contained in the removable scope. The permanent include path is generated from the machine-local storage root. If the drive's mount point changes, regenerate the include and the external configuration paths; these are expanded YAML values, not dynamic shell substitutions.

### 6.5 Test the fallback without unplugging the drive

No builds or other Spack operations should run on any instance using the external scope during this test. The configuration directory is temporarily renamed, simulating its absence. The sub-shell restores it on exit; no archive or installed package is moved.

```bash
(
    set -e
    backup=$(mktemp -d "$spacktivity/config-test.XXXXXX")
    mv "$spacktivity/spack_config" "$backup/"
    trap 'mv "$backup/spack_config" "$spacktivity/"; rmdir "$backup"' EXIT

    spack config blame config |
        grep -A 2 -E 'build_stage:|source_cache:'

    spack mirror list
)
```

**Verified on isomer, 2026-12-19:**

```text
.../etc/spack/site/storage-fallback/config.yaml:2  build_stage:
.../etc/spack/site/storage-fallback/config.yaml:3  - $state_home/stage
.../etc/spack/layout/config.yaml:2                 install_tree:
...
.../etc/spack/defaults/base/config.yaml:95         source_cache: $data_home/downloads
...
spack-public [s ] https://mirror.spack.io
```

This is a successful simulated absent-drive test: the external mirror disappeared, the source cache reverted to the default internal location, and the build stage moved to the internal state directory. Neither configuration uses /tmp as the build stage. A real physical disconnect/reconnect has not been tested; never remove the drive during a build.

After the test exits, verify restoration with the normal config blame and mirror list commands. If a shell was forcibly killed before its EXIT trap ran, inspect any config-test.* directories and recover the original scope rather than creating a replacement.

### 6.6 Why this architecture is useful

| Resource | Drive configuration present | Drive configuration absent |
|---|---|---|
| Build stage | External spack-scoped staging area | Internal $state_home/stage |
| Download cache | External spack_downloads | Default $data_home/downloads |
| Local mirror | Enabled, source only | Not registered |
| Public mirror | Enabled | Enabled |
| Install tree | Unchanged | Unchanged |

Site includes are a per-instance opt-in. The host's local initialization remains useful for maintenance and generating these configurations. Ordinary builds no longer require a manual -C flag for the external scope, so existing build scripts can eventually use the same Spack command line on different machines.

This setup redirects new activity; it does not relocate or delete any existing internal cached archive.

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

The verified configuration now uses a separate external source cache (spack_downloads) and a registered external source mirror (spack_mirror), preserving the public mirror. The historical feed function moved approximately 3.93 GB of archive data at 105 MB/s in a reported rsync run; a subsequent isomer inventory measured the T7 mirror at 4.6 GB. These observations do not establish the exact source or destination of the reported transfer or establish that all archives can be fetched. Do not remove old cache contents yet.

Do not change SPACK_DATA_HOME broadly: that can redirect environments, GPG files and other persistent state as well as downloads. Target the actual settings instead.

The mature replacement for feed_spack_mirror belongs in the common Systems initialization or a single canonical executable; the machine-local file defines the paths and never needs its own copy of the implementation.

## 8. Acceptance tests

A new machine is ready only after checking:

- [x] Correct hostname and Spack instance selected (Genesis on isomer).
- [x] External filesystem mounted and writable (isomer).
- [x] Machine-local init runs and exports the expected paths (isomer and isotone).
- [x] Effective build-stage list uses the chosen disk-backed path; no /tmp fallback in the two configuration queries on isomer.
- [ ] Small build demonstrably stages there and succeeds.
- [x] Source cache and mirror configuration verified on isomer.
- [ ] Actual fetch from external mirror and cache reuse demonstrated.
- [ ] Other Spack instances are unaffected.
- [x] Simulated absence of the external configuration activates the internal fallback and disables local mirror.
- [ ] Verify restoration after the test and actual disconnect/reconnect when convenient.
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
- Optional configuration includes: https://spack.readthedocs.io/en/latest/include_yaml.html
- Source mirrors and archive layout: https://spack.readthedocs.io/en/latest/mirrors.html

Documentation consulted for configuration behavior; actual host results are from the isomer terminal transcript. Check against the installed Spack revision because develop changes over time.

## Resume here

Confirm Genesis has restored the external configuration using config blame and mirror list. Run a small fetch/build test, verifying actual source reuse, cache and stage placement. Then repeat Section 6 on isotone with its machine-local paths and chosen Spack instance. Do not delete historical internal cache data until actual fetch and build behavior is verified. Modernize feed_spack_mirror for archive consolidation as a separate project.

Suggested repository destination: $pSpacklandia/notes/. This file is the runbook, not an automated installer; the site configuration should be inspected rather than overwritten when onboarding an existing instance.
