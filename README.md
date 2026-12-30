# zsh-work

Work-focused zsh functions loaded cleanly alongside your existing `~/.zshrc` without overriding anything else in it.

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

Drop a new autoloadable zsh function file into `functions/<name>` (and optionally a completion file at `functions/_<name>`). New shells pick it up automatically — no need to re-run `./install`.

Guidelines for new functions:

- Start with `emulate -L zsh` so user shell options cannot break the function and function options do not leak out.
- Always use `return`, never `exit` (which would close the interactive shell).
- Keep helper variables `local`.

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

## Tests

```sh
./test
```

Runs installer, loader, non-override, and offline end-to-end `gh-bare-clone` tests in throwaway temporary directories.
