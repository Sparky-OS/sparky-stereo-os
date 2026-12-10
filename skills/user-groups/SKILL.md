---
metadata:
  requires-packages: passwd
name: user-groups
description: >-
  The Unix groups every desktop user of the edition gets (audio, video, render, plugdev, input, dialout and the rest a
  feature needs), however the account is made (adduser EXTRA_GROUPS, useradd, Calamares users.conf, the first user),
  adding a group when a feature needs one, never a root-equivalent group, sparky-stereo-user-groups apply, check and
  propose, the installer's sudo without the password (NOPASSWD in /etc/sudoers.d). Load it when a device needs plugdev or
  uaccess, a serial port or a USB device is refused, a new user misses a group the first user has, a games group is
  missing in a container, a package wants to add a group, or the installer's users page must offer a choice that writes a
  system rule.
---

# User groups for desktop users

## Working recipe

1. Before adding a feature that sits behind a Unix group, find where the group is checked: a udev rule, a polkit rule, a daemon's configuration, or the package's postinst.
2. Add the group to the one list, with that reason, and run the package's tests, the control that must fail included.
3. Never change an existing account; print what it would need instead.

**Check freshness first.**
Written on 2026-10-14 for `sparky-stereo-user-groups` 0.1.0; published on 2026-10-23; the installer's sudo choice added on 2026-12-09 (queue row 659).
The package's own README in [the build tree](https://github.com/Sparky-OS/sparky-stereo-os-build/tree/main/sparky-os/packages/sparky-stereo-user-groups) holds the current list and the reason for each group; it wins over this page.
The general [`sparky-stereo`](../sparky-stereo/SKILL.md) skill comes first.

## Why

Daniel, 2026-10-10: "this is a pain all the time for users coming from windows, where they don't even know this type of thing exists".
People coming from Windows do not know Unix groups exist, so "permission denied" on a wheel, a serial board, a printer or a virtual machine is the edition failing them.

## The rule

- **One list:** `/etc/sparky-stereo/user-groups`, a conffile of the `sparky-stereo-user-groups` package, one group per line, each with a comment saying what needs it.
- **The groups (0.1.0):** games, dialout, plugdev, audio, video, bluetooth, netdev, lpadmin, scanner, kvm, render and sambashare.
- **Add a group only** when a package the edition installs or recommends needs it, and cite where the group is checked.
- **Never a group that equals root, reads every keystroke, the password hashes or every log:** root, adm, admin, disk, docker, input, kmem, lxd, operator, podman, shadow, staff, sudo, sys, systemd-journal, tty, wheel, or any group whose gid is 0. `sparky-stereo-user-groups apply` and `check` refuse such a list.
- **libvirt stays out** (Daniel, 2026-10-14): its members can act as root through system VMs. kvm stays, for user-session VMs.
- **Administration stays sudo** for the administrator account (the installer's first user, which gets Sparky's own sudo and wheel from the calamares package, or an administrator made in System Settings).
- **Existing users never change**, on install or later. `sparky-stereo-user-groups propose` prints the `usermod -aG` line each local user would need and runs nothing.

## Sudo without the password, chosen on the installer's users page

Daniel, 2026-11-17: "we should integrate, in the screen where these things are defined, if the user also wants to enable sudo without password - nice option to offer there".
The users page has the box "Use sudo without asking for the password.", unticked by default (not his words: the default keeps what Debian and SparkyLinux do, a password for sudo), with one sentence under it on what it does; the summary page says whether sudo will ask.
Ticked, the installer writes `NAME ALL=(ALL:ALL) NOPASSWD: ALL` for that one account to `/etc/sudoers.d/20-installer-nopasswd`, only after `visudo` has accepted it; removing that file turns it off.
The groups do not change either way.
Where the page, the job and the summary live in Calamares, how the rule is written without ever breaking sudo, the proof in a target and the traps: [the installer's users page: an option that writes a system rule](references/installer-users-page-option.md).

## One mechanism for the three ways an account is made

| Way | Where the groups go | Why it works |
|---|---|---|
| adduser | `EXTRA_GROUPS` and `ADD_EXTRA_GROUPS=1` in a marked block at the end of `/etc/adduser.conf` | adduser reads one file, and the last assignment wins ([adduser.conf(5)](https://manpages.debian.org/testing/adduser/adduser.conf.5.en.html)) |
| System Settings, Users page | the same block | Debian's AccountsService (23.13.9-8) creates accounts with `/usr/sbin/adduser --add-extra-groups`, not useradd; measured in a container. Measure before assuming |
| The installer (Calamares) | `/etc/calamares/modules/users.conf`, generated from the calamares package's `/usr/share/calamares/modules/users.conf` with the groups added to `defaultGroups` (`must_exist: false`, `system: true`) | Calamares reads the `/etc` file first. The generated file is marked, a dpkg trigger regenerates it when the calamares package changes the shipped one, and an administrator's own `users.conf` is never overwritten |

- `sparky-stereo-user-groups apply` writes all of it, `remove` takes it out (the package does this on removal), and `status` shows it.
- Plain `useradd` from a root shell is not covered: it is the low-level tool, and the person using it chooses.
- A group that exists only when its package is installed (sambashare, scanner, bluetooth, lpadmin) is given when it exists; adduser warns about a missing group and goes on.

## Membership, not pam_group

pam_group (`/etc/security/group.conf`) would give the groups only to logins on the seat.
polkit's `isInGroup`, CUPS's `SystemGroup` and Samba's usershare directory read the account's membership in `/etc/group`, not a login process's groups, so lpadmin, netdev and sambashare would still fail on a seat login.
The cost is that an SSH login of the same account has the same groups (tested), as a Debian installer's first user does.

## Testing

`tests/run-tests.sh` in the package runs in a throwaway container with accountsservice, polkit, sshd and the calamares package.
- It creates a user each way and checks the exact group sets, leaves an existing user alone, and checks that `remove` restores `adduser.conf` byte for byte.
- The control plants docker in the list and in `adduser.conf` (`PLANT=docker`) and must fail.

## Traps

- **`pam_group` misses system services:** Putting groups in `/etc/security/group.conf` only updates login processes, whereas `polkit`'s `isInGroup`, CUPS `SystemGroup` and Samba usershares check `/etc/group`.
- **Calamares schema, summary and `visudo` permissions:** Adding an option requires updating `users.schema.yaml` (`additionalProperties: false`), `UsersViewStep::prettyStatus()`, `chmod 0440` (since `visudo -f` creates `0640`) and testing `-g root` instead of a group the user already holds ([installer-users-page-option.md](references/installer-users-page-option.md)).
- **`AccountsService` uses `adduser`:** Debian's `AccountsService` creates accounts via `/usr/sbin/adduser --add-extra-groups` rather than `useradd`, and plain `useradd` from root does not apply `EXTRA_GROUPS`.
- Not covered by it: a real display-manager login and Calamares' exec phase; the installer's user is reproduced with Calamares' own commands.
