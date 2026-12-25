# dotfiles

Personal dotfiles managed with [chezmoi](https://chezmoi.io).

## Bootstrap a new Mac

Run this single command on a fresh machine. It installs chezmoi, pulls this repo, and applies everything:

```sh
sh -c "$(curl -fsLS get.chezmoi.io)" -- init --apply johnfernkas
```

Before `init --apply`, copy the age identity to `~/.config/chezmoi/key.txt` (it is not in the repo). Without it, the encrypted files (`~/.ssh/config`, the triage skill) can't be decrypted and the apply stops.

You'll be prompted for a few values (name, email, computer name, machine profile, Ruby version). Then the scripts run:

1. **Prerequisites** (`run_once_before_01`) — Homebrew and oh-my-zsh, before any dotfile is written
2. **Packages** (`run_onchange_brew-packages`) — `brew bundle`; re-runs whenever the Brewfile changes
3. **Xcode** (`run_once_after_02`) — first-launch setup once Xcode is installed
4. **Dock** and **macOS defaults** — Dock layout, Finder, screenshot and keyboard preferences
5. **qmd** (`run_onchange_after_04`) — the qmd launcher under bun

> **Before running:** Sign into the Mac App Store. Xcode (~12 GB) is installed via `mas` and requires an active App Store session.

**If Xcode was skipped** (not signed in), install it from the App Store and run `run_once_after_02_xcode-setup.sh` by hand. chezmoi runs a `run_once` script only once, so another `chezmoi apply` won't retry it.

## Keeping in sync

```sh
chezmoi update
```

## Adding a new app

Edit the `dot_Brewfile` and run `chezmoi apply`. The package script re-runs automatically whenever the Brewfile changes.

## Useful commands

```sh
chezmoi edit ~/.zshrc       # edit a managed file in your $EDITOR
chezmoi diff                # preview what would change before applying
chezmoi apply               # apply changes to the home directory
chezmoi update              # pull latest from GitHub and apply
chezmoi cd                  # jump to the chezmoi source directory
```

## What's managed

| File | Destination |
|---|---|
| `dot_gitconfig.tmpl` | `~/.gitconfig` |
| `dot_zshrc.tmpl` | `~/.zshrc` |
| `dot_Brewfile` | `~/.Brewfile` |
| `dot_ruby-version.tmpl` | `~/.ruby-version` |
