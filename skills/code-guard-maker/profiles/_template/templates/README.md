# Templates

Template files for one language profile live in this directory.
A filled profile needs no per-profile `templates/README.md`: the section 3 table in that profile's `PROFILE.md` replaces it.
Every file carries a `.tmpl` or `.example` suffix.
The suffix keeps every template inert inside the skill repo.

## Naming convention

| Rule | Detail |
| --- | --- |
| Suffix | `.tmpl` or `.example` at the end of the file name |
| Install action | Copy the template into the target project, then strip the suffix |
| Live config ban | Never commit a live linter config with an active name at skill root or in a profile |
| Generated mirror | A config generated from the single-source data file carries the word `generated` in a header comment |

Example: `linter.config.json.example` installs as `linter.config.json`.

## Inventory table format

One row per template file. Keep the table in `PROFILE.md` section 3 or in this README. Row source of truth: this directory listing.

| Template file | Target path in project | Placeholders | Value source |
| --- | --- | --- | --- |
| `<name>.tmpl` | `<relative target path>` | `<placeholder list or none>` | `<data-file key, domain slot, or literal>` |

## Placeholder rules

- Placeholder syntax: `{{name}}` with snake_case names.
- Every placeholder binds to a section 13 domain slot or a section 3 value source in `PROFILE.md`.
- A threshold placeholder binds to a data-file key. The template carries no threshold literal for a live rule.
- Domain slot placeholders carry the slot name. Example values appear only in comments marked `example`.
