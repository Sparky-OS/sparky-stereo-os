# A setup tool's plan and its run

1. Unpack the published package. Locate where it writes each package name and where the run installs it. Include data-driven firmware, device tables, and explicit choices added after detection. Keep offers out of the installation plan.
2. Put the mapping from planned name to install step in one place. A test must fail when a generated plan contains a name outside that mapping. Exercise retained facts, the package data, dynamically named firmware, and an injected unknown name. At runtime, name an unrecognised package and finish with errors.
3. Test the actual entry point through the final status in an isolated systemd container. Start with the same signed release and installed package as the user. Check the candidate in APT, the complete transaction and the resulting dpkg status. For a package that enables a service, read the unit's loaded, enabled and active states. Where the daemon has a readback command, check its result as well.
4. Exercise a working case, an unavailable candidate, a refused download with an existing candidate, and an installer that exits zero while leaving a planned package absent. Check the final exit status and the name in the tool's log and the Problems record. On recovery, check that the keyed Problems record clears.
5. Keep a baseline and a tested rollback before repeating on real hardware. Capture both the device identity and the application readback. Scope any unrelated live side effects in the bench harness and report the boundary of the proof.

Use the package's own tools to ask what was installed and started:

```sh
LC_ALL=C apt-cache policy lact
LC_ALL=C apt-get -s --no-remove install lact
dpkg-query -W -f='${Package} ${Version} ${db:Status-Status}\n' lact
systemctl is-enabled lactd
systemctl is-active lactd
lact cli list-gpus
sparky-stereo-problems list
```

Run against the matching released package first. A release that only supports dry-run fixtures can use a copy of its entry point with just that fixture guard lifted in the disposable container. Keep that modification named in the evidence. Synthetic PCI facts can exercise planning and the service lifecycle. They cannot establish that a driver or the daemon recognised physical AMD cards. On the real machine compare full PCI addresses, including the domain. Two cards with the same vendor and model can still have different addresses.

## Traps

| Symptom | Cause | Fix | How it was found |
|---|---|---|---|
| Hardware Setup plans LACT or CoolerControl, reports success, and dpkg shows nothing installed. | Some package rows matched none of the runner's independent case lists. | Use one dispatch table and fail the package test on an unmapped generated name. Check dpkg after every install step. | Compared the issued plan and runner branches from the released package and ran it to its final status in a container. |
| The laptop dry-run looks right, but APT refuses `task-laptop`. | The edition intentionally retires Debian's task wrappers. Its own image still installs their tools. | Read the wrapper's immediate relationships, check the image's actual package inputs, and plan only missing tools by their own names. Preserve the edition pin. | `apt-cache policy` showed Debian's version at −1. Removing just that pin in a disposable control gave it a candidate. |
| CoolerControl's accepted build exists, but a user's repositories show no candidate. | A stage is separate from a signed publication. | Keep both names in the plan and report each absence. Test recovery against the verified staged packages as a local source, keeping a published-repository control. | Checked both the signed index and APT policy, then located and verified the staged source closure. |
| isenkram exits zero while firmware on the plan is still missing. | A successful group exit gives no per-package guarantee. | After the group runs, require the installed dpkg status of each listed firmware package. Report each missing name. | Kept the firmware candidate in APT while substituting an isenkram process that exited zero and installed nothing. |
| `lactd` is active, but `lact cli list-gpus` times out in a test container. | The socket is listening before the daemon finishes activation and GPU discovery. The container measured a 25-second power-profiles D-Bus activation timeout and 15 seconds of GPU discovery retries. | Give readback a bounded shared deadline for normal startup. After the CLI responds, check its list against the planned addresses, including an empty-list error when a GPU was detected. | Compared timestamped `journalctl -u lactd` lines with the CLI and service states in the real systemd container. |
