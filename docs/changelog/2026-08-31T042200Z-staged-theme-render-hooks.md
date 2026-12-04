# Staged theme render hooks

Backported from the former `CHANGELOG.md` Unreleased section.
Timestamp is the original commit time, not a release date.
Source commit: `0c00ceb67331f2d96b4a75979dc4bb3524a078e3`.

- Add `keystone.terminal.theme.renderHooks` for ordered, isolated generation
  rendering before theme activation.
- Promote successful theme generations to visible names and add a read-only
  `keystone-theme-switch --gc` candidate audit.
