#!/usr/bin/env bash

show_help() {
  cat << 'HELP_EOF'
easy-structgen (sforge) v2.2 — Deterministic project structure forge

Modeling (operates on <project>.txt):
  sforge init <project.txt>        Initialize empty workspace from .txt blueprint
  sforge init <existing_dir>       Adopt existing project generating .txt & .structure_
  sforge up [project.txt] [flag]   Sync disk (--dry-run preview | --force override)
  sforge watch [project.txt]       Live auto-save safe watcher with blueprint snapshots

Inspection & Lifecycle (operates on .structure_<project>/):
  sforge show [project]            Clean tree view (hides dotfiles, no trailing /)
  sforge all [project]             Full tree view (includes dotfiles, no trailing /)
  sforge new [project]             Audit last changes (+ green, = yellow, - red)
  sforge status [project]          Detect manual disk edits outside blueprint (x)
  sforge undo [project]            Restore deleted files/dirs and revert == renames
  sforge mv <old> <new>            Rename entire project, .txt and .structure_
  sforge <t1> is <t2>              Compare two structures (dir vs .txt or dir vs dir)
  sforge done [project]            Seal workspace into <project>.easy-structgen.tar.gz
  sforge open <target>             Restore workspace from .easy-structgen.tar.gz or repo
  sforge destroy [project]         Remove .structure_ control folder (keeps files & .txt)
  sforge dead [project]            Delete project folder & .structure_ (keeps .txt)
  sforge -h | -m                   Quick help | Full technical manual
HELP_EOF
}

show_manual() {
  cat << 'MAN_EOF'
==============================================================================
  EASY-STRUCTGEN (sforge) v2.2 — TECHNICAL MANUAL & BLUEPRINT SYNTAX
==============================================================================

1. WORKFLOW TIP
   Keep your <project>.txt open in your editor and run 'sforge' in a dedicated
   terminal tab or tmux pane so the live tree stays clean and easy to track.

2. BLUEPRINT SYNTAX (.txt)
   - Block comments:   # anything inside is ignored (must close with #) #
   - Inline comments:  src/app.js > ignored until end of line
   - Nested blocks:    src/ { index.js, config.js  api/ { auth.js } }
   - Inline list:      apps/app.py, models.py, utils/
   - File injection:   @logo.svg (from .txt dir) or assets/@/abs/path/logo.svg
   - Safe rename:      src/old.js == src/new.js (moves & cleans .txt)

3. GIT INTEGRATION
   Also works natively as: git sforge <command>
==============================================================================
MAN_EOF
}
