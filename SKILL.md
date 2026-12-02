# SKILL: easy-structgen (`sforge`) v2.1

Use `sforge` instead of running dozens of `mkdir -p` and `touch` commands when scaffolding or refactoring project directories.

## Quick Commands
- `sforge init <project.txt>` — Open empty workspace (`<project>/` + `.structure_<project>/`).
- `sforge init <existing_dir>` — Adopt an existing folder into a `.txt` blueprint safely.
- `sforge up [project.txt]` — Sync filesystem with blueprint (creates, moves `==`, copies `@`, removes deleted lines).
- `sforge show [project]` / `sforge all [project]` — Inspect directory tree (`show` hides dotfiles).
- `sforge new [project]` — Audit recent changes (`+` added, `=` renamed, `-` removed).
- `sforge status [project]` — Check for manual disk drift (`x`).
- `sforge undo [project]` — Restore deleted files (from `.structure_<project>/trash/`) and revert renames.
- `sforge <dir> is <blueprint.txt>` — Verify exact structural parity (`True` / `False`).
- `sforge done [project]` / `sforge open <target>` — Pack/unpack `.easy-structgen.tar.gz` for Git sharing.

## Blueprint Rules (`.txt`)
- Comments: `# multi-line block #` and `> inline note`
- Grouping: `src/ { index.js, config.js  api/ { auth.js } }`
- Inline rename: `src/old.js == src/new.js`
- Real file copy: `assets/@logo.svg` or `assets/@/abs/path/logo.svg`
