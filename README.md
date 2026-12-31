# germsvel's Homebrew tap

## rex-reviewer

[rex-reviewer](https://github.com/germsvel/rex-reviewer) is a native Git diff reviewer for [Rex](https://www.superlogical.com/rex). Install Rex and Git first. Run these commands on the machine running the Rex server:

```sh
brew install germsvel/tap/rex-reviewer
rex-reviewer install
```

Homebrew installs the Lua files and a small helper. The helper links the module into `${XDG_CONFIG_HOME:-$HOME/.config}/rex/` and prints the following setup line. Add it to `init.lua` in that directory **only if you haven't already configured the reviewer**:

```lua
require("rex_reviewer").setup { key = "ctrl+shift+r" }
```

```sh
rex config check && rex config reload
```

Press **Ctrl+Shift+R** in a Rex terminal inside a Git worktree, or run `rex do open_review`.

### Already installed from source?

The helper will not replace another link, directory or file. Inspect the existing installation first:

```sh
ls -ld "${XDG_CONFIG_HOME:-$HOME/.config}/rex/rex_reviewer"
```

You can keep using your development checkout. To switch, move the existing link or directory aside yourself, then run `rex-reviewer install`. Keep your existing setup call and key binding. No need to delete the checkout or your dotfiles.

### Upgrade

```sh
brew upgrade germsvel/tap/rex-reviewer
rex config check && rex config reload
```

The link uses Homebrew's stable `opt` path. If the plugin is already running, load the updated code from the Rex terminal with:

```sh
rex do -e 'return rex.plugin.restart("dev.rexreviewer")'
```

### Uninstall

Close reviewer panes with `Shift+Q` and remove the setup call from `init.lua`. Then run these in order, while the helper is still installed:

```sh
rex config check && rex config reload
rex-reviewer uninstall
brew uninstall germsvel/tap/rex-reviewer
```

The helper only removes the link pointing at this Homebrew installation. It leaves your configuration, source checkout and review drafts alone.

## Testing this tap locally

From the root of a **committed** checkout, use a local tap name to avoid fetching the tap from GitHub. The formula still downloads the pinned rex-reviewer release from GitHub. Use a machine without another Homebrew installation of rex-reviewer.

```sh
brew tap local/reviewers "file://$PWD"
brew style local/reviewers/rex-reviewer
brew audit local/reviewers/rex-reviewer
brew install --build-from-source local/reviewers/rex-reviewer
brew test local/reviewers/rex-reviewer
```

`brew test` uses an isolated config directory, not your everyday Rex config. It checks repeated install and uninstall, paths with spaces, module files, configuration preservation and refusal to overwrite files, directories and unrelated links.

To check that Rex loads the installed module, run this in a subshell with a disposable config and a private Unix socket. Look for `dev.rexreviewer` running in the status output and verify the socket is the only listener.

```sh
(
  set -eu
  sandbox=$(mktemp -d /tmp/rex-reviewer.XXXXXXXX)
  export XDG_CONFIG_HOME="$sandbox/config with spaces"
  socket="unix://$sandbox/rex.sock"
  config="$XDG_CONFIG_HOME/rex/init.lua"
  rex-reviewer install
  printf '%s\n' 'require("rex_reviewer").setup { key = "ctrl+shift+r" }' > "$config"
  rex config check "$config"
  rex -S "$socket" server start --state-dir "$sandbox/state" --config "$config"
  rex -S "$socket" --autostart=false server status
  rex -S "$socket" --autostart=false server stop --if-idle
  rex-reviewer uninstall
  rm -rf "$sandbox"
)
```

Remove the local test installation:

```sh
brew uninstall local/reviewers/rex-reviewer
brew untap local/reviewers
```

For a new release, update both `tag` and `revision` in `Formula/rex-reviewer.rb`. Use the full commit SHA the tag points to, not an annotated tag object's SHA. Re-tap the committed checkout to test the new version.
