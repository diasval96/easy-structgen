---
name: easy-structgen
description: Deterministic, zero-dependency filesystem scaffolding and refactoring CLI (`sforge`) v2.2. Use instead of repetitive `mkdir -p`, `touch`, `mv`, or `rm` tool calls when creating, restructuring, auditing, or verifying project directories.
---

# Agent Skill: `easy-structgen` (`sforge`) v2.2

## CRITICAL RULES FOR AI AGENTS (Read First)
1. **NEVER wrap the blueprint in `<project_name>/ { ... }`:** `sforge init <project_name>.txt` already creates `<project_name>/` as the root workspace. Repeating it triggers a security block.
2. **NEVER use path traversal (`..`):** Paths escaping the workspace (`../`) are strictly blocked.
3. **Preview before mutating (`--dry-run`):** Always run `sforge up <project>.txt --dry-run` before applying large structural changes.

### Example: Wrong vs. Right (`myapp.txt`)

```text
# ❌ WRONG (Triggers security block — duplicates myapp/ inside myapp/)
myapp/ {
  src/ {
    index.js
  }
}

# ✅ RIGHT (Paths are already relative to myapp/)
src/ {
  index.js
}
```

---

## Standard Agent Workflow

### 1. Scaffold a New Project
```bash
touch myapp.txt
sforge init myapp.txt
cat << 'BLUEPRINT' > myapp.txt
src/ {
  index.js, config.js
  api/ {
    auth.js > JWT authentication
    users.js
  }
}
Dockerfile
.env
BLUEPRINT
sforge up myapp.txt --dry-run
sforge up myapp.txt
```

### 2. Adopt an Existing Repository (Zero Mutation)
```bash
sforge init ./existing_repo
```

### 3. Safe Rename, Audit, Verify & Rollback
```bash
echo "src/api/auth.js == src/api/session.js" >> myapp.txt
sforge up myapp.txt
sforge new myapp              # Semantic diff (+ added, = renamed, - removed)
sforge status myapp           # Detect manual disk drift outside blueprint (x)
sforge myapp is myapp.txt     # Assert exact structural match (exit 0 = True)
sforge undo myapp             # Restore deleted files (from trash/) and revert renames
```
