# Building TRACT

[Back to the README](../README.md)

Everything is built in Docker containers on an x86-64 Linux machine. Run the commands from the root of the repository.

## A patched Ubuntu package

`patches/PKG/` holds the patches for the Ubuntu package `PKG`, and `revision` the number appended to its version.
The build takes the current source from the Ubuntu archive, applies the patches and builds the packages:

```sh
mkdir -p out/PKG
docker run --rm -v "$PWD/patches/PKG:/p:ro" -v "$PWD/research/build-ubuntu.sh:/b.sh:ro" -v "$PWD/out/PKG:/out" ubuntu:26.04 bash /b.sh PKG
```

Each patch names its author and license at the top; see also `patches/COPYRIGHT`.

The packages that are not in Ubuntu, the Fluent theme and Touchégg, have a script of their own, which takes a clone of the
repository of the program as `/s`:

```sh
git clone https://github.com/JoseExposito/touchegg
docker run --rm -v "$PWD/touchegg:/s:ro" -v "$PWD/patches/touchegg:/p:ro" -v "$PWD/research/build-touchegg.sh:/b.sh:ro" -v "$PWD/out:/out" ubuntu:26.04 bash /b.sh
```

## The kernel

`research/kernel/` holds the configuration and the ported patches; `research/build-kernel.sh` builds the packages.

## TRACT's own packages

Their sources are in `packages/`, `antibody/`, `deskset/`, `fonts/`, `gtk3-module/` and `xorg-module/`.
The meta packages are built with `research/build-meta.sh`, the other parts with the `build.sh` beside them or
the `research/build-*.sh` script of their name.

## The ISO

`distro/build.sh` makes the live and installer image. It takes TRACT's packages from a signed APT repository in
`server/cdn/stable/` (a copy of the public repository, or your own built from the packages above):

```sh
distro/build.sh        # the result: out/iso/
```
