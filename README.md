# X11 keyboard layout indicator (C flavor)

## Why

Keyboard layout indicator for a Window Manager (openbox, fluxbox, i3, ...), or a panel (e.g., [tint2](https://github.com/aashipov/vm-images/blob/main/kiwi-ng/debian12/xfs/desktop/src/root/home/admin/.config/tint2/tint2rc))

## Requirements

`gcc`, `ld`, `make`

[nfpm](https://github.com/goreleaser/nfpm) for packaging

## Make

```sh
make clean package install PREFIX=${HOME}/.local
```

## Binaries

`x86_64` `glibc` Linux (`Debian 9` / `Centos 7` or newer) see [Releases](https://github.com/aashipov/getxkblayout-c/releases)

## Prior art

[src](https://gist.github.com/fikovnik/ef428e82a26774280c4fdf8f96ce8eeb)

[doc](https://unix.stackexchange.com/a/422493)
