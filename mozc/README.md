# Mozc user data migration

`~/.config/mozc/` contains the user dictionary, learning history, and an
encryption key. **Never commit this directory** — copy it manually.

## On the old machine

```sh
ibus exit
tar czf ~/mozc-backup.tgz -C ~/.config mozc
```

Transfer `~/mozc-backup.tgz` to the new machine (scp / USB / etc.).

## On the new machine

Run `install.sh` first so `ibus-mozc` is installed and Mozc has created
`~/.config/mozc/`. Then:

```sh
ibus exit
rm -rf ~/.config/mozc
tar xzf ~/mozc-backup.tgz -C ~/.config
ibus-daemon -drx
```

Verify with `/usr/lib/mozc/mozc_tool --mode=dictionary_tool`.
