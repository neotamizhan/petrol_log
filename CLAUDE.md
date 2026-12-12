# CLAUDE.md

Vehicle Logbook (`petrol_log`): an offline Flutter app for maintenance and fuel records,
using Provider for state and SharedPreferences for storage.

## Read the OKF bundle first

Start at `okf/index.md`, then open only the concept files the task needs. Read source
files after that, and only the parts you need: several screens are over 40 KB.

Build, test and style rules are in `AGENTS.md`.

## Constraints

- **Offline and private.** No backend, analytics, ads or network calls. Do not add the
  Android `INTERNET` permission; fonts are bundled in `assets/fonts/`. The published
  privacy policy (`docs/privacy.html`) depends on this.
- **Keep dependencies few.** Do not remove the `path_provider_foundation` override in
  `pubspec.yaml`; newer versions fail App Store validation.
- **Existing user data must survive.** A change to a stored shape needs a migration and a
  test.
- **Releases.** Every store upload needs a higher build number in `pubspec.yaml`. Never
  commit `android/key.properties` or a keystore.
- **Cost.** Prefer the simplest solution with no recurring infrastructure cost.

## Keep the docs current

Two docs describe the app and must not drift apart: `docs/ARCHITECTURE.md` for people and
`okf/` for agents. Read OKF; open the architecture doc only when you are updating it.

Update both in the same commit as the code when you add, change or remove a model, field,
storage key, screen, route, provider method, algorithm, service, migration, dependency,
platform or build command, or reorganise directories.

For `docs/ARCHITECTURE.md`, follow the section table in `AGENTS.md`, update the
`Last updated` date and add a changelog row.

For `okf/`:

1. Edit the affected concept file and bump its `timestamp`. A new concept goes under the
   matching subdirectory and needs a non-empty `type` in its frontmatter.
2. Link concepts with bundle-relative paths, such as `/models/fuel-type.md`.
3. Regenerate the indexes, validate (must report 0 errors), and add a dated entry to
   `okf/log.md`:

```bash
python3 ~/.claude/skills/okf-authoring/scripts/build_index.py okf --root-version
python3 ~/.claude/skills/okf-authoring/scripts/validate_okf.py okf
```
