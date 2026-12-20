# Restore

How to rebuild a machine from this repository. The steps are in order; the repository is public, so the steps up to the GPG setup need no credentials.

## 1. Installing the Command Line Tools

Install git and the compilers [Homebrew](https://brew.sh) needs:

```bash
xcode-select --install
```

## 2. Installing Homebrew and Applying chezmoi

Install Homebrew, put it on the `PATH` for this shell, then install [chezmoi](https://www.chezmoi.io):

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install chezmoi
```

Clone and apply the repository (to use a different location than chezmoi's default, add `--source <directory>`):

```bash
chezmoi init --apply muhlba91/dotfiles
```

The apply does the following:

- writes all dotfiles and configuration into `$HOME`
- extracts oh-my-zsh, powerlevel10k, the zsh plugins and vim-airline
- installs all Homebrew taps, formulae and casks (`brew bundle`) and fixes the permissions of the zsh completion directories
- installs the VS Code (Insiders) extensions
- installs the stable Rust toolchain
- installs the Claude Code plugin of the MCP servers
- writes the macOS defaults and restarts Dock and Finder

If a step fails, fix the cause and run `chezmoi apply` again; the `run_once` and `run_onchange` scripts only run again when they failed or their input changed; the Claude Code plugin script runs on every apply.

**Attention**: if `~/.oh-my-zsh` or `~/.vim/pack/plugins/start/vim-airline` already exist as git clones (an existing machine, not a fresh one), move them away before the first apply.

## 3. Linking Java

Homebrew's `openjdk` is not visible to macOS tools until it is linked. This needs `sudo` and is not part of the apply:

```bash
sudo ln -sfn /opt/homebrew/opt/openjdk/libexec/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk.jdk
```

The VS Code Java extension expects it there.

## 4. Setting Up GPG and YubiKey

1. Import the public key, for example from a keyserver or a backup.

1. Open a new terminal, so that `.zshrc` defines `yk-learn` and points SSH to gpg-agent.

1. Insert the YubiKey and let GnuPG learn the card:

   ```bash
   gpg --card-status
   yk-learn
   ```

1. Verify signing and SSH authentication through the agent; the first command prints a signed message and the second lists the YubiKey's public key:

   ```bash
   echo test | gpg --clearsign
   ssh-add -L
   ```

The configuration (`gpg.conf`, `gpg-agent.conf`, `scdaemon.conf`, SSH config) is already in place from step 2. Key material is never stored in this repository.

## 5. Restoring the Secrets

Recreate `~/.config/zsh/secrets.zsh` (mode `600`) from the password manager. It is sourced by `.zshrc` and deliberately not managed.

## 6. Signing In

Sign in to the command line tools:

```bash
gh auth login
aws sso login --profile ci-assume
gcloud auth login
```

Restore the Kubernetes configuration for `kubectl` and `talosctl`. Then sign in to the applications: Raycast (import its export file), the cloud drive applications and Claude. Start `agy` and sign in to the MCP gateway in the browser tabs that it opens.

## 7. Restoring Optional Files

Restore `~/gpg/` from the backup if it is needed.

## 8. Installing the Tools

Install the default Node.js and Python versions in a new terminal:

```bash
mise install
```

## 9. Linking the Agent Skills

The global agent instructions need the `style-write` skill. Clone [style-guide](https://github.com/muhlba91/style-guide) and [personal-workflows](https://github.com/muhlba91/personal-workflows), then link their skills into `~/.claude/skills` and `~/.agents/skills`:

```bash
gh repo clone muhlba91/style-guide ~/Projects/style-guide
gh repo clone muhlba91/personal-workflows ~/Projects/personal-workflows
make -C ~/Projects/style-guide install
make -C ~/Projects/personal-workflows install DOMAINS="common finance engineering"
```

The links point into the checkouts; run `make install` again after moving one.

## 10. Verifying the Result

List the differences from the repository and check the chezmoi setup:

```bash
chezmoi status
chezmoi doctor
```

Open a new terminal: the prompt should load without errors, and `brew doctor` should report that the system is ready to brew.
