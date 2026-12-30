# Seeds

Seed fixtures for one language profile live in this directory.
A seed is a deliberate-violation file. A probe is a valid-pattern file.
Seeds and probes prove guard enforcement. Neither enters application code.

## Exclusion rule

- Skill repo lint scope excludes this directory by path.
- Target project lint scope excludes seed and probe paths by exclusion pattern in the single-source data file.
- Seed file names carry the `.seed` marker before the language extension, or the file lives under `seeds/`.

## Seed table format

One row per seed. Keep the table in `PROFILE.md` section 12 or in this README. Row source of truth: this directory listing.

| Seed file | Expected rule | Command | Expected exit / finding signature |
| --- | --- | --- | --- |
| `<file>.seed.<ext>` | `<rule id>` | `<entrypoint or checker command>` | `<exit code and finding text fragment>` |

## Probe table format

One row per probe. A probe proves a valid pattern stays clean.

| Probe file | Pattern under test | Command | Expected result |
| --- | --- | --- | --- |
| `<file>.probe.<ext>` | `<valid pattern description>` | `<entrypoint or checker command>` | `exit 0, no finding for <rule id>` |

## Probe examples by guard class

- Boundary probe: an import along an allowed layer edge.
- Formatter probe: a file in canonical format.
- Custom rule probe: the valid counterpart of a seeded violation.
- Exemption probe: a finding covered by a registry entry reports the exemption by rule and path, and exits 0 through the registered path only.

## Run rules

- Run seeds one at a time in a sample tree or a copy of the target tree outside application scope.
- Remove or revert each seed after its run. The sample tree returns to the clean state per seed.
- A seed with no matching finding fails verification. A probe with a finding fails verification.
- Record command and result per row in the change report.
