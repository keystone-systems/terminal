# Run the theme wrapper check in the builder's temporary directory

The Home Manager wrapper fixture previously assumed that the Linux builder could write to `/build`. Forgejo's runner uses a temporary directory under `/nix/var/nix/builds` and failed when the fixture tried to create `/build`.

The check now gives the generated wrapper a stable path into its temporary directory through an inherited file descriptor. It verifies that path before exercising the existing render, background listing, generation audit, and activation-order assertions.
