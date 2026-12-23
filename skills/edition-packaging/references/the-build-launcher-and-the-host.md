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
   Its exit status is that command's own. Interrupted by HUP, INT or TERM, it removes the build's containers and image and exits 129, 130 or 143 (INT must reach it itself: see "What an interrupted build leaves").
   A launcher in Python starts `sparky-os/repo/run-build-container.sh` with the options of `docker run`.
2. The recipe, in the container, as root: `apt-get install`, `apt-get build-dep`, `useradd`, `chown`.
3. Each step that reaches the gate (`dpkg-buildpackage`, `lean.release check-link`, a script that runs either) goes through

   ```sh
   bash /run/as-build-user.sh builder env NAME=value dpkg-buildpackage -us -uc -j4
   ```

   in the place of `runuser -u builder -- env ...`.
   Environment, folder, output and exit status are as with `runuser`; standard input is empty.
   The status is the end of the command, read from `docker wait`; 125 with a sentence means that Docker did not tell.
   The launcher answers by committing the container and running the command from the copy as that user, with the system paths open, no capability and no way to gain one.
4. The build folder is a mount (`/work`, `/out`), because the second container shares the first one's mounts and network, takes the same `--cpus`, `--cpuset-cpus`, `--memory` and `--shm-size`, and nothing else.
   What a step writes anywhere else, `/tmp` and the home folder included, stays behind and is named at its end.
   A recipe with no such folder gets a volume: `--mount type=volume,dst=/work`, removed with `docker rm -v`.
5. A container that is never root needs no second one: `--user "$(id -u):$(id -g)" "${SPARKY_OPEN_ARGS[@]}"`.

The cost, measured on KRdp's recipe: one commit is 28 s and 1.6 GB for the length of the build, on 450 s for the whole recipe (container of 2.2 GB, a busy machine), and the packages are the same bytes as from the old launcher.

## In a build guest

`tools/recipe-in-guest` runs the same recipe files in a QEMU guest, where no container holds the open paths.
The guest has its own kernel, so its root writes its own `/proc/sys` and never the host's; `buildguest-init.sh` therefore gives the guest an `/run/as-build-user.sh` of its own, which is `runuser` with an empty standard input.
A guest root made before 2026-12-23 lacks it: make it again with `buildguest-build.sh`.

## What an interrupted build leaves

A build stopped by HUP or TERM, by Ctrl-C in its terminal, or whose launcher alone is killed, leaves nothing: containers, the committed image, the request folder and unnamed volumes go.
INT sent to the launcher's PID alone (`kill -INT PID`) does not stop it (measured on 2026-12-23: 20 s later the launcher, both containers and the image were still there, and the build kept the processors). Stop one PID with TERM, or send INT to the whole group as the terminal does (`kill -INT -- -PGID`).
When every process of the launcher is killed at once, or the power goes, nothing can clean up.
The next start of the same recipe then finds the rest by its labels (`sparky.build.recipe`, `sparky.build.step`, `sparky.build.by`) and by the folder `sparky-build-user.*` in `TMPDIR`, says what it removes, and begins.
A build that still runs is told apart by its launcher's PID and start time and is never touched.
To look by hand:

```sh
docker ps -a --filter label=sparky.build.recipe --format '{{.Names}} {{.Status}} {{.Label "sparky.build.recipe"}}'
docker images --filter label=sparky.build.step
```

## The image build

`sparky-os/iso-build/build-beta.sh` stays `--privileged`: it mounts a root file system and packs it.
Its `rootfs.sh` and `pack.sh` lay a read-only bind over the chroot's own `/proc/sys` right after they mount `/proc` there, so the scripts of the packages installed in the chroot cannot write the host's settings.
procps's own script stops there by itself, because `ischroot` says yes; the bind is for every script that does not ask.
`mmdebstrap --mode=root` mounts the chroot's `/proc` read-only by itself.

## The check that keeps it

`python3 sparky-os/tests/supply-chain/check-host-proc.py` reads every file of the build repository and starts nothing.
It must print `0 findings`; `tests/supply-chain/test-wiring.sh` runs it.
It reads each launch as Docker does: options up to the image's name, with the variables and arrays that the file sets.
It refuses:

- the open paths in any quoting or variable: `systempaths=unconfined`, `--privileged`, an API call with its own path lists, and any `--security-opt` it does not know;
- `SPARKY_OPEN_ARGS` without an ordinary `--user` before the image's name;
- `SYS_ADMIN`, `SYS_MODULE`, `SYS_RAWIO`, `SYS_PTRACE` or `ALL` added for root, joined with `=`, on the next line or through a variable;
- the host's `/`, `/proc` or `/sys`, Docker's socket or a block device given to a container;
- the host's `--pid`, `--ipc`, `--uts`, `--userns` or `--cgroupns`;
- `docker exec` as root.

An option, or the value of one of these options, from a variable that the file does not set is a finding of its own, "cannot-judge", and never a pass.
Each file that stays is in the check's `EXCEPTIONS` with its reason, and an exception that finds nothing is a fault.
On the tree before this change the first form of the check found 180 places in 179 files.

What it does not see: a container started by hand or with options from the caller's environment; the folder behind a `-v` whose path is a variable that the file does not set; `/dev` as a mount; `--network=host`; other capabilities; options read from another file or handed to an API; a word built by a command substitution.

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
  **Fix:** step 1. **How found:** the script looks for the fifo before it asks, because without one the request would wait for ever; a recipe started by hand in a container without the launcher shows it.
- **Symptom:** a gate step is reported as passed and its packages are missing or were never judged; the build user's container still runs.
  **Cause:** the launcher took the step's status from `docker inspect` in a loop on `State.Running`. One question that Docker did not answer ended the loop, and `State.ExitCode` of a container that still runs reads 0.
  **Fix:** the status comes from `docker wait`, or from `ExitCode` only beside a `State.Status` of `exited`; everything else is 125 with a sentence. In a launcher of your own, write `status=$(docker wait "$NAME")`, never `docker inspect -f '{{.State.ExitCode}}'`.
  **How found:** a reviewer asked what each Docker question does when it fails; a stand-in `docker` that fails one `inspect` while a step ends with 7 made the helper answer 0 (`lean/tests/test_provenance_init.py`).
- **Symptom:** in a build guest, `bash: /run/as-build-user.sh: No such file or directory`.
  **Cause:** the guest's root was made by a `buildguest-build.sh` from before 2026-12-23. **Fix:** make it again.
  **How found:** one recipe started in a guest with the earlier init stopped at its first build step.
- **Symptom:** a stopped build's container goes on using the processor.
  **Cause:** Ctrl-C and TERM reach the launcher, not the daemon's containers; bash runs a trap only when its foreground command ends; a signal ignored when the shell starts (INT in a job started with `&` by a script) cannot be trapped.
  **Fix:** wait in the background and poll (`docker wait NAME &`), trap the three signals, and watch the launcher's own PID from the part that serves.
  **How found:** one row per signal, sent to the launcher alone and to its process group, with the containers, images, volumes and folders counted afterwards.
- **Symptom:** a build starts and ends with `Unable to find image 'NAME' locally` and `error getting credentials`, and a passphrase window may open on the desktop of the build machine.
  **Cause:** the image is not there, so Docker asks the registry for it and first asks the credential helper of the person's `~/.docker/config.json`.
  **Fix:** `docker image inspect NAME` before the launcher, `--pull=never` on a `docker run` of your own, and for a test rig a `DOCKER_CONFIG` folder of its own, left empty.
  **How found:** an image whose build script had stopped before its commit; the recipe's log held the helper's gpg time-out.
- **Symptom:** in the container, `fatal: not a git repository: .../.git/worktrees/NAME`, from a recipe that asks git for its files.
  **Cause:** the build tree is a `git worktree`: its `.git` is a file that names a folder of the main clone, and the container does not have that folder.
  **Fix:** start the launcher from a clone. **How found:** the same recipe at the same commit finished from the clone.

## The way not taken

One container can hide the paths from the recipe's root: process 1 makes a user and a mount namespace, lays read-only mounts over the paths and runs the recipe there, and starts the build user's commands from outside.
It was built and it works on the stand-in package.
It was not taken because process 1 stays root with the open view for the container's whole life, starts programs from the file system the installed packages have just written, and looks to a check that reads launchers exactly like the forbidden shape.
Kubernetes reached the same rule from the other side: a container with an unmasked `/proc` must be in a user namespace ([KEP-4265](https://www.kubernetes.dev/resources/keps/4265/)).
