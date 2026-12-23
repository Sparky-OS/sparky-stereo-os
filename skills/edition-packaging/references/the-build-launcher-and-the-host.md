# The build launcher and the host

**For** anyone who starts a package build in a Docker container, or writes a recipe that does: how root installs the build dependencies and the Lean Code gate still runs its programs under bubblewrap, without any process that can change the kernel settings of the machine the build runs on.
Written on 2026-12-23 (row 1358) by Claude Opus 5.6; measured with Docker 29.10.2, bubblewrap 0.13.1, procps 2:4.0.8-1.1 and Linux 7.3.7.

A container shares the host's kernel.
`/proc/sys`, `/proc/sysrq-trigger` and `/proc/irq` in the container are the host's own, and root in the container is the kernel's root for them.
Docker protects them by laying read-only and masked mounts over them, and `--security-opt systempaths=unconfined` takes those away.

## The recipe of a launcher

The shared code is `sparky-os/repo/build-provenance.sh` and `sparky-os/repo/as-build-user.sh` of the build repository.

1. The launcher, on the host:

   ```sh
   . "$HERE/../../repo/build-provenance.sh"
   sparky_provenance_init "$IMAGE"
   sparky_build_user_init
   sparky_build_serve docker run --ulimit core=1 --name "$NAME" "${SPARKY_PROV_ARGS[@]}" ... "$IMAGE" bash /tools/build-in-container.sh
   ```

   No `--security-opt`, no `--cap-add`.
   `sparky_build_serve` stands before the Docker command that waits for the container: `docker run`, `docker start -a NAME` or `docker wait NAME`.
   Its exit status is that command's own.
   A launcher in Python starts `sparky-os/repo/run-build-container.sh` with the options of `docker run`.
2. The recipe, in the container, as root: `apt-get install`, `apt-get build-dep`, `useradd`, `chown`.
3. Each step that reaches the gate (`dpkg-buildpackage`, `lean.release check-link`, a script that runs either) goes through

   ```sh
   bash /run/as-build-user.sh builder env NAME=value dpkg-buildpackage -us -uc -j4
   ```

   in the place of `runuser -u builder -- env ...`.
   Environment, folder, output and exit status are as with `runuser`; standard input is empty.
   The launcher answers by committing the container and running the command from the copy as that user, with the system paths open, no capability and no way to gain one.
4. The build folder is a mount (`/work`, `/out`), because the second container shares the first one's mounts, network and limits and nothing else.
   A recipe with no such folder gets a volume: `--mount type=volume,dst=/work`, removed with `docker rm -v`.
5. A container that is never root needs no second one: `--user "$(id -u):$(id -g)" "${SPARKY_OPEN_ARGS[@]}"`.

The cost, measured on KRdp's recipe: one commit is 28 s and 1.6 GB for the length of the build, on 450 s for the whole recipe (container of 2.2 GB, a busy machine), and the packages are the same bytes as from the old launcher.

## The check that keeps it

`python3 sparky-os/tests/supply-chain/check-host-proc.py` reads every file of the build repository and starts nothing.
It must print `0 findings`; `tests/supply-chain/test-wiring.sh` runs it.
It refuses `systempaths=unconfined` in any quoting or variable, `--privileged`, a Docker API call with its own path lists, `SYS_ADMIN` for root, the host's `/proc` or `/sys` mounted into a container, `SPARKY_OPEN_ARGS` without an ordinary `--user`, and any `--security-opt` it does not know.
On the tree before this change it finds 180 places in 179 files.
What it cannot see: options that come from the caller's environment, and a container started by hand.

## Read a container's rights

```sh
docker inspect -f '{{json .HostConfig.ReadonlyPaths}} {{json .HostConfig.MaskedPaths}} {{.HostConfig.Privileged}} {{json .HostConfig.CapAdd}} user={{.Config.User}}' NAME
```

Docker's default names `/proc/sys` and `/proc/sysrq-trigger` in the first list.
Two empty lists with an empty `user=` is the forbidden shape.
Inside, `[ -w /proc/sys/kernel/core_pattern ]` asks the kernel without writing.

| Container | `/proc/sys/kernel/core_pattern` | bubblewrap with its own `/proc` |
| --- | --- | --- |
| root, Docker's default rights | refused | "No permissions to create a new namespace" |
| root, seccomp and AppArmor unconfined | refused | "Can't mount proc on /proc: Operation not permitted" |
| root, the system paths open as well | **writable** | works |
| uid 1000, the paths open, `--cap-drop ALL`, `no-new-privileges` | refused | works |

The last row is why no capability is needed: `SYS_ADMIN` was never what the gate missed.
An unprivileged process may mount a new `/proc` only when no other mount lies over the one it already sees.

## Traps

- **Symptom:** the build machine collects no crash any more: `/proc/sys/kernel/core_pattern` reads `core` in the place of systemd-coredump's pipe, and the kernel log says `coredump: ...(sysctl): Unsafe core_pattern used with fs.suid_dumpable=2`.
  **Cause:** a build dependency shipped a file in `/usr/lib/sysctl.d`; Debian's procps has a trigger on that folder whose script runs `sysctl --system` unless it finds systemd's runtime folder, a chroot or a `container=` variable in process 1's environment, and Docker sets none.
  The container had the system paths open for the gate, so root wrote the host's kernel.
  **Fix:** the recipe above. The launchers' shared arguments also carry `-e container=docker`, which silences procps and every script that asks the same question; that alone is not the fix, because another package's script need not ask.
  **How found:** the kernel's line gave the minute; Docker's list of containers of that minute gave one build; its `build-dep.log` held "procps: Applying updated sysctl configuration"; procps's postinst gave the condition; `ReadonlyPaths` in `docker inspect` was empty.
- **Symptom:** a recipe ends with "no such file" for its packages, after `as-build-user: written outside the mounts, left behind in the build user container:` and a list.
  **Cause:** the build folder is not a mount.
  **Fix:** step 4. **How found:** two recipes of 146 built in a `/work` made by `mkdir`; a script compared each recipe's `cd` and `chown` with its launcher's mounts.
- **Symptom:** `this container has a --tmpfs, which no second container can see`.
  **Cause:** `--volumes-from` hands on binds and volumes, never a `--tmpfs`.
  **Fix:** a volume in memory: `--mount 'type=volume,dst=/work/build,volume-opt=type=tmpfs,volume-opt=device=tmpfs,"volume-opt=o=size=8g,mode=0755"'`, and `docker rm -v`.
  **How found:** a file written by root in a `--tmpfs` was absent in the second container, and present with the volume.
- **Symptom:** `as-build-user: /run/sparky-build-user/requests is missing`.
  **Cause:** the launcher did not call `sparky_build_user_init`, or did not pass `"${SPARKY_PROV_ARGS[@]}"`.
  **Fix:** step 1.

## The way not taken

One container can hide the paths from the recipe's root: process 1 makes a user and a mount namespace, lays read-only mounts over the paths and runs the recipe there, and starts the build user's commands from outside.
It was built and it works on the stand-in package.
It was not taken because process 1 stays root with the open view for the container's whole life, starts programs from the file system the installed packages have just written, and looks to a check that reads launchers exactly like the forbidden shape.
Kubernetes reached the same rule from the other side: a container with an unmasked `/proc` must be in a user namespace ([KEP-4265](https://www.kubernetes.dev/resources/keps/4265/)).
