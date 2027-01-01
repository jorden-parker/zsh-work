# zsh-work

Work-focused zsh functions and a fast, worktree-aware terminal statusline loaded cleanly alongside your existing `~/.zshrc` without overriding anything else in it. Every function ships with zsh shell completions (options, `-h`/`--help`, dynamic arguments, and `--` git passthrough).

## Install

```sh
./install
```

Then reload your shell (or open a new terminal):

```zsh
source "${ZDOTDIR:-$HOME}/.zshrc"
```

### How it avoids overriding your config

- `./install` appends a small managed block (`# >>> zsh-work >>>` ... `# <<< zsh-work <<<`) to the end of `${ZDOTDIR:-$HOME}/.zshrc`, leaving every other line, permission, and symlink intact.
- `init.zsh` runs inside an anonymous function with `emulate -L zsh`, so it leaks no variables or shell options.
- `functions/` is **appended** to `fpath` (never replacing or prepending to it), and any function name that already exists as an alias or function in your shell is skipped.
- The terminal statusline only activates in interactive shells when no custom prompt (or prompt framework like Starship, Powerlevel10k, Oh My Posh, or Pure) is already configured, and automatically backs off if a later line in your config sets `PROMPT`/`PS1`.
- Re-running `./install` is idempotent. If you move the repository, running `./install` again updates only the managed block in place.

### Status and uninstall

```sh
./install status
./install uninstall
```

`./install uninstall` removes only the managed block from `${ZDOTDIR:-$HOME}/.zshrc`, restoring everything else unchanged.

## Adding more functions

Drop a new autoloadable zsh function file into `functions/<name>` along with its matching completion file at `functions/_<name>`. New shells pick both up automatically — no need to re-run `./install`.

Guidelines for new functions:

- Start with `emulate -L zsh` so user shell options cannot break the function and function options do not leak out.
- Always use `return`, never `exit` (which would close the interactive shell).
- Keep helper variables `local`.
- Support `-h` / `--help` and provide a matching `functions/_<name>` completion file (`#compdef <name>`).

## Functions

### `work-statusline`

A fast, zero-dependency, pure-zsh terminal statusline designed for engineering workflows and `wt-*` worktrees:

```text
╭─ ~/src/widget-feat-login  ⎇ feat/login +2 !1 ↑2  ◇ wt·3 ────── 2.4s · aws:dev · 11:52
╰─❯
```

Key features:

- **Live & non-blocking**: zero forks outside git repos (~1 ms), single `git --no-optional-locks status --porcelain=v2 --branch --show-stash` inside repos, `mtime+size+inode`-cached multi-file pure-zsh kubeconfig parsing, cached toolchain version detection (skipping slow shims), and an automatic non-blocking background watcher (`zle -F` + `zselect`) that keeps the clock, git status, worktree counts, k8s context, and background jobs current even while the prompt sits idle (without touching `TMOUT` or blocking keystrokes, with adaptive backoff in huge repos).
- **Shell-integration & venv friendly**: preserves terminal shell-integration markers (`%{...%}` / OSC 133/633 from Ghostty, VS Code, Kitty, iTerm2, WezTerm, etc.) and survives Python `venv`/Conda `activate` and `deactivate` without freezing or losing prompt updates, while still stepping aside cleanly if you replace `PROMPT` with a custom prompt or framework.
- **Worktree-aware**: shows linked worktree badges & active worktree counts (`◇ wt·3`, ignoring deleted/prunable entries), bare repository status (`◇ bare · 2 wt`), staged/modified/untracked/conflict counts, stash count, ahead/behind, gone upstream, and in-progress git operations (`REBASE`, `MERGE`, `CHERRY-PICK`, `REVERT`, `BISECT`).
- **Work context & prod safety**: surfaces SSH `user@host`, root/container badges, exit code + signal name (`✗ 130 INT`), command duration (`>= 2s`), background jobs, Python venv/conda, AWS profile, Kubernetes context/namespace, GCP project, and Node/Go/Rust/Terraform toolchains — highlighting `prod`/`prd`/`production`/`live` environments in bold red.
- **Responsive & portable**: auto-fits to `$COLUMNS` down to ultra-narrow panes and reflows live with zero forks or ghost/duplicate wrapped lines on tmux pane splits, zooms, and terminal window/font resizes (`TRAPWINCH`, chaining any pre-existing handler) using display-width-aware truncation and progressive left/right compaction, supports TrueColor, 256-color, 16-color, and `NO_COLOR`, and works cleanly without Nerd Fonts (`unicode` default, plus `nerd` and `ascii`).

```zsh
work-statusline [command] [options]
```

Commands:

- `on [options]` — enable the statusline in the current shell (applies any options given)
- `off` — disable the statusline and restore the previous `PROMPT`/`RPROMPT`
- `status` — show active state, style, theme, segments, and config path (default)
- `set [options]` — update settings live (add `--save` to persist to `${XDG_CONFIG_HOME:-~/.config}/zsh-work/statusline.conf`)
- `preview [options]` — render live previews of all styles and themes in your terminal
- `render [options]` — print a single rendered statusline snapshot
- `reset [--save]` — reset settings to defaults (with `--save`, remove saved config file)
- `config` — display the saved config file path and contents

Options:

- `--style <name>` — `sleek` (default), `pill`, `compact`, `minimal`
- `--theme <name>` — `nord` (default), `tokyo`, `gruvbox`, `mono`
- `--icons <mode>` — `unicode` (default), `nerd`, `ascii`
- `--segments <list>` — comma-separated list or `+/-` tweaks (`identity`, `dir`, `git`, `worktree`, `status`, `duration`, `jobs`, `venv`, `aws`, `k8s`, `gcp`, `lang`, `time`, plus groups `cloud`, `all`)
- `--time <fmt>` — `24h` (default), `12h`, `seconds`, `off`
- `--threshold <sec>` — minimum command duration in seconds to display (default: `2`)
- `--transient` / `--no-transient` — collapse previous prompts to a single `❯` on Enter
- `--refresh <sec|off>` / `--no-refresh` — live background refresh interval in seconds while idle at the prompt (default: `5`; `off`/`0` disables)
- `--save` — persist settings across future shells

Environment variables (optional overrides in `~/.zshrc`):

- `ZSH_WORK_STATUSLINE` — `auto` (default: activate only on stock prompts), `1`/`on` (always activate), or `0`/`off` (disable auto-activation)
- `ZSH_WORK_STATUSLINE_STYLE`, `ZSH_WORK_STATUSLINE_THEME`, `ZSH_WORK_STATUSLINE_ICONS`, `ZSH_WORK_STATUSLINE_SEGMENTS`, `ZSH_WORK_STATUSLINE_TIME`, `ZSH_WORK_STATUSLINE_THRESHOLD`, `ZSH_WORK_STATUSLINE_TRANSIENT`, `ZSH_WORK_STATUSLINE_REFRESH`

Examples:

```zsh
work-statusline preview
work-statusline set --style pill --theme tokyo --save
work-statusline set --icons nerd --transient --save
work-statusline set --segments -time,-k8s --save
work-statusline off
```

### `gh-bare-clone`

Creates a bare clone of a GitHub repository and configures `remote.origin.fetch` to `+refs/heads/*:refs/remotes/origin/*` (then fetches `origin`), so remote-tracking branches (`origin/*`) stay up to date for `git fetch` and `git worktree` workflows.

```zsh
gh-bare-clone [options] <owner/repo | github-url> [directory] [-- <git-clone-args>...]
```

Options:

- `--ssh` — clone via SSH (`git@<host>:owner/repo.git`)
- `--https` — clone via HTTPS (`https://<host>/owner/repo.git`)
- `--host <hostname>` — GitHub host for `owner/repo` shorthand (defaults to `$GH_HOST` or `github.com`)
- `-h`, `--help` — show usage

When given `owner/repo` without `--ssh` or `--https`, it checks `gh config get git_protocol` (if `gh` is installed) and falls back to `https`.

Examples:

```zsh
gh-bare-clone owner/repo
gh-bare-clone owner/repo custom-dir.git
gh-bare-clone --ssh owner/repo
gh-bare-clone --host github.company.com org/service
gh-bare-clone https://github.com/owner/repo
gh-bare-clone owner/repo -- --filter=blob:none
```

### Worktree management (`wt-*`)

All `wt-*` functions work inside a bare clone created by `gh-bare-clone`, inside any linked worktree, inside a `.bare` layout, inside a standard non-bare repository, or from outside a repository by passing `-C <path>` / `--repo <path>`.

Built-in safety guards across all mutating commands:

- Every mutating command (`wt-add`, `wt-bootstrap`, `wt-carry`, `wt-remove`, `wt-move`, `wt-prune`, `wt-sync`) supports `-n` / `--dry-run` with zero repository or filesystem mutations.
- Refuses to create or move worktrees inside the bare git directory, overwrite existing paths, or remove/move the bare repository, main worktree, or default branch worktree.
- Protects uncommitted changes, locked worktrees, and worktrees with an in-progress git operation (rebase, merge, cherry-pick, revert, or bisect).
- `wt-prune --gone` skips branches with commits not reachable from `--base` (or default branch) unless `--force-unmerged` is explicitly passed, and skips the current worktree unless `--include-current` is passed.
- Branch resets (`wt-add -B`) and deletions (`-d`/`-D`) print the previous commit SHA so recovery is immediate.

Default worktree paths when `[path]` is omitted:

- For `<repo>.git` bare clones (the `gh-bare-clone` default) or standard repos: `<parent>/<repo>-<sanitized-branch>` (e.g., `widget.git` -> `widget-main`, `widget-feat-login`)
- For `.bare` (or bare `.git`) container layouts: `<parent>/<sanitized-branch>` (e.g., `widget/.bare` -> `widget/main`)

Typical workflow:

```zsh
gh-bare-clone owner/widget
wt-add --repo widget.git main        # creates ./widget-main and enters it
wt-add -b feat/login                 # creates ./widget-feat-login from origin/main and enters it
wt-list --status                     # inspect worktrees, dirty/busy state, and ahead/behind counts
wt-cd main                           # switch back to widget-main
wt-sync --ff                         # fetch & prune origin and fast-forward clean behind worktrees
wt-prune --fetch --gone -d           # clean up merged worktrees whose remote branches were deleted
```

#### `wt-add`

Create a git worktree for an existing local branch, a remote-tracking branch, a new branch (`-b`/`-B`), or a detached HEAD (`--detach`). Automatically wires up `origin/<branch>` upstream tracking on bare-cloned branches, runs `wt-bootstrap` to copy local-config files and install dependencies (exiting 0 with a warning if bootstrap fails), and enters the new worktree unless `--no-cd` is given.

```zsh
wt-add [options] <branch> [path] [-- <git-worktree-add-args>...]
wt-add [options] --detach [commit-ish] [path] [-- <git-worktree-add-args>...]
```

Options:

- `-b`, `--new` — create a new branch `<branch>` from `--base` (or the default branch)
- `-B`, `--force-new` — create or reset `<branch>` from `--base` (or the default branch)
- `--base <ref>` — start point for `-b`/`-B` (defaults to `origin/HEAD` or `HEAD`)
- `--detach` — create a detached HEAD worktree
- `--fetch` — fetch and prune `origin` before adding the worktree
- `--track` / `--no-track` — control upstream tracking configuration
- `--no-cd` — stay in the current directory instead of entering the new worktree
- `--no-bootstrap` — skip running `wt-bootstrap` after creating the worktree
- `--no-install` — pass `--no-install` to `wt-bootstrap` (copy local-config files, skip dependency install)
- `-n`, `--dry-run` — preview the target path and action without making changes
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-bootstrap`

Copy gitignored local-config files (`.env`, `.env.*`, `.envrc`, `*.local`, `*.local.*`, `.npmrc`, `.yarnrc*`, `.pnpmrc`, `.dev.vars*`, `.claude/`, etc.) from the default branch's worktree (or `--from <worktree>`) into `[target]` (defaults to the current worktree), and optionally install dependencies (`bun`, `pnpm`, `yarn`, `npm`, `uv`, `poetry`, `bundle`). Existing files in the target are preserved unless `-f`/`--force` is given, and git-tracked files are never overwritten.

```zsh
wt-bootstrap [options] [target]
```

Options:

- `--from <worktree>` — source worktree to copy local-config files from (default: default branch worktree)
- `-n`, `--dry-run` — preview files to copy/link and install/post commands without modifying disk
- `--no-install` — skip automatic dependency installation and `@install` commands
- `-f`, `--force` — overwrite existing destination files/symlinks in target
- `--init-config` — create a commented repo-local manifest template at `<git-common-dir>/info/wt-bootstrap` (non-destructive)
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

Repo-local configuration in `<git-common-dir>/info/` (e.g. `.bare/info/` or `<repo>.git/info/`):

- `<git-common-dir>/info/exclude` — Git's native untracked ignore list shared across all worktrees (ignored local-config files here are automatically discovered by `wt-bootstrap` without modifying tracked `.gitignore`).
- `<git-common-dir>/info/wt-bootstrap` — untracked per-repo manifest shared across all worktrees supporting extra copy paths/globs, `!exclude` patterns, `@from <worktree>`, `@link <relpath>` (symlink instead of copy), `@install off|<cmd>`, and `@post <cmd>`.

#### `wt-carry`

Move only the listed uncommitted changes (staged, unstaged, and untracked) from `<source>` to `<dest>` using `git stash push -u -- <paths...>` in `<source>` and `git stash pop` in `<dest>`. Requires `--` and at least one path; on conflict in `<dest>`, preserves `stash@{0}` and exits `1`.

```zsh
wt-carry [options] <source> <dest> -- <paths...>
```

Options:

- `-n`, `--dry-run` — preview matching changes and stash commands without modifying worktrees or stashes
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-cd`

Switch (`cd`) to an existing worktree matched by path, branch name, or directory name. With no target, jumps to the root of the current worktree (when in a subdirectory) or to the default branch's worktree.

```zsh
wt-cd [options] [target]
```

Options:

- `-r`, `--root` — switch to the bare repository (or main worktree root for non-bare repos)
- `-p`, `--print` — print the resolved path instead of changing directory
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-list`

List all worktrees of the repository, marking the active worktree with `*`.

```zsh
wt-list [options]
```

Options:

- `-s`, `--status` — include clean/dirty state, in-progress git operations, and upstream ahead/behind or `gone` status
- `--paths` — print only worktree paths (excludes bare repository unless `--include-bare`)
- `--include-bare` — include the bare repository entry with `--paths`
- `--porcelain` — output raw `git worktree list --porcelain`
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-remove`

Safely remove one or more linked worktrees by path, branch name, or directory name (or `--current`). If your shell is inside a worktree being removed, switches back to the repository root first.

```zsh
wt-remove [options] <target>... [-- <git-worktree-remove-args>...]
wt-remove [options] --current [-- <git-worktree-remove-args>...]
```

Options:

- `--current` — remove the linked worktree containing the current directory
- `-f`, `--force` — force removal of dirty/busy worktrees (repeat to force locked worktrees)
- `-d`, `--delete-branch` — also delete the worktree's local branch (`git branch -d`)
- `-D`, `--force-delete-branch` — also force-delete the worktree's local branch (`git branch -D`)
- `-n`, `--dry-run` — preview what would be removed without making changes
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-move`

Move a linked worktree (matched by path, branch name, or directory name) to a new path. If your shell is inside the moved worktree, updates `$PWD` to the matching path in the new location.

```zsh
wt-move [options] <target> <new-path> [-- <git-worktree-move-args>...]
```

Options:

- `-f`, `--force` — move even if locked or an operation is in progress (repeat to force)
- `-n`, `--dry-run` — preview without making changes
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-prune`

Prune stale worktree metadata (`git worktree prune`), and optionally remove clean linked worktrees whose upstream branch is gone on the remote (`--gone`) or merged into `--base` (`--merged`). Dirty, locked, busy, and current worktrees are skipped by default, and `--gone` skips unmerged branches unless `--force-unmerged` is passed.

```zsh
wt-prune [options] [-- <git-worktree-prune-args>...]
```

Options:

- `--fetch` — fetch and prune `origin` before checking worktrees
- `--gone` — remove clean linked worktrees whose upstream tracking branch is `[gone]`
- `--merged` — remove clean linked worktrees merged into `--base` (or default branch)
- `--base <ref>` — base ref for merge/reachability checks (defaults to `origin/HEAD` or default branch)
- `--force-unmerged` — allow `--gone` to remove branches with commits not in `--base` (e.g., squash-merged PRs)
- `--include-current` — allow removing the linked worktree containing the current directory
- `-d`, `--delete-branch` — delete local branches of removed worktrees (`git branch -d`)
- `-D`, `--force-delete-branch` — force-delete local branches of removed worktrees (`git branch -D`)
- `-n`, `--dry-run` — preview without making changes (no ref or worktree mutations)
- `-v`, `--verbose` — show verbose prune output
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-sync`

Fetch and prune remote-tracking refs (automatically configuring `remote.<name>.fetch` on bare repositories when missing, consistent with `gh-bare-clone`), and optionally fast-forward clean, unlocked, non-busy worktrees that are strictly behind their upstream.

```zsh
wt-sync [options] [-- <git-fetch-args>...]
```

Options:

- `--remote <name>` — remote to fetch (default: `origin`)
- `--all` — fetch and prune all configured remotes
- `--no-prune` — do not prune deleted remote-tracking branches
- `--ff` — fast-forward clean worktrees strictly behind their upstream
- `-n`, `--dry-run` — preview fetch and fast-forward actions without modifying refs or worktrees
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

## Tests

```sh
./test
```

Runs installer, loader, non-override, offline end-to-end `gh-bare-clone`, `wt-*`, and `work-statusline` tests (including live `zpty` prompt and real zsh Tab-completion tests for every function) in throwaway temporary directories.
