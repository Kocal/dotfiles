# Dotfiles

macOS (Apple Silicon) dotfiles, built on home-manager (standalone, no nix-darwin). Everything is declarative in `nix/`, and nothing needs `sudo` for daily use. Personal and work machines share one base. They diverge on a handful of packages and on the coding agent, selected by a `profile` argument (`perso` / `boulot`) in `flake.nix`. Each config is named after its profile, not the hostname: `homeConfigurations.perso` and `homeConfigurations.boulot`, plus `homeConfigurations.boulot-ext`, which applies the `boulot` profile to a work Mac with another macOS user and leaves Claude Code out. The repo is expected to live at `~/workspace/kocal/dotfiles`.

## Install

Clone the repo:

```shell
mkdir -p ~/workspace/kocal && cd $_
git clone https://github.com/Kocal/dotfiles.git dotfiles && cd dotfiles
git remote set-url origin git@github.com:Kocal/dotfiles.git
```

Install the Xcode command-line tools and Nix. Installing Nix needs admin rights once (on a locked-down work Mac, IT installs it):

```shell
xcode-select --install
curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh
```

Homebrew is required: it installs every package except PHP and the tools home-manager configures. Install it with the official installer, in `/opt/homebrew`; like Nix, that needs admin rights once. On perso, the `cloudflare-warp` cask ships a .pkg, so its install also needs admin rights.

First run. Flakes are not enabled yet, home-manager enables them itself afterwards:

```shell
export NIX_CONFIG="experimental-features = nix-command flakes"
# personal
nix run home-manager/release-26.05 -- switch -b hm-backup --flake "$PWD/nix#perso"
# work
nix run home-manager/release-26.05 -- switch -b hm-backup --flake "$PWD/nix#boulot"
# work, boulot profile with another macOS user
nix run home-manager/release-26.05 -- switch -b hm-backup --flake "$PWD/nix#boulot-ext"
```

All subsequent rebuilds. The profile is baked into `drs` at build time, so the same command works on both machines:

```shell
drs
# equivalent to:
home-manager switch -b hm-backup --flake "$PWD/nix#<profile>"
```

## Layout

```
agents/             shared by Claude Code, OpenCode and Codex: AGENTS.md, commands/, skills/, subagents/
nix/
  flake.nix         flake inputs, one home-manager config per machine (mkHome)
  home.nix          home-manager entrypoint, imports everything below
  nixpkgs.nix       allowed unfree/insecure packages, VS Code marketplace overlay
  home/
    options.nix     dotfiles.dir option (defaults to ~/workspace/kocal/dotfiles)
    nix.nix         enables flakes in ~/.config/nix/nix.conf
    homebrew.nix    Homebrew taps, brews and casks (CLI tools, GUI apps, fonts, Claude Code, Codex)
    git.nix         programs.git: SSH signing via 1Password's op-ssh-sign
    zsh.nix         zsh + Starship, aliases, shell functions
    neovim.nix      programs.neovim: plugins, treesitter, vimrc
    node.nix        fnm (Node version manager), boulot only
    vite-plus.nix   sources Vite+ env from .zshrc (Node and package managers on perso)
    php.nix         PHP 8.2-8.5 (+ 8.1 on perso) + composer + symfony-cli
    docker.nix      ~/.docker/config.json symlinked out-of-store to nix/home/docker/
    agents.nix      MCP servers shared by Claude Code, OpenCode and Codex
    claude.nix      ~/.claude/* symlinked out-of-store to nix/home/claude/ and agents/, perso and boulot (not boulot-ext)
    opencode.nix    OpenCode config, permissions and plugins (files in nix/home/opencode/), perso only
    codex.nix       Codex config, rules, subagents and skills, every machine
```

### Packages

CLI tools are Homebrew formulae, listed in `brews` in `nix/home/homebrew.nix`. `home/zsh.nix` puts Homebrew on PATH ahead of the macOS tools it replaces (`jq`, `make`, `curl`) but behind the Nix profiles, and loads Homebrew's zsh completions.

VS Code is a cask too: `home/vscode.nix` sets `programs.vscode.package = null`, so home-manager only manages its settings and extensions.

GUI apps, the JetBrains Mono Nerd Font, Claude Code and Codex are Homebrew casks, listed in `nix/home/homebrew.nix`. App casks install into `/Applications` and update in place, unlike read-only Nix store copies. Claude Code uses `claude-code@latest`, which gets new releases sooner than the plain `claude-code` cask. Current casks include 1Password, OrbStack, JetBrains Toolbox, Firefox, Rectangle Pro, UTM, VS Code, VLC, and others. OpenCode, Cloudflare WARP, Google Chrome, the Android platform tools, Brave, mGBA, Ankama, YACReader, Notion, Transmission, Ultimaker Cura and Tailscale are personal-only. Claude and Claude Code are installed on perso and boulot, not on boulot-ext.

Each switch generates a Brewfile and runs `brew bundle --no-upgrade`, which installs missing formulae and casks but never upgrades or uninstalls anything. The module writes every fully qualified entry (`tap/name`, i.e. from a third-party tap) with `trusted: true` in the Brewfile, so `brew bundle` trusts it itself. If Homebrew isn't installed in `/opt/homebrew`, the step is skipped with a warning.

### Per-machine packages (perso / boulot)

`flake.nix` builds one config per machine through a `mkHome` helper, each passing a `profile` (`perso` or `boulot`). Almost everything is shared; the profile adds per-machine extras via `lib.optionals`:

- **perso only**: the yt-dlp and upsun-cli brews (with the upsun tap), the OpenCode, Cloudflare WARP, Google Chrome, Android platform tools, Brave, mGBA, Ankama, YACReader, Notion, Transmission, Ultimaker Cura and Tailscale casks (`home/homebrew.nix`), the OpenCode config (`home/opencode.nix`), JDK 21 and 25 (`openjdk@*` brews, wired up in `home/java.nix`), and PHP 8.1 with its EOL `permittedInsecurePackages` entry (`home/php.nix`). Perso also gets Node from Vite+ (`home/vite-plus.nix`) instead of fnm.
- **boulot only**: the awscli and k9s brews, and Node from fnm (`home/node.nix`).
- **perso and boulot, not boulot-ext**: the Claude and Claude Code casks and the Claude Code config (`home/claude.nix`). They follow the `dotfiles.claude.enable` option, which is set from the config name instead of the profile.
- **shared** (both machines): everything else, VLC included.

To scope a package to one machine, wrap it in `lib.optionals (profile == "perso") [ ... ]` in the relevant file.

### Home-manager modules

- **git** (`home/git.nix`): commits and tags signed via 1Password's `op-ssh-sign`. Machine-local overrides (different email, signing key, etc.) go in `~/.gitconfig.local`, included but not managed by Nix. Also installs `worktree-gc`, which removes the `.claude/worktrees/*` worktrees under `~/workspace` whose PR is merged and tree is clean, and asks before removing any other one (`--dry-run` to only list, `--yes` to skip the prompts).
- **zsh** (`home/zsh.nix`): native completion, autosuggestions, syntax highlighting, Starship prompt. Aliases and shell functions are in `nix/home/zsh/functions.zsh`. Sources `~/.zshenv.local` (from the generated `.zshenv`, before `.zshrc`) and `~/.zshrc.local` if they exist. `~/.zshenv` loads Nix itself (`nix-daemon.sh`), because macOS updates overwrite `/etc/zshrc` and drop the Nix installer's hook. `drs` is a shell function that runs `home-manager switch` for the profile baked in at build time, so the same command works on every machine. Two siblings extend that: `dro` ("rebuild outdated") previews what a flake update would change without applying it, and `dru` ("rebuild update") updates the lock and rebuilds in one step.
- **neovim** (`home/neovim.nix`): `programs.neovim` replaces Vim, with `vi`, `vim`, and `vimdiff` pointing to it; same plugins as before via Nix, plus nvim-treesitter with its grammars declared in Nix (no `:TSInstall`), highlighting on for every filetype with a grammar; config still comes from `nix/home/vim/vimrc.vim`.
- **node** (`home/node.nix`): fnm as the version manager, boulot only. Nix installs fnm itself; you still need to run `fnm install --lts` (or a specific version) after first setup.
- **vite-plus** (`home/vite-plus.nix`): perso only. Sources `~/.config/vite-plus/env` from `.zshrc`, so `vp` and its node/npm/pnpm/yarn shims are on PATH. The shims pick the Node version from `.nvmrc`, `.node-version`, `engines.node` or `devEngines.runtime`, and download a missing version on first use. Vite+ itself is installed outside Nix (see Post-install).
- **php** (`home/php.nix`): PHP 8.2-8.5 (plus 8.1 on the personal machine only), each with opcache, xdebug, apcu, blackfire probe, xsl, redis, amqp, and imagick. Default unversioned `php` is 8.4. Versioned binaries (`php8.2` ... `php8.5`, and `php8.1` on perso) are on PATH so the Symfony CLI picks the right one via `.php-version`. PHP 8.1 comes from the `phps` input (EOL, dropped from nixpkgs) and is installed on perso only.
- **claude** (`home/claude.nix`), on perso and boulot but not boulot-ext (`dotfiles.claude.enable`): `~/.claude/settings.json` and `~/.claude/agent-memory/` are out-of-store symlinks into `nix/home/claude/`. `~/.claude/CLAUDE.md`, `~/.claude/agents/`, `~/.claude/commands/` and `~/.claude/skills/` point into the repo's `agents/` (`AGENTS.md`, `subagents/`, `commands/`, `skills/`), which OpenCode reads too. Claude's runtime writes land in the repo, not in a read-only store path.
- **agents** (`home/agents.nix`): the MCP servers used by every agent, defined once. The module also runs a LaunchAgent that sends SIGTERM to the shared debug Chrome Canary (the one the chrome-devtools MCP drives) when macOS announces a logout, restart or shutdown, because a "beforeunload" dialog held by the MCP keeps that Chrome from quitting and aborts restarts and macOS updates. Its log is `~/Library/Logs/chrome-devtools-mcp-quit-on-logout.log`.
- **opencode** (`home/opencode.nix`): see [OpenCode](#opencode).
- **codex** (`home/codex.nix`): see [Codex](#codex).
- **modern-web-guidance** (`home/modern-web-guidance.nix`): the Modern Web Guidance skill is installed by hand into `agents/skills/` with `npx -y modern-web-guidance@latest install -g -a claude-code --copy -y`, and Claude Code and OpenCode both read it from there (the activation prints that command when the skill is missing). It is listed in `dotfiles.agents.unversionedSkills`, so the `.gitignore` generated by `home/claude.nix` keeps it out of git. The module also sets `DISABLE_TELEMETRY=1`, which turns off Claude Code's own telemetry too. On every machine, the activation also looks in `~/.agents/skills/`, where Codex reads skills, and prints the same command with `-a codex`. On boulot-ext it only looks there.
- **rsdoctor-analysis** (`home/rsdoctor-analysis.nix`): the Rsdoctor skill, which analyzes Rspack and Webpack bundles from Rsdoctor data, is set up like modern-web-guidance: installed by hand with `pnpm dlx skills add rstackjs/agent-skills --skill rsdoctor-analysis -g -a claude-code --copy -y` (the activation prints that command when it is missing, with `npx -y` in place of `pnpm dlx` on the boulot profile) and listed in `dotfiles.agents.unversionedSkills` to stay out of git. Without `-a claude-code --copy`, the `skills` CLI installs it in `~/.agents/skills/` instead of the repo.
- **docker** (`home/docker.nix`): `~/.docker/config.json` symlinked out-of-store to `nix/home/docker/config.json`, so `docker login` / `docker context use` writes land in the repo instead of failing against a read-only store path. Sets `credsStore = osxkeychain` (the helper OrbStack ships); this replaced a stray global `ecr-login` default that broke every Docker Hub pull once the Brew-installed helper disappeared in the Nix migration.

### OpenCode

On perso, OpenCode is the `opencode` formula plus the `opencode-desktop` cask. It uses Claude through its built-in Claude Agent provider, which reuses the Claude Code login, so there is no API key. Once per machine, run `/connect` in OpenCode and pick Claude Agent.

`~/.config/opencode/opencode.json` is a real file, merged at every switch. Nix owns these keys: `$schema`, `update` (`disable`), `model` (`claude-agent/opus#xhigh`), `worktree` (OpenCode worktrees go in `<repo>/.claude/worktrees/`), `agents.title`, `agents.general`, `agents.build`, `agents.plan` and `agents.explore`, `instructions`, `plugins` and `permissions`. The old `autoupdate` key is removed from the file. `agents.build` and `agents.plan` repeat `claude-agent/opus#xhigh` because OpenCode drops the `#xhigh` variant from the root `model`. In `mcp`, only `chrome-devtools` and `claude-mem` are overwritten. Any other key you add is kept.

`~/.config/opencode/cli.json` holds the TUI settings and is also a real file, deep-merged at every switch with `nix/home/opencode/cli.json`. Keys from the repo file win (today: `theme`, `diffs`, `session`, `animations`, `prompt`, `tabs`, including `tabs.mode: off`), and keys set elsewhere, for example from the settings dialog (Ctrl+P), are kept.

`~/.config/opencode/AGENTS.md` is the shared `agents/AGENTS.md`. Every `agents/commands/*.md` (today `/review`) is linked into `~/.config/opencode/commands/` at the next switch. Only its `description` frontmatter works in both tools. `/simplify` exists in OpenCode only (`nix/home/opencode/commands/simplify.md`).

OpenCode reads `~/.claude/skills` natively. The skills of the Claude plugins (i-have-adhd, symfony-ux-skills, symfony-contribution-skills, skill-creator) are copied into `~/.config/opencode/skills/`.

Permissions run in auto mode, in the CLI and the desktop app. A leading rule allows everything, then come deny rules generated from Claude's `permissions.deny` (`Bash` becomes `shell`, `Read` stays `read`, `Edit` stays `edit`), plus an `edit` deny on Claude's project memory. A Claude rule that pipes into a command, like `curl * | sh`, also denies that command run alone or with `-s`, because OpenCode checks each command of a pipe separately.

Subagents copied from `agents/subagents/` get the same deny rules after their own allow rules. The built-in agents keep their restrictions: plan and explore cannot edit (plan can still write plan files in `~/.opencode/plan/`), and general cannot ask questions or start subagents.

The `deny-guard` plugin also runs `~/.claude/deny-guard.sh`, so the deny list applies to wrapped commands too (loops, subshells, `&&`, pipes).

Plugins:

- **superpowers**: loaded from the Claude plugin's directory, or from its git repository when that plugin is not installed.
- **claude-mem**: both tools share one database. Each switch sets `CLAUDE_MEM_SESSION_START_INCLUDE_ALL_SOURCES=true`, so each tool sees the other's observations. After a claude-mem update in Claude Code (`claude plugin update claude-mem@thedotmack`), run `opencode-install-claude-mem`.
- **claude-memory**: gives OpenCode sessions Claude Code's per-project `MEMORY.md`, read-only, including under the Claude Agent provider.
- **statusline** (CLI only): replaces the left part of the prompt footer, clickable folder included, with the Claude Code status line. It hides the cost while it is 0, and counts lines from the git diff of the working copy, not from the session's edits.

After an OpenCode upgrade, compare the output of `opencode debug agents` with the per-agent lists in `nix/home/opencode/merge-config.jq`, which copy the plan, general and explore rules of 2.2.3.

A running OpenCode background service keeps the plugins it already loaded. After a switch that changes plugins, quit your OpenCode sessions, or test with `opencode run --standalone`.

### Codex

Every machine gets Codex, from the `codex` cask: next to Claude Code on `perso` and `boulot`, as the only agent on `boulot-ext`. The desktop app comes from the `chatgpt` cask, Homebrew's replacement for the discontinued `codex-app` cask. `home/codex.nix` points Codex at the same `agents/` folder:

- `~/.codex/AGENTS.md` is the shared `agents/AGENTS.md`, and `~/.codex/prompts` is `agents/commands/`, so `/review` becomes `/prompts:review`.
- Each `agents/subagents/*.md` becomes a custom agent in `~/.codex/agents/<name>.toml`, with the Markdown body as its instructions. The Claude-only fields (`tools`, `model`, `memory`) and the agent memory section are dropped.
- `~/.agents/skills/` gets one link per versioned skill of `agents/skills/`, plus the skills of the Claude plugins (chrome-devtools-mcp, i-have-adhd, symfony-ux-skills, symfony-contribution-skills). Those come from flake inputs, so `dru` updates them. A skill added to `agents/skills/` shows up after the next `drs`.
- `~/.codex/rules/dotfiles.rules` forbids the commands of Claude's `permissions.deny`. Codex rules only match literal prefixes, so `curl * | sh` forbids every `sh` command. The `Read` and `Edit` denies have no equivalent.

`~/.codex/config.toml` is a real file, because Codex writes trusted projects and notices into it. Each switch merges in `mcp_servers.chrome-devtools` and `analytics.enabled = false`, and keeps every other key. The merge goes through yq, so it drops any comment in the file.


## Post-install

Steps Nix can't handle declaratively:

**Blackfire**: configure the agent (credentials from your Blackfire account). Nix installs the binary but sets up no service, so start it yourself or add a launchd agent:

```shell
blackfire agent:config
```

**Node**: on perso, install [Vite+](https://viteplus.dev), which provides Node, npm, pnpm and yarn:

```shell
curl -fsSL https://vite.plus | bash
```

On boulot, install at least one version via fnm:

```shell
fnm install --lts
```

**gh**: GitHub's stacked-PR extension isn't in the Nix config; install it by hand through `gh`. nixpkgs ships gh-stack 0.0.4, older than the current release, so installing and upgrading through `gh` is what keeps it current. Docs: https://docs.github.com/en/pull-requests/get-started/stacked-prs-quickstart

```shell
gh extension install github/gh-stack
gh extension upgrade --all      # later, to pick up new releases
```

gh-stack spots a branch that isn't on the remote yet by matching git's English "couldn't find remote ref", which the `LC_ALL=fr_FR.UTF-8` set in `home/zsh.nix` defeats, so `gh stack push` and `gh stack rebase` fail on any unpushed branch. The `gh` wrapper in `home/zsh/functions.zsh` forces `LC_ALL=C` for the `stack` subcommand only; drop it once upstream stops reading localized git output.

**Claude Code plugins** (perso and boulot): the versioned Claude settings declare the plugin marketplaces and enable the plugins, so Claude Code downloads them during the first session after `/login`. If one is missing from `/plugin`, install it by hand with `claude plugin install <plugin>@<marketplace>`.

On perso, the first `drs` runs before any plugin is installed, so OpenCode gets no plugin skills or claude-mem yet. After that first Claude session, run `drs` again, then `opencode-install-claude-mem`:

```shell
# Run /login, then use one session so the plugins download
claude

# Sync the plugin skills into OpenCode
drs

# Set up claude-mem for OpenCode
opencode-install-claude-mem
```

## Maintenance

### Update

Dependencies are pinned in `nix/flake.lock`. Updating bumps a flake input and rebuilds; there is no per-package pin, so a package's version follows whatever input it comes from. Nix still installs PHP (with composer, symfony-cli and Blackfire) and the tools home-manager configures (git, neovim, zsh, starship), from the `nixpkgs` or `phps` inputs. PHP stays on Nix on purpose: on Homebrew it would need three taps plus activation scripts for the Blackfire probe and php.ini.

`dro` previews what an update would do before you commit to it: it updates the lock, builds the would-be home-manager generation without activating it, then diffs it against the current one and prints each package's `current -> next` version, covering the whole closure (libraries included), not just what the modules declare. It needs no `sudo`, and the lock is restored to its original state afterward, so nothing is left changed.

```shell
dro
# preview version changes, applies nothing
```

`dru` skips the preview and updates in one step:

```shell
dru
# equivalent to:
nix flake update --flake "$PWD/nix"
drs
brew upgrade
```

Both use the profile baked in at build time, so they work unchanged on either machine.

Update a single input:

```shell
nix flake update nixpkgs --flake "$PWD/nix"   # bumps everything from nixpkgs: php, git, neovim, ...
# other inputs: home-manager, phps, nix-vscode-extensions
drs
```

Claude Code comes from the `claude-code@latest` cask, so `brew upgrade claude-code@latest` updates it alone.

Homebrew casks are managed by Homebrew, not the lock file. `dru` ends with `brew upgrade`, which skips casks marked `auto_updates` (Firefox, OrbStack, Rectangle Pro, JetBrains Toolbox) because they update themselves. `home/homebrew.nix` re-enables their updaters.

Roll back a bad update:

```shell
home-manager switch --rollback
```

### Garbage collection

Every `drs` creates a new home-manager generation; old generations stay on disk as GC roots and pile up. Concretely, each rebuild that changes PHP leaves stale `php-with-extensions` store paths behind, so the Symfony CLI's local PHP-discovery patch lists the same PHP version several times over.

Free the store by deleting old generations:

```shell
nix-clean   # alias for: nix-collect-garbage -d
```

`-d` deletes ALL old generations of every profile and collects garbage; there's no rollback after that. To keep a rollback window instead, delete only generations older than a few days:

```shell
nix-collect-garbage --delete-older-than 7d
```

Unlike a rebuild, garbage collection needs no flake path: it operates on the Nix store and your profiles, not on your config. It needs no `sudo` because every generation lives in your own profiles under `~/.local/state/nix/profiles`.

### Add a package

Add a CLI tool to `brews` or a GUI app to `casks` in `nix/home/homebrew.nix`, then rebuild. If it comes from a third-party tap, add the tap to `taps` and write the entry with its full `tap/name`, which marks it trusted automatically. To install it on one machine only, wrap it in `lib.optionals (profile == "perso") [ ... ]` (see the perso-only lists in `home/homebrew.nix`, `home/java.nix`, and `home/php.nix`).
