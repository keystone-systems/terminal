# Store htop search history in XDG state

Keystone Terminal backports [htop’s XDG state support](https://github.com/htop-dev/htop/pull/2097) to htop 3.5.0 through 3.5.3. Those releases write search and filter history beside the resolved `htoprc` path, which puts `htop_history` in a Stow checkout when `htoprc` is a symlink. The extra file causes dotfiles preflight to reject the checkout.

The patched htop uses `$XDG_STATE_HOME/htop/htop_history` (defaulting to `~/.local/state/htop/htop_history`). On first launch it migrates legacy history when the state file does not already exist. The editable `htoprc` stays linked through Stow and preflight still compares the selected package trees against the pinned source.
