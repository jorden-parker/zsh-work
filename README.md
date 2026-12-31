# zsh-work

Work-focused zsh functions loaded cleanly alongside your existing `~/.zshrc` without overriding anything else in it. Every function ships with zsh shell completions (options, `-h`/`--help`, dynamic arguments, and `--` git passthrough).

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

Default worktree paths when `[path]` is omitted:

- For `<repo>.git` bare clones (the `gh-bare-clone` default) or standard repos: `<parent>/<repo>-<sanitized-branch>` (e.g., `widget.git` -> `widget-main`, `widget-feat-login`)
- For `.bare` (or bare `.git`) container layouts: `<parent>/<sanitized-branch>` (e.g., `widget/.bare` -> `widget/main`)

Typical workflow:

```zsh
gh-bare-clone owner/widget
wt-add --repo widget.git main        # creates ./widget-main and enters it
wt-add -b feat/login                 # creates ./widget-feat-login from origin/main and enters it
wt-list --status                     # inspect worktrees, dirty state, and ahead/behind counts
wt-cd main                           # switch back to widget-main
wt-sync --ff                         # fetch & prune origin and fast-forward clean behind worktrees
wt-prune --fetch --gone -D           # clean up worktrees whose remote branches were deleted
```

#### `wt-add`

Create a git worktree for an existing local branch, a remote-tracking branch, a new branch (`-b`/`-B`), or a detached HEAD (`--detach`). Automatically wires up `origin/<branch>` upstream tracking on bare-cloned branches and enters the new worktree unless `--no-cd` is given.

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

- `-s`, `--status` — include clean/dirty state and upstream ahead/behind or `gone` status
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
- `-f`, `--force` — force removal of dirty worktrees (repeat to force locked worktrees)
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

- `-f`, `--force` — move even if locked (repeat to force)
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-prune`

Prune stale worktree metadata (`git worktree prune`), and optionally remove clean linked worktrees whose upstream branch is gone on the remote (`--gone`) or merged into `--base` (`--merged`). Dirty and locked worktrees are never auto-removed.

```zsh
wt-prune [options] [-- <git-worktree-prune-args>...]
```

Options:

- `--fetch` — fetch and prune `origin` before checking worktrees
- `--gone` — remove clean linked worktrees whose upstream tracking branch is `[gone]`
- `--merged` — remove clean linked worktrees merged into `--base` (or default branch)
- `--base <ref>` — base ref for `--merged` checks (defaults to `origin/HEAD` or default branch)
- `-d`, `--delete-branch` — delete local branches of removed worktrees (`git branch -d`)
- `-D`, `--force-delete-branch` — force-delete local branches of removed worktrees (`git branch -D`)
- `-n`, `--dry-run` — preview without making changes
- `-v`, `--verbose` — show verbose prune output
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

#### `wt-sync`

Fetch and prune remote-tracking refs (automatically configuring `remote.<name>.fetch` on bare repositories when missing, consistent with `gh-bare-clone`), and optionally fast-forward clean worktrees that are strictly behind their upstream.

```zsh
wt-sync [options] [-- <git-fetch-args>...]
```

Options:

- `--remote <name>` — remote to fetch (default: `origin`)
- `--all` — fetch and prune all configured remotes
- `--no-prune` — do not prune deleted remote-tracking branches
- `--ff` — fast-forward clean worktrees strictly behind their upstream
- `-C`, `--repo <path>` — run against the repository at `<path>`
- `-h`, `--help` — show usage

## Tests

```sh
./test
```

Runs installer, loader, non-override, offline end-to-end `gh-bare-clone` and `wt-*` workflow tests, and real zsh Tab-completion tests for every function in throwaway temporary directories.
