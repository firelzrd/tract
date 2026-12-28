<p align="center">
  <img src="docs/banner.png" alt="TRACT — Tux Receives Antibody Cocktail Therapy — Every click, considered" width="100%">
</p>

<p align="center">
  <b>A desktop where every click has been thought through.</b><br>
  Ubuntu 26.04 LTS and Xfce, with the rough edges of everyday use fixed in the programs themselves.
</p>

<p align="center">
  <img alt="Ubuntu 26.04 LTS" src="https://img.shields.io/badge/Ubuntu-26.04_LTS-E95420?logo=ubuntu&logoColor=white">
  <img alt="Xfce 4.20" src="https://img.shields.io/badge/Xfce-4.20-2284F2?logo=xfce&logoColor=white">
  <img alt="Linux 7.3 with BORE" src="https://img.shields.io/badge/Linux-7.3_%2B_BORE-009900?logo=linux&logoColor=white">
  <img alt="Status: prototype" src="https://img.shields.io/badge/status-prototype-8e8e94">
</p>

<p align="center">
  <img src="docs/desktop.png" alt="The TRACT desktop with the start menu open" width="88%">
</p>

---

## Why TRACT

Most desktops are a thousand small frictions: a click that only closes a menu, a dialog that opens on the far side of the screen, a scroll wheel that ignores its first notch, a window that snaps where you did not want it. Each is small. Together they are the difference between a desktop you use and one you fight.

TRACT goes after them one by one. Every fix is a change to the program that had the problem, written so that it can be offered upstream, tested in a virtual machine before it ships, and rebuilt within hours whenever Ubuntu updates the package underneath.

## What feels different

- **No click wasted on closing a menu.** Click outside an open menu and it closes *and* the click reaches what is under it.
- **Dialogs come up on their window**, near the pointer, and a window that waits for a dialog points to it.
- **Snap only when you mean it.** Move a window slowly and it snaps to edges; move it fast and it passes freely.
- **See every window at once**, live and side by side: Win+S, a button on the panel, or four fingers up on the touchpad, with the windows following your fingers.
- **Notifications that do not vanish under your pointer**, and network notices that arrive in order.
- **Remap any key** on a picture of your keyboard, with Keyboard Remapper.
- **Every fix can be switched off on its own** in the *Antibodies* application.

**[Everything TRACT changes →](docs/features.md)**

## Reporting a problem

<p align="center">
  <img src="docs/report.png" alt="Report a Problem: a screenshot being marked before it is sent" width="80%">
</p>

Something still feels wrong? Open **System → Report a Problem** or press **Ctrl+Print**. Take a picture or a recording of the screen, trim it, mark it with a pen, arrows and text, crop it to what matters, and answer three questions: *what you did*, *what should have happened*, and *what happened instead*. Then paste the saved report into a [new issue](../../issues/new/choose) and drag the picture or the recording into it.

## Download

You need a 64-bit PC (amd64), at least 1.5 GB of RAM and 15 GB of disk space.

TRACT is a prototype: try it in a virtual machine or on a spare computer first. The ISO is about 3 GB.

The boot menu offers **English** and **Japanese**. Japanese input (Fcitx 5 with Mozc), Japanese fonts and the Japanese language packs are installed only when Japanese is chosen. With Secure Boot on, the system starts with Ubuntu's signed kernel.

**[Torrent of the newest ISO](https://pub-929f78efce8d478f9e66ff0b793363c7.r2.dev/iso/tract-amd64.torrent)**

Or download it directly and check it:

```sh
B=https://pub-929f78efce8d478f9e66ff0b793363c7.r2.dev/iso
curl -fLO "$B/$(curl -fsS "$B/LATEST" | head -n 1)"
curl -fsS "$B/SHA256SUMS" | sha256sum -c
```

## Install

1. Write the ISO to a USB stick of 4 GB or more. **This erases the stick.** Use a tool such as [balenaEtcher](https://etcher.balena.io/), or on Linux `sudo dd if=tract-*-amd64.iso of=/dev/sdX bs=4M conv=fsync status=progress`, where `/dev/sdX` is the stick: check it with `lsblk` first, because the wrong disk is overwritten without asking.
2. Start the PC from the stick and pick your language. You can try TRACT without installing it.
3. Open the installer on the desktop. **Choosing to erase a disk deletes everything on it**, so back up what you need first.

An installed system gets its updates from the TRACT repository automatically.

## What is here

| Folder | Contents |
|---|---|
| `patches/` | Patches to Ubuntu and Zorin OS packages: fixes and TRACT's defaults. Each names its author and license on top; see also `patches/COPYRIGHT` |
| `antibody/` | The Antibodies and Report a Problem applications |
| `gtk3-module/`, `xorg-module/` | Fixes loaded as modules (menu click-through and others) |
| `packages/`, `deskset/`, `fonts/` | TRACT's own packages, wallpapers and font settings |
| `distro/` | How the ISO is built |
| `research/` | Build scripts of the packages and the kernel |

How to build it yourself: [docs/building.md](docs/building.md).

TRACT builds on the work of Ubuntu, Xfce and Zorin OS Lite.

## License

- **Code written for TRACT** (the applications, modules, scripts and build tools): [GPL-3.0-or-later](LICENSE).
- **Patches:** each is under the license of the software it changes; see `patches/COPYRIGHT` and the header of each patch.
- **Artwork made for TRACT** (logos, mascot drawings, wallpapers, boot pictures): [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
- **Fonts** keep their own license (SIL Open Font License): Anton, and Inter in the boot menu pictures.

Tux, the Linux penguin, was drawn by Larry Ewing (lewing@isc.tamu.edu) with The GIMP; the Tux drawings here are based on that character.
