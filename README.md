<div align="center">

# 🛠️ easy-structgen (`sforge`)

**Stop creating folders one by one by hand — or burning AI tokens just to scaffold a project.**

`v2.2.0` • `Pure Shell Script` • `Zero Dependencies` • `MIT License`

*Sketch your project tree in a plain `.txt` blueprint. `sforge` builds, updates, renames, audits, and visualizes everything safely on disk.*

[🇺🇸 English](README.md) • [🇧🇷 Português (pt-BR)](README.pt-BR.md) • [🇪🇸 Español](README.es.md) • [🤖 AI Skill (SKILL.md)](SKILL.md)

</div>

---

## 💡 Why I Built This

Anyone who codes daily — especially on a smartphone screen using **Termux** — knows how tedious it is to type repetitive `mkdir -p`, `cd`, and `touch` commands just to set up a project skeleton.

And let's be honest: asking an AI agent to create 15 empty folders and files wastes tokens on a task that should be instant and deterministic.

1. **v1.0 (Python + JSON):** The first version was built in Python and tracked state using `.json` files. It worked, but needing Python installed made it heavy for minimal Linux environments, SSH servers, or quick setups.
2. **v2.1 (Pure Shell Script):** Rewritten from scratch in pure POSIX/Bash (`find`, `awk`, `sed`, `grep`, `tar`) with isolated state inside `.structure_<project>/` — zero external dependencies, running anywhere in milliseconds.

---

## 🛡️ What's New & Fixed in v2.2.0

* **Why this update was created:** Built directly from real-world usage with AI coding agents (which often duplicate the root project folder inside `.txt` blueprints) and mobile/desktop editors with aggressive auto-save.
* **Anti-AI Security Guards (`lib/security.sh`):** Blocks redundant root wrappers (`<project>/` inside `<project>.txt` unless `--force` is passed), blocks path traversal (`../`), and prevents running `init` or `dead` on critical system/home directories.
* **Safe Dry-Run (`sforge up --dry-run`):** Lets humans and AI agents preview additions (`+`), renames (`=`), and deletions (`-`) before touching the disk.
* **Auto-Save Safe Watcher (`sforge watch`):** Ignores unchanged auto-saves via `cksum`, waits for typing stability (2s debounce), pauses on half-typed `{` or `#` blocks, blocks accidental batch deletions, and keeps timestamped snapshots in `.structure_<project>/autosave/`.

---

## ⚡ Universal Installation

Works on **Termux (Android), Linux, macOS, and Windows (Git Bash)**:

```bash
git clone https://github.com/diasval96/easy-structgen.git
cd easy-structgen
./install.sh
```

### Alternative via `.deb` Package (`pkg` / `apt`)

```bash
./build-deb.sh
pkg install ./easy-structgen_2.1.0_all.deb        # Termux (Android)
# or: sudo apt install ./easy-structgen_2.1.0_all.deb   # Debian / Ubuntu
```

---

## 🚀 Quick Start (60 Seconds)

> **Tip:** Keep your `.txt` open in your editor and run `sforge` in a dedicated terminal tab or `tmux` pane to watch the live tree clearly.

```bash
# 1. Start a workspace from a .txt file (or adopt an existing folder)
touch myapp.txt
sforge init myapp.txt

# 2. Model your blueprint in myapp.txt
cat << 'BLUEPRINT' > myapp.txt
# Multi-line block comment #
src/ {
  index.js, config.js
  api/ {
    auth.js > inline note ignored by parser
  }
}
Dockerfile
.env
BLUEPRINT

# 3. Forge the directory tree
sforge up myapp.txt
```

### Everyday Commands

* `sforge up [project.txt]` — Sync disk (`--dry-run` preview | `--force` override | `==` rename | `@` copy)
* `sforge watch [project.txt]` — Live auto-save safe watcher (ignores incomplete drafts * `sforge up [project.txt]` — Sync disk with blueprint (`==` safe rename, `@` file copy) saves snapshots)
* `sforge show [project]` / `sforge all [project]` — Clean tree view (`show` hides dotfiles)
* `sforge new [project]` — Semantic audit (`+` added, `=` renamed, `-` removed)
* `sforge status [project]` — Detect manual edits on disk outside the `.txt` (`x`)
* `sforge undo [project]` — Restore deleted files (from `.structure_/trash/`) and revert renames
* `sforge mv <old> <new>` — Rename the entire project, `.txt`, and `.structure_`
* `sforge <dir> is <blueprint.txt>` — Check exact structural parity (`True` / `False`)
* `sforge done [project]` / `sforge open <target>` — Seal/restore `.easy-structgen.tar.gz` for Git

---

## 📄 License

MIT — Created by **Dias Valente ([@diasval96](https://github.com))**.
