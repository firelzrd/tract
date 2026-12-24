# deskset

A tool that lets you write your desktop and application settings once in YAML, then delivers them to the right place for whichever environment you have installed.

```yaml
name: My settings
when: {lang: ja}                # optional: lang / desktop / command
settings:                       # common names (list them with deskset list)
  font.ui: BIZ UDPGothic 10
  keyboard.repeat.windows: {delay: 1, speed: 31}
  ime.on: [Henkan]
raw:                            # things that have no common name
  - {xfconf: xfwm4 /general/snap_to_border bool, value: true}
  - {ini: {file: ~/.config/app.conf, section: main, key: x}, value: 1}
```

See what would change with `deskset diff NAME`, apply it with `deskset apply NAME`, and revert with `deskset undo`. `deskset get` prints the current settings as YAML.

- The mapping between common names and their locations is in `keys.yaml`. There are four kinds of write target: xfconf, GSettings, ini-format files, and whole files.
- Profiles live in `~/.config/deskset/profiles/`, `/etc/deskset/profiles/` and `/usr/share/deskset/profiles/`.
- `profiles/defaults/` holds the default settings applied at login. Values the user has changed are left alone.
