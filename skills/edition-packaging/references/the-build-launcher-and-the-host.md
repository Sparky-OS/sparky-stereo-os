# The build launcher and the host

**For** anyone who starts a package build in a Docker container, or writes a recipe that does: how root installs the build dependencies and the Lean Code gate still runs its programs under bubblewrap, without any process that can change the kernel settings of the machine the build runs on.
Written on 2026-12-23 (rows 1358 and 1367) by Claude Opus 5.6; measured with Docker 29.10.2, bubblewrap 0.13.1, procps 2:4.0.8-1.1 and Linux 7.3.7.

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
   `sparky_provenance_init` stops when the image is not on this machine, names it and says the next step, and its arguments carry `--pull=never`.
   A `docker run` or `docker create` that does not take them says `--pull=never` itself.
   `sparky_build_serve` stands before the Docker command that waits for the container: `docker run`, `docker start -a NAME` or `docker wait NAME`.
   Its exit status is that command's own.
   Interrupted by HUP, INT or TERM, it removes the build's containers and image and exits 129, 130 or 143 (INT must reach it itself: see "What an interrupted build leaves").
   A launcher in Python starts `sparky-os/repo/run-build-container.sh` with the options of `docker run`.
2. The recipe, in the container, as root: `apt-get install`, `apt-get build-dep`, `useradd`, `chown`.
3. Each step that reaches the gate (`dpkg-buildpackage`, `lean.release check-link`, a script that runs either) goes through

   ```sh
   bash /run/as-build-user.sh builder env NAME=value dpkg-buildpackage -us -uc -j4
   ```

   in the place of `runuser -u builder -- env ...`.
   Environment, folder, output and exit status are as with `runuser`; standard input is empty.
   The status is the end of the command, read from `docker wait`; 125 with a sentence means that Docker did not tell, or that the request could not be written.
   When the answer itself cannot be written, the launcher removes the build and ends with 125, because the recipe would wait for it for ever.
   The launcher answers by committing the container and running the command from the copy as that user, with the system paths open, no capability and no way to gain one.
4. The build folder is a mount (`/work`, `/out`), because the second container shares the first one's mounts and network, takes the same `--cpus`, `--cpuset-cpus`, `--memory` and `--shm-size`, and nothing else.
   What a step writes anywhere else, `/tmp` and the home folder included, stays behind and is named at its end (the first 20 lines), also when the step's end could not be read.
   Two things are not named.
   The container's own memory file systems, `/dev`, `/dev/shm` and `/dev/mqueue`, are not looked at: `docker diff` reads the container's layer and they are not in it.
   A changed `/tmp`, `/var/tmp`, `/run`, `/root` or home folder with no file left in it is dropped from the list, because every program that makes and removes a temporary file changes it.
   A recipe with no such folder gets a volume: `--mount type=volume,dst=/work`, removed with `docker rm -v`.
5. A container that is never root needs no second one: `--user "$(id -u):$(id -g)" "${SPARKY_OPEN_ARGS[@]}"`.
   Its launcher calls `sparky_never_root` first: when root starts the launcher, that number is 0.

The cost, measured on KRdp's recipe: one commit is 28 s and 1.6 GB for the length of the build, on 450 s for the whole recipe (container of 2.2 GB, a busy machine), and the packages are the same bytes as from the old launcher.

An image is built with `tools/https-only-build.sh`, never with a bare `docker build`.
It stops before `docker build` when an image that the Dockerfile needs is not on this machine, or is there for another platform only: `FROM` with its `ARG` values, `COPY --from=`, `RUN --mount` with `from=`, and a `# syntax=` line.
Bringing a public image to the machine is the person's own step, at a terminal: `docker pull --platform linux/amd64 debian:testing`.

## In a build guest

`tools/recipe-in-guest` runs the same recipe files in a QEMU guest, where no container holds the open paths.
The guest has its own kernel, so its root writes its own `/proc/sys` and never the host's; `buildguest-init.sh` therefore gives the guest an `/run/as-build-user.sh` of its own, which is `runuser` with an empty standard input.
A guest root made before 2026-12-23 lacks it: make it again with `buildguest-build.sh`.

## What an interrupted build leaves

A build stopped by HUP or TERM, by Ctrl-C in its terminal, or whose launcher alone is killed, leaves nothing: containers, the committed image, the request folder and unnamed volumes go.
INT sent to the launcher's PID alone (`kill -INT PID`) does not stop it (measured on 2026-12-23: 20 s later the launcher, both containers and the image were still there, and the build kept the processors).
Stop one PID with TERM, or send INT to the whole group as the terminal does (`kill -INT -- -PGID`).
TERM waits for the end too when a launcher has a TERM trap of its own; on 2026-12-23 none of the 154 files that call `sparky_build_serve` has one.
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
Its `rootfs.sh` and `pack.sh` lay a read-only bind over the chroot's own `/proc/sys` right after they mount `/proc` there, and over its `/proc/sysrq-trigger`, so the scripts of the packages installed in the chroot cannot write the host's settings through them.
A mount that fails stops the script (`tests/supply-chain/test-build-loops.sh`, with a stand-in `mount`; the real bind was measured in the first round for `/proc/sys` alone).
procps's own script stops there by itself, because `ischroot` says yes; the bind is for every script that does not ask.
`mmdebstrap --mode=root` mounts the chroot's `/proc` read-only by itself.

## The check that keeps it

`python3 sparky-os/tests/supply-chain/check-host-proc.py` reads every file of the build repository and starts nothing.
It must print `0 findings`; `tests/supply-chain/test-wiring.sh` runs it, its own tests, `test-build-loops.sh`, `test-dockerfile-images.py` and the helper's tests (`lean/tests/test_provenance_init.py`, about 90 s, with a stand-in `docker`).
It reads each launch as Docker does: options up to the image's name, with the variables and arrays that the file sets, a command kept in an array or a variable (`"${cmd[@]}"`, `$D run`), Docker's own options before the command (`docker -H ... run`), a program or a verb in quotes or in a variable (`docker "run"`, `docker "$verb"`), and the lists of words that a Python file builds.
It refuses:

- the open paths in any quoting or variable: `systempaths=unconfined`, `--privileged`, an API call with its own path lists, and any `--security-opt` it does not know;
- `SPARKY_OPEN_ARGS` without an ordinary `--user` before the image's name, in every value that the user's variable takes; group 0 is not ordinary;
- `SYS_ADMIN`, `SYS_MODULE`, `SYS_RAWIO`, `SYS_PTRACE` or `ALL` added for root, joined with `=`, on the next line or through a variable;
- the host's `/`, `/proc`, `/sys`, `/run`, `/var` or Docker's folder, or an engine's socket, given to a container, in any spelling (`//proc`, `/srv/../proc`) and also as the device of a volume;
- a disk, the host's memory (`/dev/mem`), the whole of `/dev`, or `--device-cgroup-rule`;
- `--sysctl`, `nsenter`, and the host's `--pid`, `--ipc`, `--uts`, `--userns` or `--cgroupns`;
- `docker exec` as root;
- a `run` or `create` without `--pull=never`;
- `docker pull`, and `docker build` anywhere but in `tools/https-only-build.sh` with its image check in front.

What it cannot judge is a finding of its own, "cannot-judge": an option, or the value of one of these options, from a variable that the file does not set, and `--user "$(id -u)"` with the open paths in a launcher that does not refuse root.
A variable counts as the image only by its name (`IMAGE`, `BASE_IMAGE`, `img`), so an image in `"$1"` gets a name first: `image=$1`.
Each file that stays is in the check's `EXCEPTIONS` with its reason, and an exception that finds nothing is a fault.
On the tree before row 1358 the first form of the check found 180 places in 179 files.

What it does not see of the rights:

- a container started by hand, or with options from the caller's environment: `${NET:---network none}` is read as its default, and `${x:+--user 1000}` as given;
- the folder behind a `-v` whose path is a variable that the file does not set; `/dev`, `/etc` or `/home` as a mount; `--volumes-from`; `--network=host`; other capabilities, and any capability given to an ordinary user's container;
- a launch without `-e container=docker` (the shared arguments hold it);
- options read from another file or handed to an API in other words; a word built by a command substitution; the callers of a function that hands its words to `docker`;
- root from the image: `docker exec` or an image whose own user is root, when the launch names no user;
- `systemd-nspawn`, `unshare` and `chroot`; `nsenter` named by a variable (`n=nsenter; $n --target 1`);
- `RUN --security=insecure` in a Dockerfile, and `docker buildx build --allow security.insecure`;
- a mount source that climbs from a variable (`-v $PWD/../../../proc:/h`); `--runtime=NAME`;
- in a page, everything but the open paths and an unknown `--security-opt`.

What it does not see of the pull rule:

- `docker compose run` and `up`, `docker service create`, `buildah from` and `skopeo copy`;
- docker-py's `containers.run` and `images.pull`, and the API's `images/create`;
- words that `xargs` gives to `docker` (`echo run img | xargs docker`), and a Perl or JavaScript list (`execFile("docker", ["run", "img"])`);
- a program's name built from pieces (`${a}er run`) or by a command (`$(command -v docker) run`), and a verb that the file does not set (`docker "$1" img`, Python's `['docker', verb]` with `verb` an argument);
- `SPARKY_PROV_ARGS` emptied after `sparky_provenance_init`, or its stop ignored (`sparky_provenance_init X || true`);
- a launch in a page.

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
  **Fix:** the recipe above.
  The launchers' shared arguments also carry `-e container=docker`, which silences procps and every script that asks the same question; that alone is not the fix, because another package's script need not ask.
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
  **Cause:** the launcher took the step's status from `docker inspect` in a loop on `State.Running`.
  One question that Docker did not answer ended the loop, and `State.ExitCode` of a container that still runs reads 0.
  **Fix:** the status comes from `docker wait`, or from `ExitCode` only beside a `State.Status` of `exited`; everything else is 125 with a sentence.
  In a launcher of your own, write `status=$(docker wait "$NAME")`, never `docker inspect -f '{{.State.ExitCode}}'`.
  **How found:** a reviewer asked what each Docker question does when it fails; a stand-in `docker` that fails one `inspect` while a step ends with 7 made the helper answer 0 (`lean/tests/test_provenance_init.py`).
- **Symptom:** in a build guest, `bash: /run/as-build-user.sh: No such file or directory`.
  **Cause:** the guest's root was made by a `buildguest-build.sh` from before 2026-12-23. **Fix:** make it again.
  **How found:** one recipe started in a guest with the earlier init stopped at its first build step.
- **Symptom:** the gate ends a build with `ended early: received N of the signed M bytes`, or with `the connection was cut: received N of the signed M bytes`; before 2026-12-23 it said `corrupt download, signed size or SHA-256 differs` for both.
  **Cause:** the bytes ran out before the signed size, and Python hands on the short rest without an error.
  `ended early` means only that: the server may hold a shorter file than the signed index says, or the package behind a `file:` address is truncated.
  `the connection was cut` is said when the answer had promised more, by its own `Content-Length` or as a chunked answer without its end.
  **Fix:** for a cut, start the build again.
  For `ended early`, compare the size on the mirror (`curl -sI ADDRESS`) or of the local file with the signed index first.
  `corrupt download` means that all the bytes came and their SHA-256 is wrong, and it prints both sums.
  A `+lc1` source built again brings its own copy of the gate (`debian/sparky-lean-toolkit`) and so the message of its day.
  **How found:** four builds of one recipe in a guest stopped at four different files; the last had a copy of the gate that prints sizes and received 899018 of the signed 1101136 bytes.
  That number alone does not say whether the connection was cut, and nobody recorded the answer's `Content-Length`, so the cause in the guest is not known.
- **Symptom:** a message names a cause, people hunt it, and it is not there: `the connection was cut` for a mirror that held a shorter file.
  **Cause:** the program knew that N of M bytes came and wrote the usual reason for it.
  **Fix:** a message says what was measured, and names a cause only behind the measurement that shows it: here N below the answer's own `Content-Length`.
  **How found:** a reviewer sent the gate a complete answer of 900 bytes, a truncated `file:` package and a chunked answer that was cut: the first two were called cut, the third ended in a raw `IncompleteRead`.
- **Symptom:** a stopped build's container goes on using the processor.
  **Cause:** Ctrl-C and TERM reach the launcher, not the daemon's containers; bash runs a trap only when its foreground command ends; a signal ignored when the shell starts (INT in a job started with `&` by a script) cannot be trapped.
  **Fix:** wait in the background and poll (`docker wait NAME &`), trap the three signals, and watch the launcher's own PID from the part that serves.
  **How found:** one row per signal, sent to the launcher alone and to its process group, with the containers, images, volumes and folders counted afterwards.
- **Symptom:** a build starts and ends with `Unable to find image 'NAME' locally` and `error getting credentials`, and a passphrase window may open on the desktop of the build machine.
  **Cause:** the image is not there, so Docker asks the registry for it and first asks the credential helper of the person's `~/.docker/config.json`.
  **Fix:** build or load the image or, when it is a public one, `docker pull NAME` yourself at a terminal.
  A launcher now stops at `sparky_provenance_init` with `the image NAME is not on this machine` and that step, and a launch without the helper says `--pull=never` and ends with `No such image` and 125.
  An empty `DOCKER_CONFIG` folder is not the cure: it silences the helper, and Docker still asks the registry for the name, so a build may run in an image that nobody chose, or fail minutes later with the registry's words.
  **How found:** an image whose build script had stopped before its commit; the recipe's log held the helper's gpg time-out.
  Then every `docker run` and `docker create` of the tree was listed with its `--pull` word.
- **Symptom:** the same question to the registry from a script without any `docker run` for that image.
  **Cause:** `docker build` asks a registry for a `FROM` image that is missing, and it has no `--pull=never`.
  An image that is there for another platform, or a `docker-container` builder, which has its own store, leads there too (from how Docker works, not measured here: the measurement would ask the registry).
  **Fix:** build through `tools/https-only-build.sh`, which asks `docker image inspect` for each image first.
  It also builds with Docker's own builder (`BUILDX_BUILDER=default`).
  **How found:** a reviewer listed every route of the tree to a registry: eight scripts reach the wrapper, and one recipe had a `docker pull` of its own.
- **Symptom:** a test of the tree is green where Docker is missing and red where Docker runs: `the image no-such-image:0 is not on this machine`.
  **Cause:** the test handed the helper a made-up image name, and the helper now stops on one.
  **Fix:** a stand-in `docker` first on `PATH`, for that step alone, which answers `image inspect` for one made-up name, refuses every other name and fails on any other command.
  Run such a test twice: with Docker reachable, and in a container without it.
  **How found:** a reviewer ran the block on the build machine; the round's own runs were all in a container without Docker.
- **Symptom:** a build waits for ever after a step has ended; the log says `echo: write error: No space left on device` in `build-provenance.sh`.
  **Cause:** the disk of the launcher's `TMPDIR` is full.
  The step's status could not be written, `mv` did not run, and the recipe waited for a file that nobody would make.
  **Fix:** free the disk.
  The launcher now ends with 125, says the step's status and removes the containers; a step whose request cannot be written does not run and gives 125.
  **How found:** a memory file system of 64 kB as `TMPDIR`, filled while the step ran: the old helper still waited after 30 s, the new one ended with its step of 3 s (three rows of 3 to 4 s each, 13:27:02 to 13:27:13).
- **Symptom:** a script under `set -e` goes on after a command failed in it: here `mount -o remount,bind,ro` never ran and the build continued with a writable `/proc/sys`.
  **Cause:** the shell's own rule.
  `set -e` does not act on a command that fails before `&&` or `||`, except the last one of the list.
  In `mountpoint -q X || { mount --bind X X && mount -o remount,bind,ro X; }` a failing `mount --bind` stands before `&&`, so nothing stops.
  **Fix:** two commands in the braces: `|| { mount --bind X X; mount -o remount,bind,ro X; }`.
  The braces are the last part of the `||` list, so a failure in them counts.
  The function must be called plainly: `set -e` is off in everything called from an `if`, before `&&` or `||`, or after `!`.
  **How found:** a reviewer ran both forms with a failing first command in bash, dash and busybox sh.
- **Symptom:** a disk guard says nothing and the disk fills.
  **Cause:** its loop asked `docker inspect` whether the container runs; one question without an answer ended the loop, and the build went on alone.
  A guard that follows `docker wait NAME &` with `kill -0` has the same hole one step along: that client can fail too, and the loop ends with it.
  **Fix:** follow the container's end, and believe only a `docker wait` that ended with 0:

  ```sh
  failed=0
  docker wait "$name" > /dev/null & ended=$!
  while :; do
  	if ! kill -0 "$ended" 2> /dev/null; then
  		! wait "$ended" || break                  # it told the end
  		failed=$((failed + 1))
  		[ "$failed" -lt 12 ] || { echo "Docker did not tell the end of $name: stopping it" >&2; docker kill "$name"; exit 1; }
  		echo "docker wait $name failed: asking again" >&2
  		docker wait "$name" > /dev/null & ended=$!
  	fi
  	# sample the disk; docker kill "$name" under the floor
  	sleep 5
  done
  ```

  A launcher with a build user writes `sparky_build_serve docker wait "$name" > /dev/null &`, which goes on by itself while the container runs.
  `guarded()` of `packages/craft-suite/build.sh` is the whole form.
  **How found:** a stand-in `docker` that fails its first `inspect`; four launchers built on with 1 GB free.
  The second hole: a reviewer read what the new loop does when its own `docker wait` fails; `test-build-loops.sh` now runs each guard with a first `wait` that fails.
- **Symptom:** a clean-up trap leaves its folder and says nothing, and the build ends with another status than its own.
  **Cause:** the trap started a container to give files of root back, sent its words to `/dev/null`, and the image was not on this machine.
  **Fix:** take the image that the build itself needs and has checked, remove the folder first and start the container only when that fails, and let Docker's words through.
  **How found:** a reviewer read the trap beside the new stop; a stand-in `docker` without the image showed status 125 in the place of 3 and no word.
- **Symptom:** a step that ends itself with a signal (`kill -TERM $$`) is reported with status 0.
  **Cause:** it was process 1 of its container, and the kernel drops a signal that process 1 sends to itself without a handler, so the shell went on to its end.
  Process 1 also has to take in processes whose parent has ended, which a build tool does not do.
  **Fix:** the second container is created with `--init`: Docker's `docker-init` is process 1 and the statuses are those of `runuser` again (137, 143, 139).
  **How found:** one row per way to end, through the helper with and without `--init` and through `runuser`.
- **Symptom:** in the container, `fatal: not a git repository: .../.git/worktrees/NAME`, from a recipe that asks git for its files.
  **Cause:** the build tree is a `git worktree`: its `.git` is a file that names a folder of the main clone, and the container does not have that folder.
  **Fix:** start the launcher from a clone.
  **How found:** the same recipe at the same commit finished from the clone.

## The way not taken

One container can hide the paths from the recipe's root: process 1 makes a user and a mount namespace, lays read-only mounts over the paths and runs the recipe there, and starts the build user's commands from outside.
It was built and it works on the stand-in package.
It was not taken because process 1 stays root with the open view for the container's whole life, starts programs from the file system the installed packages have just written, and looks to a check that reads launchers exactly like the forbidden shape.
Kubernetes reached the same rule from the other side: a container with an unmasked `/proc` must be in a user namespace ([KEP-4265](https://www.kubernetes.dev/resources/keps/4265/)).
