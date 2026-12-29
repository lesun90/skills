# skills

A personal skill library for AI coding agents. Skills are reference guides that teach agents proven techniques, patterns, and workflows. This repo ships an `install.sh` script that links skills into any project without committing them.

`skills/<skill-name>/` is the repository source of truth. Inside each project, `.skills/<skill-name>/` is the local source of truth. Agent-native directories such as `.claude/skills/` and `.agents/skills/` link to `.skills/`, so Claude Code and Codex see the same skill content.

## Bootstrap (once per machine)

```bash
curl -sL https://raw.githubusercontent.com/lesun90/skills/master/install.sh -o ~/install.sh
chmod +x ~/install.sh
```

Update the downloaded installer itself at any time:

```bash
~/install.sh --upgrade
```

On first run the script clones the skills repo into `~/.local/share/skills`. Subsequent runs fetch the latest skills from the remote.

If the cache has tracked local edits, `install.sh` skips the remote refresh and keeps those edits intact.

## Install into a project (per project)

From any project repo root:

```bash
~/install.sh           # all agents (default)
~/install.sh claude    # Claude Code only
~/install.sh codex     # Codex only
```

Each install automatically fetches the latest skills from this repository. If
same-name skills are already installed, the script warns and asks for confirmation
before replacing them. Skills that do not come from this repository remain intact.

To install real copied directories instead of symlinks:

```bash
SKILLS_INSTALL_MODE=copy ~/install.sh
```

## What install does

The installer refreshes its local repository cache, then installs the selected
agent skills. A cache with tracked local edits is never forcibly reset.

| Output | Agent | Purpose |
|--------|-------|---------|
| `.skills/<skill-name>/` | Shared | Project-local skill store for remote and user-created skills |
| `.claude/skills/` | Claude Code | Symlink to `.skills/`, discovered via the `Skill` tool |
| `.agents/skills/` | Codex | Symlink to `.skills/`, discovered automatically at session start |
| `.git/info/exclude` entries | — | Keeps generated files out of git without touching `.gitignore` |

## Skills

| Skill | What it covers |
|-------|---------------|
| `receiving-code-review` | How to respond to and act on code review feedback |
| `requesting-code-review` | How to request and frame a code review |
| `systematic-debugging` | Root-cause tracing, condition-based waiting, defense-in-depth |

## Repo layout

```
skills/
  install.sh           # installer script
  install              # compatibility wrapper
  skills/
    <skill-name>/
      SKILL.md         # main reference (required)
      ...              # supporting files (optional)
  tests/
    run_tests.sh       # test suite for the installer
  design_doc.md        # design decisions for the installer
```

## Running tests

```bash
bash tests/run_tests.sh
```

## Adding a repository skill

1. Create `skills/<skill-name>/SKILL.md` with YAML frontmatter (`name`, `description`)
2. Run `~/install.sh` in any project to pick up the new skill

## Adding a project-local skill

Create local skills in the project `.skills/` directory:

```bash
mkdir -p .skills/my-skill
$EDITOR .skills/my-skill/SKILL.md
```

With the default symlink install, `.claude/skills/` and `.agents/skills/` point
at `.skills/`, so new local skills are visible to both agents immediately after
you create them. Project-local skills are excluded from git through
`.git/info/exclude`.

## Adding a platform

Supported platforms are defined once in `install.sh` using `name:destination:exclude-entry` rows. Add one row to the platform registry and matching installer tests; the install loop and exclude handling are shared across platforms.

## Syncing vendor skills

Vendor skills can be synced into this repo with:

```bash
bash scripts/sync-vendor-skills.sh
```

Configured vendors live in `vendors/sources.conf`:

```ini
[superpowers]
repo = https://github.com/obra/superpowers.git
only = receiving-code-review, requesting-code-review, systematic-debugging
```

Syncing is vendor-authoritative: matching local skill directories are overwritten,
and vendor-only skills are added into local `skills/`. Set `only` to a
comma-separated list of skill names to sync just those; without it, every skill
the vendor publishes is synced. The sync fails if a listed skill no longer exists
upstream. To drop a vendor skill, remove it from `only` and delete its directory.
Add another vendor by adding a block to `vendors/sources.conf`. `path` defaults
to `skills` when omitted. Use `path = .` for repositories that put `SKILL.md` at
the repository root.

The GitHub Action `Sync vendor skills` runs weekly, after changes to
`vendors/sources.conf` land on the default branch, and can also be started
manually. It commits vendor updates directly to this repo.
