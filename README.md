# CachyOS Weekly Update

[![Discord](https://img.shields.io/discord/754001738184392704?logo=discord&label=Discord)](https://characterdictionary.tokyo/discord)

A small Bash wrapper for CachyOS' `cachyos-update` that only runs the updater when the last successful run was at least 7 days ago.

This does not disable or replace `cachyos-update`; it is a safer command to use when you want to avoid accidentally updating too often.

## Install

Because this repository is private by default, install from an authenticated clone:

```bash
gh repo clone bee-san/cachyos-weekly-update /tmp/cachyos-weekly-update
mkdir -p ~/.local/bin
install -m 755 /tmp/cachyos-weekly-update/cachyos-weekly-update.sh ~/.local/bin/cachyos-weekly-update
```

If you make the repository public later, you can install directly from the raw file:

```bash
mkdir -p ~/.local/bin
curl -fsSL https://raw.githubusercontent.com/bee-san/cachyos-weekly-update/main/cachyos-weekly-update.sh \
  -o ~/.local/bin/cachyos-weekly-update
chmod +x ~/.local/bin/cachyos-weekly-update
```

Make sure `~/.local/bin` is on your `PATH`, then run:

```bash
cachyos-weekly-update
```

Optional shell alias:

```bash
alias update='cachyos-weekly-update'
```

## Usage

```bash
cachyos-weekly-update                  # update if the 7-day cooldown is over
cachyos-weekly-update --status         # show last run and remaining cooldown
cachyos-weekly-update --force          # update anyway
cachyos-weekly-update --reset          # forget the last successful update time
cachyos-weekly-update --dry-run        # test behavior without updating
cachyos-weekly-update -- --noconfirm   # pass args through to cachyos-update
```

## How it works

- Stores the timestamp of the last successful update in `${XDG_STATE_HOME:-$HOME/.local/state}/cachyos-weekly-update/last-success`.
- Only updates that exit successfully refresh the timestamp.
- Failed updates leave the previous timestamp unchanged so you can retry.
- `--force` bypasses the cooldown for one run.
- `--reset` deletes the saved timestamp.

## Requirements

- Bash
- CachyOS with `cachyos-update` available in `PATH`
