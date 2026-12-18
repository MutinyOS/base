# mutinyos-base

The file tree that makes this MutinyOS and not "busybox on a kernel". Nothing
is compiled here. `make` copies `etc/` and `bin/` into `$MUTINY_ROOT`, and
that is the whole job.

Twelve files, 2719 bytes in total.

## what is in here

| file                | bytes | what it does                                              |
| ------------------- | ----- | --------------------------------------------------------- |
| `make`              | 357   | copies `etc/` and `bin/` into `$MUTINY_ROOT`              |
| `bin/mutiny-install`| 675   | puts the live rootfs onto a whole block device            |
| `etc/os-release`    | 115   | the distro identity, six `KEY=value` lines                |
| `etc/hostname`      | 9     | one word, `mutinyos`, read by `rc.init`                   |
| `etc/issue`         | 14    | the banner `rc.init` prints at boot                       |
| `etc/motd`          | 209   | seven lines on what to do next                            |
| `etc/passwd`        | 71    | `root` and `nobody`, no other users                       |
| `etc/group`         | 26    | the two matching groups                                   |
| `etc/fstab`         | 359   | four pseudo filesystems, no root entry                    |
| `etc/inittab`       | 144   | four entries for busybox init                             |
| `etc/rc.init`       | 519   | runs once at boot and brings the system up                |
| `etc/rc.shutdown`   | 221   | runs at shutdown and puts it down                         |

`.gitignore` is the only other file in the repo and it holds editor leftovers.

## using it

```
MUTINY_ROOT=/path/to/rootfs ./make
```

`make` starts with `: "${MUTINY_ROOT:?set MUTINY_ROOT}"`. With the variable
unset it prints `MUTINY_ROOT: set MUTINY_ROOT` and stops with a non-zero
status, 2 under dash. A stray run cannot write into the host filesystem.

It `cd`s into its own directory first, so it can be run from anywhere. The
copy is `cp -R -p` for `etc/` and `bin/`, then `chmod 755` on `etc/rc.init`,
`etc/rc.shutdown` and `bin/mutiny-install`, because git does not keep the
executable bit. Everything else stays 644.

`live/make` calls this itself. Running it by hand is only a way to look at the
tree before it gets packed.

## decisions worth knowing

### no /bin/sh in this tree

`base` ships no `/bin/sh` symlink. The dash binary comes from `core/out/dash`
and the `live` stage makes the symlink, since `/init` has to run before
anything is mounted. `etc/passwd` still names `/bin/sh` as root's shell,
because by the time anything reads it the symlink exists.

### inittab is four entries

```
::sysinit:/etc/rc.init
::respawn:-/bin/sh -l
::ctrlaltdel:/sbin/reboot
::shutdown:/etc/rc.shutdown
```

There is no getty and no login program, so init goes straight to a shell on
the console. Two things about that second line matter.

- The leading `-` tells busybox init the command is an interactive shell and
  asks it to give that shell a controlling tty.
- The `-l` makes dash a login shell, so it reads `/etc/profile` and
  `$HOME/.profile`. A non-login shell reads no profile at all, and `pkg` needs
  `MUTINY_REPO`, `MUTINY_ROOT` and `MUTINY_BUILD` from `/root/.profile`.

`/root/.profile` is written by `live`, not by this repo. busybox init leaves
`HOME=/`, so `live`'s `/init` exports `HOME=/root` before it execs init.
Without that the login shell would look for `/.profile` and find nothing.

### rc.init

18 lines, in this order:

1. mount proc, sysfs and devtmpfs
2. create `/dev/pts`, `/tmp` and `/run`
3. mount a tmpfs on `/tmp`
4. bring up loopback with `ip link set lo up`
5. set the hostname from `/etc/hostname`
6. export `PATH` and the three `MUTINY_*` variables
7. print `/etc/issue`

The exports in `rc.init` die with the script. The shell that init respawns
later takes its environment from `/root/.profile`, which is why that file
exists.

### rc.shutdown

10 lines. `sync`, then `umount` on `/tmp`, `/dev`, `/sys` and `/proc` by name,
then `mount -o remount,ro /`, then `sync` again.

It does not use `umount -a`. There is no `/etc/mtab` in this image, so
`umount -a` would have nothing to read and would do nothing at all.

### mutiny-install

```
mutiny-install /dev/vda
```

It checks the argument and prints `usage: mutiny-install <device>` if there is
none, checks that the argument is a block device and prints
`not a block device: <dev>` if it is not, then prints `this wipes <dev>` and
asks `sure? [y/n]`. Only `y` goes on.

After that it makes one ext2 filesystem on the device, mounts it at
`/tmp/mutiny-install` and copies an explicit list of directories:

```
bin sbin etc root usr var home tmp
```

The list is explicit on purpose. A blind `cp -R /` would walk into `/proc` and
`/dev`, which are not files. `/proc`, `/sys` and `/dev` are created empty on
the target instead. It ends with `sync`, `umount`, and
`done, boot it with root=/dev/vda rw and no initrd`.

That device is then booted with `root=/dev/vda rw` and no initrd. This is how
persistence works in MutinyOS: no overlayfs, no union mount, one install step.

## shell

Every script here is POSIX sh and runs under dash, which is `/bin/sh` in the
image. All four pass `dash -n`.

Nothing in the image prints `/etc/motd` on its own, since there is no getty
and no login program. The file is there for one to read.
