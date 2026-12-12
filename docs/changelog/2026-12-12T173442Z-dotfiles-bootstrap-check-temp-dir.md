# Run the dotfiles bootstrap check in the builder's temporary directory

The dotfiles bootstrap check now uses a directory inside the Nix builder's temporary directory. This lets the existing Home Manager preflight and activation tests run on builders where `/build` is unavailable.
