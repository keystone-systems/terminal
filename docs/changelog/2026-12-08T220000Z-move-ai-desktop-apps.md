# Move the AI desktop apps to ks.systems/desktop

The ChatGPT and Claude desktop apps shipped here briefly as
`keystone.terminal.ai.desktop.{chatgpt,claude}`. They are graphical apps and
belong to the desktop product.

- Removed `keystone.terminal.ai.desktop.*` and
  `pkgs.keystone-terminal.desktop-apps` (breaking for anyone who set them
  since the previous change).
- The terminal installs only the coding CLIs. `ks.systems/desktop` provides
  `keystone.desktop.ai.{chatgpt,claude}`, which follows the per-CLI toggles
  declared here.
