# Everything TRACT changes

[Back to the README](../README.md)

TRACT is Ubuntu 26.04 LTS with an Xfce desktop based on Zorin OS 18.2 Lite. This page lists what it changes on top of that.

- [Menus and clicks](#menus-and-clicks)
- [Windows](#windows)
- [Taskbar, panel and start menu](#taskbar-panel-and-start-menu)
- [Mouse, files and drag and drop](#mouse-files-and-drag-and-drop)
- [Notifications and networks](#notifications-and-networks)
- [Settings](#settings)
- [Keyboard and input](#keyboard-and-input)
- [Look](#look)
- [Startup and sessions](#startup-and-sessions)
- [Windows programs](#windows-programs)
- [Video and discs](#video-and-discs)
- [Applications](#applications)
- [Languages and fonts](#languages-and-fonts)
- [Kernel, memory and system](#kernel-memory-and-system)
- [Hardware support](#hardware-support)
- [The ISO and the installer](#the-iso-and-the-installer)
- [All antibodies](#all-antibodies-96)

## Menus and clicks

- **No click wasted on closing a menu.** A press outside an open menu closes it *and* reaches what is under it, so a click, double click or drag works at once. In GTK, Qt and Chromium programs, and with touch.
- **Menus open at their full height**, never squashed behind scroll arrows when there is room on the screen.
- **A click does not move what is under the pointer:** pressing a partly visible button, check box or entry does not scroll the page first.
- **Header-bar buttons are easy to hit**, also in the gaps between them and, when maximized, from the very edge and corner of the screen.
- **Menu shadows follow your window manager setting**, and menus are drawn solid when there is no compositor.

## Windows

**Where windows appear**
- **New windows go around the center**, else into the largest free space, else where they cover others least, else they cascade. How much overlap is allowed can be set.
- **Cascading as Windows does it** is also a choice.
- **Dialogs come up on their window**, near the pointer.
- **A window that waits for a dialog points to it:** pressing it raises the dialog and flashes its title bar.
- **Settings and other dialogs of GNOME applications are windows of their own**, not sheets inside the application.

**Choosing a window**
- **Alt+Tab shows the window itself:** the selected one in front, the others almost transparent, instead of a blue frame. The one you choose shines shortly.
- **Win+S, the button beside the start button or four fingers up show all windows side by side**, live and each on its monitor; choose with the arrow keys, the mouse or a tap, or close one with its round button or a middle click. Minimized windows are there too.
- **Drag a window in that list to another workspace or monitor.**
- **A workspace comes back with the window you used last.**

**Moving and snapping**
- **Snap only when you mean it.** A window snaps to screen borders and other windows while you move it slowly; move it fast and it passes freely. The timing and speed can be set.
- **Shift inverts snapping** while moving or resizing. Turned on this way, a window also lines up with the same edge of another window, and a resized edge snaps to the screen edges.
- **Windows do not get lost above the screen:** they pass the top edge without sticking and come back when let go.
- **A maximized window dragged off keeps its title bar under the pointer.**
- **Win+arrows:** pressing the same direction again leaves the window snapped, Win+Down restores it, and a maximized window with its own title bar fills its half.
- **The start menu and other popups are never moved or tiled** by those keys.
- **Windows kept above stay below the panel and full-screen windows**; a full-screen window keeps covering its monitor while you work on another.

**Resizing and drawing**
- **A wide invisible resize border** around windows, adjustable in the settings.
- **Resize also where a window touches the screen edge or a panel.**
- **No in-between picture** when maximizing, restoring, tiling or going full screen.
- **The last step of a resize is always applied.**
- **Clean edges with and without a compositor:** no black borders, no light arcs in rounded corners, and nothing stays black when the compositor is turned on.
- **GTK 4 windows keep their size** after being closed maximized, and keep their shadow and resize borders after the window manager restarts.

## Taskbar, panel and start menu

**Taskbar**
- **Square buttons**, as wide as the start button.
- **Reorder pinned buttons by a plain drag.**
- **Middle click or Shift+click opens a new window**, also in Files.
- **Pins of applications that are not installed are kept** instead of silently disappearing.
- **Buttons get lighter** under the pointer and for the active window, in the light and dark theme; so do the start button, the notification area, the clock and every other button.

**Window list**
- Appears after a short delay you can set.
- **Hover a window in the list to see it in place**, with the others almost transparent.
- **Its pictures are live**, also those of minimized windows and of other workspaces.
- **Middle click closes a window.**
- Passing over another button does not take the open list away; a click elsewhere or a key closes it at once.

**Panel**
- **Hides the moment a window covers it**, also while you drag, without animation and without a strip left on screen.
- **Comes back when nothing is over it**, also after restoring from maximized or closing the last window.
- **A click on the hidden panel's edge shows it and clicks through:** throw the pointer into the corner and click once to open the start menu.
- **Notification-area items are as wide as you set** (tray, indicators, notifications, volume, power).
- **Speaker and microphone sliders have their own icons.**

**Start menu**
- **It opens the moment you press the button,** not when you let go, and is prepared beforehand, also for its first opening.
- **Pin to the taskbar** from the right-click menu of any application.
- **Rounded corners and shadow** like other menus.
- A plain grid icon as the start button.

## Mouse, files and drag and drop

- **The first notch of the wheel is never lost**, in GTK programs and in Brave.
- **Drops follow Shift and Ctrl** everywhere (Shift moves, Ctrl copies), and ask only when you drag with Alt or the middle button.
- **Drag with the right button** in Files, then choose copy, move or link.
- **"Show in folder" and desktop folders open in your preferred file manager.**
- **Desktop icon names you can read** on any wallpaper.
- **Calmer default sizes** of icons on the desktop and in the file managers.

## Notifications and networks

- **Nothing vanishes under your pointer:** a notification turns paler before it goes, then slides away; hovering keeps it a little longer.
- **A notification that changes stays in its place**, and when one leaves, those after it glide into the gap.
- **Notifications stay off the panel**, also a hidden one.
- **None while something is full screen** on that monitor (urgent ones still come); they are kept in the log.
- **Network notices arrive in order:** "Disconnected" never follows "Connection Established" after a quick reconnection.
- **The Wi-Fi password is ready to type:** the cursor is already in the field.
- **No password window that only flashes:** it appears only when something is asked.

## Settings

- **Every settings page can go back to the system defaults**, one tab or all: window manager, accessibility, keyboard, mouse, power, screensaver, removable drives and media.
- **Erased settings take effect at once**, and the dialogs show the real default.
- **Lock on sleep stays on** when a related setting is reset.
- **No crash** when resetting removable-media commands.
- **The settings window does not scroll under your click.**
- **No application icon in title bars.**

## Keyboard and input

- **Key repeat in the steps of Windows**, with its default timing.
- **Win alone opens the menu only when pressed and released by itself**, so Win+arrows reach the windows.
- **All shortcuts of an action work** when it has several, and more window actions can be given keys.
- **Keyboard Remapper:** pick a key on a picture of your keyboard and choose what it does: another key or shortcut, a sequence, or nothing.
- **The pointer hides while you use a touch screen**, and comes back when you move the mouse.
- **Touchpad gestures that follow your fingers:** three fingers maximize, restore, minimize and switch windows; four fingers show the list of windows or the desktop and switch workspaces. *Touchpad Gestures* in the settings shows each one as a moving picture and lets you choose another.
- **Tap to click** on touchpads, also on the login screen.
- **Tab in the terminal ignores upper and lower case:** `cd dow` + Tab finds Downloads.

## Look

- **A warm linen-and-pillow wallpaper** and a login screen in morning light.
- **Fluent theme**, applied to GTK 4 applications too.
- **Qt and older GTK applications dressed to match.**

## Startup and sessions

- **Tux sleeps on a pillow** while the system boots.
- **A quiet boot menu** with the same style.
- **Programs open at once after logging out and in again**, instead of after more than a minute.
- **Windows in the boot menu:** other systems on the computer are found and offered for 4 seconds, without editing a file. The one you chose last is offered first the next time, so a restart in the middle of a Windows update comes back to Windows.
- **No 30 seconds of waiting** at every start from a btrfs disk: 4 seconds. Once a system is chosen, the screen turns black until it appears. The menu uses the resolution of the screen where the firmware would offer 800x600.

## Windows programs

- **Wine (64 and 32 bit) is included**, and `.exe` and `.msi` files open by double click.
- **Input method candidates appear at the text cursor** instead of covering the line you type.
- **Japanese fonts of Windows are substituted**, so Japanese text does not show as boxes.
- **A newer winetricks** than Ubuntu's. It is not in the start menu; run `winetricks --gui` in a terminal to open it.

## Video and discs

- **Drag a video to move the player window**; it stays under the pointer, and double click still toggles full screen.
- **Floating controls and a hiding cursor** in the video player.
- **Inserting a music CD or video disc starts playback.**

## Applications

- **Antibodies:** switch any fix off on its own, to compare with the original behaviour.
- **Report a Problem** (Ctrl+Print): take a picture or recording, trim and mark it, and describe what happened.
- **Brave** web browser, **Files** (Nautilus) as file manager, **Roxterm** terminal, **Text Editor**.
- **Software** with Flatpak (Flathub) and Snap.
- **Mission Center** to see what the computer is doing.
- **Menu editor**, **user management**, **passwords and keys**.
- **A console editor you can leave:** jed instead of vim.
- **preload-ng** loads often-used programs ahead of time.

## Languages and fonts

- **English or Japanese**, chosen at the boot menu or in the installer. Nothing Japanese-only stays unless you choose Japanese.
- **With Japanese:** Fcitx 5 with Mozc Zen (with voice input) ready to use, Henkan/Muhenkan to turn it on and off, BIZ UD fonts for the screen, a tighter UD Gothic for the terminal, and the language packs. The clock and location default to Japan.

## Kernel, memory and system

- **Linux 7.3 tuned for the desktop:** BORE scheduler, full preemption, 500 Hz timer, ADIOS I/O scheduler, BBR3 and more. Ubuntu's kernel is kept as a fallback, and is the one used with Secure Boot.
- **Compressed swap in memory** that can recompress, instead of a swap file.
- **Updates that keep up:** when Ubuntu updates a package TRACT changes, it is rebuilt, tested and released, and installed like any security update.

## Hardware support

What TRACT's kernel does for certain hardware, on top of Linux itself. It is part of the drivers, so it cannot be switched off like an antibody.

- **Sound after a restart from Windows:** on computers with the Realtek ALC285 audio chip, the speaker could stay silent or give a siren-like noise when Linux was started by a restart from Windows. The driver now wakes the chip up properly.
- **Less power for the audio chip:** on a Lenovo laptop with the Realtek ALC285 (17aa:60f2), the chip goes into its deepest low power state 5 seconds after the last sound, as in Windows. From there, sound starts about 30 ms later.

## The ISO and the installer

- **Try it live** before installing.
- **Rescue tools** on the live system (ddrescue, testdisk, memtest and others).
- **btrfs with compression**, if you choose btrfs.
- **Unused firmware and wallpapers left out.**

## All antibodies (96)

Each fix below has a name and can be switched off on its own, in the *Antibodies* application or by writing the name to `~/.config/antibody/disabled`. What is listed above and not here is a choice of TRACT (software, defaults, looks), not a fix.

### Authentication

**No window that only flashes**

- `polkit-no-empty-dialog`: The authentication window comes up only when a password or an answer is asked

### Brave

**Do not lose the first step of the wheel**

- `chromium-wheel-first-step`: After the pointer came into Brave from another window, or was moved by another device than the wheel, the first wheel step did nothing (fixed in Chromium 160; retired when Brave is built on it)

### Desktop

**Names of the desktop icons readable on any wallpaper**

- `desktop-labels-readable`: A dark edge all around the white names, which had only a faint shadow and could not be read on a white wallpaper; under the pointer a dark background, where the name turned dark and could not be read on a black one. In the Fluent theme

### File managers

**Drops follow Shift and Ctrl, without asking every time**

- `thunar-drop-ask-only-when-asked`: Thunar asks only when dragged with Alt or the middle button
- `xfdesktop-drop-ask-only-when-asked`: The desktop asks only when dragged with Alt or the middle button
- `nautilus-drop-action-from-keys`: Files: drops from other applications move with Shift, copy with Ctrl, otherwise move within one disk

**Folders open in the preferred file manager**

- `thunar-leave-filemanager1`: Thunar leaves "show in file manager" and the desktop's folders to the preferred one

**Folders on a file server without asking again for each file**

- `thunar-remote-ask-once`: Thunar listed a folder on the network, then asked the server for every file again, for its type and for the total size. Now it uses what came with the list, as Files does: a folder of 900 files sorted by type is there in half a second instead of four

**Films and copies from a file server that takes long to answer**

- `gvfs-larger-reads`: Files on `smb://` were read 128 kB at a time, each piece asked for only after the last had come, so films stopped and copies crawled on a fast network with a long delay. Now a piece is as much as comes in 0.15 seconds, up to 4 MB. In a test at 1 Gbit/s with a delay of 5 ms, more than 4 times faster. A slow line such as Bluetooth stays as slow as it is

### Files

**Drag with the right button, as in Thunar**

- `nautilus-right-button-drag`: The right button opened the menu as soon as it was pressed, so an item could not be dragged with it. Now moving drags the item, and the drop asks: copy, move or link. Releasing the button without moving, or holding it for a moment, opens the menu. A drop from another application that wants to ask, such as a drag with the right button from Thunar, asks too
- `gtk-right-button-drag-asks`: GTK 3 and GTK 4 on X11: a drag with the right button asks at the drop what to do, when the source allows it (GTK took every drag for one with the left button)

### GNOME applications

**Dialogs as windows of their own**

- `adw-dialog-window`: The preferences and other dialogs of libadwaita applications such as Files and Text Editor are windows of their own, as on the other desktops, not sheets inside the window of the application

### GTK 3

**A click does not move what is under the pointer**

- `gtk-click-stays`: A click on a partly visible button, check box or entry does not scroll the page under the pointer

**Menus open at their full height**

- `gtk-menu-late-items`: The menus of the notification area, such as that of fcitx5, sometimes opened squashed, with arrows to scroll, although there was room on the screen: the size was fixed while the theme still animated the shadow, which then took the room of the items. Also, a menu did not grow for items that came later

### GTK 3 / GTK 4

**Press the buttons of a header bar between them, and from the edge of the screen when maximized**

- `gtk-edge-buttons`: In a window which draws its own title bar (a header bar), a press in the padding between two of its buttons goes to the nearer one (a gap wider than 16 pixels stays free, to move the window by it), and when the window is maximized, a press above a button up to the top edge of the screen goes to it, and the outermost button on each side reaches that edge of the screen and the corner, whatever the button layout, and also when it is a button the application put there. The pointer there shows the button as hovered. Also in the title bar GTK draws itself for a window which set none (with GTK_CSD=1). Only where nothing but the boxes around the buttons is, so no other widget loses a press. Before, a press there did nothing

**Do not lose the first step of the wheel**

- `gtk-wheel-first-step`: After the pointer entered a window or the input device switched, the first wheel step did nothing

### GTK 4

**GTK 4 windows keep their size, shadow and resize borders**

- `gtk-unmaximize-size`: A window which was maximized when it was last closed (Files, Text Editor) gets the size it had back when it is unmaximized; it lost the width of its shadow at each round of maximize, close, open and unmaximize
- `gtk-shadow-after-wm-restart`: After the window manager was restarted (as after an update), windows opened later keep their shadow and the invisible borders to resize them; before, they had neither until the application was restarted

**See which item of a menu the arrow keys have chosen**

- `gtk4-menu-keys`: In the menus of GTK 4 applications such as Files, the item chosen with the arrow keys has the background of the one under the pointer; only the color of its text changed a little. In the Fluent theme

### GTK 4 / libadwaita

**GTK 4 applications follow the desktop**

- `adwaita-desktop-gtk-theme`: Use the GTK theme of the desktop on top of the built-in style
- `adwaita-popup-shadow`: Menus follow the shadow setting of xfwm4 and are solid without a compositor

### Image viewer

**A window that answers while a picture loads**

- `ristretto-load-in-background`: Pictures are decoded, and the types of the files in the folder are found, in the background, and the times and names of the files come with the list of the folder. The window could not even be moved for that time, 9 seconds and more with a folder on a slow network

### Keyboard

**Win with the arrows moves the window**

- `super-tap`: The Super key opens the menu only when pressed and released by itself; while it is held, Super with the arrows reaches the window manager
- `xfwm4-all-shortcuts`: Every shortcut of a window manager action works; with Super+Right and Super+keypad 6 for the same action, only one of them did

### Memory

**Compressed memory that can recompress, and restarts without failing**

- `zram-recompress`: The compressed swap in memory (zramswap) takes a list of algorithms: the first compresses, the next ones recompress what stayed large (":N" sets the level); algorithms that the running kernel does not have are left out instead of failing. A restart no longer fails while udev still holds the device, nor when the zram module cannot be removed

### Menus

**No click needed only to close a menu**

- `menu-click-through`: A press outside an open menu closes it and also reaches the window below, so that the click, double click or drag there works at once; for the menus of every program (GTK 3, GTK 4, Qt, Chromium and others) and for touches
- `gtk3-popup-shadow`: Menus of GTK 3 programs follow the setting of the window manager for the shadow of menus (they draw their own shadow)

### Network

**Notices in the order of what happened**

- `network-notice-order`: "Disconnected" comes before "Connection Established" after a quick reconnection, not after it

**Type the Wi-Fi password at once**

- `wifi-password-focus`: The window which asks for the Wi-Fi password has the cursor in the password entry, where what was typed went nowhere

### Notifications

**Notifications that do not get in the way**

- `notify-panel-area`: Notifications are placed off the panel, also off one that is hidden
- `panel-area`: The panel says where it comes up, which a hidden panel did not, so that notifications can stay off it
- `notify-fullscreen-dnd`: No notifications while a full screen window covers their monitor (urgent ones still come up); they are kept in the log
- `notify-gentle-exit`: A notification gets a little paler before it goes and slides away, hovering over it or new words keep it, and the ones after it slide into the gap after a moment

### Panel

**Taskbar buttons that behave like Windows**

- `dock-square-buttons`: Square buttons, as wide as the start button
- `dock-plain-drag`: Reorder pinned buttons by a plain drag
- `dock-keep-missing-pins`: Keep the pin of an application that is not found
- `dock-middle-click-new-window`: Middle click and Shift+click open a new window, also in Files

**Hide the panel at once, without animation, and bring it back when nothing is over it**

- `panel-autohide-at-once`: A window over the panel hides it at once, also while dragged; no slide; no strip at the edge
- `panel-recheck-frame-extents`: After a window near the panel was restored from maximized, the panel stayed hidden until the window was moved
- `panel-show-without-active-window`: When the active window was closed and no other became active, the panel stayed hidden
- `panel-strip-click`: A click on the strip of a hidden panel shows the panel and clicks what is under the pointer there, so that the pointer thrown into the corner opens the start menu with one click even while the panel hides; before, the click only brought the panel back

**Buttons of the panel that get lighter under the pointer and when active**

- `task-buttons-lighter`: One step lighter under the pointer and one for the active window, in the light and in the dark theme; they got darker, and blue for the active window under the pointer. In the Fluent theme
- `start-button-lighter`: The start button gets lighter under the pointer and while its menu is open, in the same steps as the task buttons; it got darker. In the Fluent theme
- `panel-buttons-lighter`: The other buttons of the panel, the notification area and the clock get lighter under the pointer too, in the same steps; they got darker. In the Fluent theme

**Items of the notification area as wide as you set**

- `status-item-width`: The system tray, indicators, notifications, volume and power take the width set in the panel preferences (Appearance, Icons) on a horizontal panel

**Tell the speaker and microphone sliders apart**

- `volume-icons`: The sliders in the menu of the volume button have the icons of the speaker and of the microphone

**A window list of the taskbar that follows the pointer and the hand**

- `dock-peek-delay`: The window list appears after a delay set in the dock settings (300 ms); while one is shown, the list of another button replaces it only when the pointer stays on that button for a shorter delay, also set there (150 ms), so that a pointer which only passes over a neighbouring button keeps the open list
- `dock-peek-window`: While the pointer is on a window of the list, that window is shown in front at its place and every other window almost transparent, at once; leaving the list, a click or the list closing ends it. Needs the compositor
- `dock-hide-peek-on-press`: A click outside the dock, such as on the start button, or a key closes the window list at once
- `dock-middle-click-close`: A middle click on a window in the list closes it
- `dock-list-stays`: The window list stays at its place when a window comes or goes while the panel has hidden itself; it jumped to another edge of the screen. It closes when the window chosen in it takes the place of the panel (full screen) or is the only one of the list and on another workspace; it came up again in the corner of the screen
- `dock-live-previews`: The pictures in the window list follow the windows as long as it is open, also those of minimized windows and of windows on other workspaces, whose programs draw only meanwhile; before, these kept an old picture. Turned off with the pictures of minimized windows in the window manager tweaks. Needs the compositor
- `panel-popup-place`: The window list of a panel that was hidden comes up beside the panel; it came at the top of the screen

### Power manager

**Sliders that can be taken anywhere on the knob**

- `power-slider-grab`: The lower half of the knob of a slider can be taken too

### Session

**Programs open at once after logging in again**

- `portal-wait-for-display`: After a quick logout and login, the desktop portal failed and Nautilus and other programs opened nothing for more than a minute

### Settings

**Put settings back to the defaults of the system**

- `settings-reset`: The settings of the window manager, the accessibility, keyboard and mouse, the power manager, the screensaver and the removable drives and media have a button that resets the open tab, and from its menu every tab; both ask first

**Settings that are simple to use**

- `settings-key-repeat-steps`: Key repeat with the steps of Windows
- `settings-no-icon-in-gtk-decoration-layout`: No application icon in the title bar of GTK windows
- `settings-window-action-names`: The keyboard settings name the actions that the window manager adds (maximize only, restore, restore or minimize), so that keys can be given to them
- `settings-click-stays`: A click in the settings window does not move the list under the pointer

### Start menu

**The start menu opens at once**

- `start-button-on-press`: The start menu opens when the start button is pressed, and a second press closes it; before, it waited until the button was let go
- `start-menu-ready`: The list of applications, the layout and the icons of the start menu are prepared while it is closed: after login, after it was closed and after applications were installed or removed; before, the first opening waited for them

**Pin an application to the dock from the start menu**

- `menu-pin-to-dock`: The context menu of an application has "Pin to Dock", checked when it is pinned, as in the menu of a dock button; choosing it again unpins it

**Shadow and rounded corners on the start menu**

- `menu-shadow`: The menu has the shadow and corners of the theme's menus

### Video player

**Moving the window by the video**

- `celluloid-drag-anchor`: A window dragged by its video stays under the pointer, a double click still toggles full screen, and every drag works

**A window that answers while a film loads**

- `celluloid-no-waiting`: The window is closed at once, also while a film on a slow network is loading, and does not wait for the player to answer. It stayed for seconds

### Window manager

**A dialog comes up on its window, near the pointer**

- `xfwm4-dialog-on-parent`: A dialog which gives no position of its own (all GTK 4 dialogs, such as the preferences of Files and Text Editor) is centered on its window; it came up in the middle of the screen, far from the window and the pointer

**A window which waits for a dialog shows that dialog when it is pressed**

- `xfwm4-modal-flash`: A press on a window which waits for its modal dialog raises the dialog and makes its title bar blink three times, as on Windows; before, nothing happened and the user was left to find out why the window did not answer

**The window that comes to the front gets the keys**

- `xfwm4-own-time`: A window of another workspace chosen in the taskbar gets the keys, the shortcuts and the gestures; before, it came to the front, but they went on to the window that was active there before. The window manager gives the focus and takes the keyboard with the real time of the X server, so that no later decision is lost to an earlier one

**Maximize and snap windows without an in-between picture**

- `xfwm4-maximize-at-once`: Maximizing, restoring, tiling, full screen and dragging keep the old picture until the program has drawn the new size (at most 250 ms), instead of the window sticking to the top left for a moment. A window put back meanwhile, as when dragged to the top and off again, follows at once
- `xfwm4-snap-from-maximized`: A maximized window that draws its own decorations fills the half of the screen it is tiled to, instead of staying narrower
- `xfwm4-drag-restore`: A maximized window that draws its own decorations, dragged off, keeps its title bar under the pointer
- `xfwm4-snap-stays`: Win with an arrow to the side a window is already snapped to leaves it there, instead of giving it its old size back; Win+Down does that

**Windows and menus stay where they can be reached**

- `xfwm4-title-back`: A window can be moved past the top of the screen without sticking, and comes back when let go; before, it stuck for a short way and then stayed out of reach
- `xfwm4-popup-stays`: The start menu and other popups are not moved, resized or tiled by Win with the arrows

**Snap only when you want while moving a window**

- `xfwm4-thixo-snap`: Smart snapping: a moved or resized window snaps to the screen borders and to other windows only while it moves slowly; the snapping distance grows from a set time on, and a fast motion lets go of the window and counts the time again; Shift snaps at once. On, with its times and speed, in the settings of the window manager
- `xfwm4-shift-snap`: Holding Shift while moving or resizing a window inverts snapping to the screen edges and other windows; an edge being resized snaps to the screen edges too, not only to panels
- `xfwm4-snap-inner`: When snapping is off in the settings and Shift turns it on, a moved window also lines up with the same edge of another window (left to left, top to top, and so on), not only with the opposite edge, as a resize always did; not with panels or the screen edges; snapping on in the settings stays as it was

**Keep the panel within reach, and full screen windows covering their monitor**

- `xfwm4-layers`: Windows kept above stay below the panel and full screen windows (before, they covered both); a full screen window stays over the panel while another monitor is in use; what the panel pops up is in front of notifications

**Windows are cascaded as Windows places them**

- `xfwm4-cascade`: A third choice in the Placement tab of Window Manager Tweaks, and the last step of the intelligent placement, the default: every new window, whatever its size, goes one step (the height of a title bar) right of and below the last one, from the top left of the screen, and when the bottom is reached, goes back to the top, still one step right of the last one; when the right edge is reached, starts again at the left, one step below where the last round started, so that the rounds do not cover each other, until that start no longer fits; a window as high as the screen, with no room for a step down, goes along the top one step right of the last one, one as wide down the left edge one step below it

**New windows go around the center, else into free space, else are cascaded**

- `xfwm4-intelligent-placement`: The default, and a fourth choice ("Intelligent") in the Placement tab of Window Manager Tweaks, for windows that leave their position to the system: 1. the first free slot around the center: on each axis up to 3 slots side by side, as many as the window fits into the whole screen, centered and taken from the middle out (2 1 3, or 1 2), nearest the center first, then the left column before the right; with a panel that is not always shown, a window too large for the screen less the panel but not for the whole screen gets one slot in the middle of the whole screen on that axis and the slots as above on the other; 2. else the middle of the largest free space, one step (the height of a title bar) away from the screen edges; 3. else where it overlaps the other windows least, when less than the share set under the choice (0 to 50 % in steps of 5, 20 % by default) of the new window lies over them and it covers less than that share of each of them; 4. else cascaded. The panels are kept off, here and in the cascade, though a self-hiding panel reserves no room. A rough grid makes it take a few microseconds, with 4 windows or 1000

**Resize a window also at the edge of the screen or a panel**

- `xfwm4-resize-inside`: Where a side of a window touches the edge of the screen or a panel, its resize handle, which lies outside the window, reaches up to 6 px into the window, so that the resize cursor appears there even when the pointer does not stop on the last pixel; maximized windows still have no handles, so a click in the top right corner of the screen closes a maximized window

**Clean window edges with and without a compositor**

- `xfwm4-cut-client-shadow`: Cut the own shadow of self-decorated windows when it would be black or is not wanted
- `xfwm4-expose-on-compositing`: Windows draw themselves again when the compositor is turned on
- `xfwm4-last-resize-step`: The last step of a resize is applied

**See the windows themselves while choosing one**

- `alt-tab-peek`: While Alt+Tab is held, the selected window is shown in front at its place and every other window almost transparent, as for the window list of the taskbar, instead of a blue frame; a quick Alt+Tab changes nothing on the screen in between. A minimized window is shown too, live. Needs the compositor
- `switch-glow`: The window chosen with Alt+Tab or a swipe of three fingers shines around its border for less than half a second; a maximized or full screen window shines inside its edge. Needs the compositor
- `window-overview`: Win+S shows the windows of the workspace side by side, each on the monitor it is on, with their contents live. The arrow keys and Enter, the mouse or a tap choose one; the round button at its corner or a middle click closes it; Esc, Win+S or a click beside them closes the list. It begins at the active window, or on the monitor with the pointer. With swipes on the touchpad it follows the fingers. Minimized windows stand in a row below, or among the others, as set in the settings. A window dragged in the list goes to another monitor, or to another workspace by the row of workspaces that comes up. A gesture that restores or minimizes acts on the selected window. The key can be changed in the settings. Needs the compositor
- `window-overview-button`: A button beside the start button shows the list of windows. It is added once to a panel that you already have, and stays away if you remove it
- `workspace-last-window`: A workspace comes back with the window that was active there last, also after passing it quickly or when the panel had the focus; before, another window could become active

**Swipes with three and four fingers**

- `touchpad-gestures`: Three fingers up maximize the window, down restore it or, when it is not maximized, minimize it, to the sides they switch windows; four fingers up and down show the list of windows and the desktop, to the sides they switch workspaces, and all of these follow the fingers. A tap with two fingers on a touch screen is a right click. A quick swipe to the side with three fingers switches exactly one window. "Touchpad Gestures" in the settings gives each swipe another action. Made by Touchégg

**No pointer in the way on a touch screen**

- `touch-hide-cursor`: The pointer is hidden when the screen is touched, and comes back when a mouse, a touchpad or a pen moves or a button is pressed; it stayed where the finger had been

### Windows

**Window corners with no light fringe**

- `csd-corners`: The content of windows that draw their own title bar is clipped to the round bottom corners, with no light arc in the corners of dark content such as a terminal

### Wine

**IME candidates at the place of input**

- `wine-ime-default-at-caret`: The input method is told the composition string or caret position (imm32, winex11)
- `wine-ime-default-window-at-caret`: Wine's own composition window appears at the caret
- `wine-riched20-ime-charpos`: Rich edit controls (WordPad and others) tell where the composition string is
