# Dotfiles

[![License](https://img.shields.io/github/license/muhlba91/dotfiles?style=for-the-badge)](LICENSE.md)
[![Verify](https://img.shields.io/github/actions/workflow/status/muhlba91/dotfiles/verify.yml?style=for-the-badge)](https://github.com/muhlba91/dotfiles/actions/workflows/verify.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/muhlba91/dotfiles/badge?style=for-the-badge)](https://scorecard.dev/viewer/?uri=github.com/muhlba91/dotfiles)

This repository contains the macOS (Apple Silicon) configuration, managed with [chezmoi](https://www.chezmoi.io): shell, git, GPG/SSH, editors, terminal, [Homebrew](https://brew.sh) packages and VS Code extensions.

On Linux (the dev VMs) it applies the shell, git, tmux, vim, mise and npm configuration, the personal-workflows configuration, the Claude Code settings, the Antigravity CLI MCP servers and permissions, the agent instructions, the AWS profile and the fnox lease script; the host's own configuration provides its identity (git signing, SSH, the global fnox config, Vault).

---

## Requirements

- macOS on Apple Silicon
- Homebrew
- chezmoi
- [mise](https://mise.jdx.dev)

## Bootstrap

On a fresh machine, follow [`docs/RESTORE.md`](docs/RESTORE.md). The core step is:

```bash
chezmoi init --apply muhlba91/dotfiles
```

This clones the repository (over https, no credentials needed) into chezmoi's default source directory, applies all files and runs the setup scripts. To clone it somewhere else, add `--source <directory>`; the location is remembered in chezmoi's configuration.

## Structure

[`.chezmoiroot`](.chezmoiroot) points chezmoi to [`home/`](home/); everything outside of it is repository tooling.

- `home/`: the files that are applied to `$HOME`, named by chezmoi's [source state conventions](https://www.chezmoi.io/reference/source-state-attributes/) (`dot_zshrc` becomes `~/.zshrc`).
- [`home/.chezmoi.toml.tmpl`](home/.chezmoi.toml.tmpl): remembers the repository's location as chezmoi's source directory.
- [`home/.chezmoiignore`](home/.chezmoiignore): paths that must never be picked up (credentials, caches, agent sockets), and the macOS-only files on Linux.
- [`home/.chezmoiexternal.toml`](home/.chezmoiexternal.toml): pinned archives of oh-my-zsh, its theme and plugins, and vim-airline.
- [`home/.chezmoidata/packages.yaml`](home/.chezmoidata/packages.yaml): Homebrew taps, formulae, casks and VS Code extensions.
- [`home/.chezmoiscripts/`](home/.chezmoiscripts/): the setup scripts (see [Scripts](#scripts)).
- [`home/dot_claude/`](home/dot_claude/), [`home/dot_gemini/`](home/dot_gemini/): the settings of the coding agents (see [Claude Code](#claude-code) and [Antigravity CLI](#antigravity-cli)).
- [`docs/`](docs/): the restore runbook.
- [`.github/`](.github/): workflows and the scripts they run; see [Continuous Integration and Automations](#continuous-integration-and-automations).

## Scripts

The scripts in `home/.chezmoiscripts/darwin/` run during `chezmoi apply` on macOS:

- `run_onchange_before_10-brew-bundle.sh.tmpl`: installs the Homebrew taps, formulae and casks in `packages.yaml` via `brew bundle`; re-runs when the lists change.
- `run_onchange_after_20-vscode-extensions.sh.tmpl`: installs the VS Code (Insiders) extensions; re-runs when the list changes.
- `run_onchange_after_25-rust.sh.tmpl`: sets up the stable Rust toolchain via `rustup`.
- `run_once_after_30-defaults.sh`: writes the macOS defaults and restarts Dock and Finder.

On macOS and Linux, `run_after_40-claude-plugins.sh` installs the Claude Code plugin (see [Claude Code](#claude-code)).

## Daily Usage

Apps rewrite some managed files themselves (VS Code and Claude Code `settings.json`). Always check before applying; on a dev VM the daily apply overwrites local edits of the Claude Code `settings.json`:

```bash
chezmoi diff
```

Keep a change made on the machine. `re-add` skips templates, so copy a change of the Claude Code `settings.json` into `home/dot_claude/settings.json.tmpl` by hand:

```bash
chezmoi re-add
```

Edit a file in the repository, then apply it:

```bash
chezmoi edit ~/.zshrc
chezmoi apply
```

Start managing a new file:

```bash
chezmoi add ~/.some-config
```

**Attention**: `chezmoi add` only warns about a file that looks like it contains a secret and still adds it; use `--secrets error` to refuse it. If a file only contains a public identifier, review it and use `--secrets ignore` (this is the case for `~/.config/git/gpg-signing`, the GPG key fingerprint).

### Packages

Add a package in `home/.chezmoidata/packages.yaml`, then run `chezmoi apply`: the matching install script runs again because its rendered content changed. Removing an entry does not uninstall it; run `brew uninstall <name>` or `code-insiders --uninstall-extension <id>` as well.

### External Dependencies

The archives in `home/.chezmoiexternal.toml` are pinned to a tag or a commit and are updated by [Renovate](https://docs.renovatebot.com). The pinned archives contain no `.git`, so oh-my-zsh's own update mechanism is disabled.

## Claude Code

`home/dot_claude/settings.json.tmpl` holds the preferences and registers the marketplace of [muhlba91/mcp-servers](https://github.com/muhlba91/mcp-servers) with `autoUpdate`, so the MCP servers load on macOS and Linux without writing to `~/.claude.json`. The Go language server plugin is enabled on macOS only. Claude Code registers a declared marketplace only in a running session and never installs its plugins, so `home/.chezmoiscripts/run_after_40-claude-plugins.sh` installs the plugin on every apply until it is present, on macOS and Linux. On a fresh machine `claude plugin marketplace add` rewrites the marketplace entry without `autoUpdate`; the next apply restores it. Servers are added in that repository; for `agy`, see [Antigravity CLI](#antigravity-cli).

`home/.chezmoitemplates/agent-instructions.tmpl` holds the global agent instructions, rendered to `~/.claude/CLAUDE.md` and to `~/.gemini/GEMINI.md` for `agy` and the Gemini CLI. Its `style-write` line needs the skills of [muhlba91/style-guide](https://github.com/muhlba91/style-guide).

## Antigravity CLI

`agy` (the `antigravity-cli` cask) keeps its configuration in `~/.gemini`, shared with the Gemini CLI. `home/dot_gemini/config/mcp_config.json` is managed as a whole. `agy` rewrites `antigravity-cli/settings.json` and adds trusted folders to it, so `modify_private_settings.json` only merges in `colorScheme`, `toolPermission` (`proceed-in-sandbox`) and the rules that allow the `ops-read`, `dev-read` and `home-read` tools without asking; `dev-write` and `home-write` still ask. The Gemini CLI's `settings.json` is not managed either, because `agy` does not read it. Accounts, installation IDs, trusted folders, conversations and logs are ignored in `home/.chezmoiignore`, as is `~/.agents/skills`, which links to the skill repositories.

**Attention**: the MCP servers are defined in two places. `agy` has no plugin marketplace like Claude Code, so `mcp_config.json` is a manual copy of `servers.json` in the `mcp-servers` repository. When you add or change a server there, make the same change in `mcp_config.json`: add it under `mcpServers` with its URL as the last argument of `mcp-remote`. The copy stays manual while there are only a few servers. For a new server, also add its permission to `home/dot_claude/settings.json.tmpl` and, if it is read-only, to `modify_private_settings.json`.

`agy` cannot sign in to the gateway's toolset URLs itself: LiteLLM advertises its origin as the OAuth `resource`, and `agy` expects the server URL. Each server therefore runs through [`mcp-remote`](https://github.com/punkpeye/mcp-remote), which opens the login in the browser and keeps the tokens in `~/.mcp-auth`.

## Secrets

This repository is public, so no secrets are stored in it.

- Environment secrets live in `~/.config/zsh/secrets.zsh`, which is sourced by `.zshrc` and is not managed.
- AWS access uses IAM Identity Center, not keys: `~/.aws/config` is managed (the SSO session and the `ci-assume` profile; it holds an account ID and no secrets), while `~/.aws/credentials`, the SSO cache and the CLI cache are ignored. The fnox lease `~/.config/fnox/aws-lease.sh` assumes a repository's CI role with that session; sign in with `aws sso login --profile ci-assume`.
- Keys, tokens and cloud credentials are never added; `home/.chezmoiignore`, [`.gitignore`](.gitignore) and the `forbid secret-like files` hook guard against it.
- [gitleaks](https://github.com/gitleaks/gitleaks) scans every commit; its configuration is in [`.gitleaks.toml`](.gitleaks.toml).

On a dev VM, sign in with the device code flow:

```bash
aws sso login --use-device-code --profile ci-assume
```

## Continuous Integration and Automations

- GitHub Actions: `verify.yml` (commit messages, secrets, YAML, shell scripts, workflows, Markdown), `chezmoi.yml` (applies the repository to a throwaway home directory and checks the result), `brewfile.yml` (checks that every package exists), `macos-apply.yml` (monthly apply on a macOS runner, without the Homebrew bundle), plus dependency review and OpenSSF Scorecard
- Renovate Bot: updates the pinned archives, GitHub Actions, mise tools, pre-commit hooks and `mcp-remote`

## Development

This README has Bootstrap, Structure, Scripts and Daily Usage sections instead of the infrastructure skeleton's middle, because the repository configures a machine.

Tool versions (actionlint, rumdl, shellcheck) are managed with mise: run `mise trust` and `mise install` once, then use `pre-commit run --all-files`.

[pre-commit](https://pre-commit.com) runs the checks locally (commit message format, whitespace, secret detection, syntax checks):

```bash
pre-commit install --install-hooks -t pre-commit -t commit-msg
pre-commit run --all-files
```

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org), configured in `.conform.yaml`.
