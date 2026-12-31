# Include theme catalogs in the Home Manager closure

Home Manager activation could fail on remote hosts when the default theme catalog pointed into a flake source tree absent from the target's Nix store.

Interpolate catalog paths so Nix copies the theme directory into the store and retains it in the generated wrapper and activation closures. Use the same interpolation for hook packages and for a path-valued dotfiles preflight source.

The theme selector check builds the public wrapper with the default catalog and both hook types. It checks that the exported paths appear in the wrapper's reference graph and exercises theme selection with both hooks.
