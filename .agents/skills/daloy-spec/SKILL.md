---
name: daloy-spec
description: >
  Workflow for creating, reading, and updating feature specification files in the
  DALOY project. Use this skill whenever the user asks you to write a spec, update
  a spec task status, or implement a feature that has a corresponding spec file.
---

# DALOY Spec-Driven Development

## What Is a Spec?

A spec is a Markdown file inside `flutter/specs/` that describes a single planned or
in-progress feature. Each spec is the **single source of truth** for that feature's
design decisions, task breakdown, and implementation status.

Before implementing any non-trivial feature in DALOY, a spec must exist. Before
modifying an existing feature, check whether a spec exists and read it in full.

---

## Spec File Location and Naming

```
flutter/specs/<AREA>-<NNN>-<short-slug>.md
```

Examples:
- `flutter/specs/MAP-001-road-network-overlay.md`
- `flutter/specs/AUTH-001-device-login-flow.md`
- `flutter/specs/DASH-001-home-dashboard-cards.md`

Area prefixes:

| Prefix | Feature area |
|---|---|
| MAP | Map screen and overlays |
| AUTH | Authentication and authorization |
| DASH | Home / dashboard screens |
| DATA | Data access layer and repositories |
| FIRM | ESP32 firmware |
| DB | Firebase database schema and rules |

---

## Spec File Structure

Every spec must contain these sections in order:

### 1. Header block (YAML-style metadata in a blockquote)

```markdown
> **Feature ID:** MAP-001
> **Feature Area:** Map / Visualization
> **Status:** `PLANNED`
> **Last Edited:** YYYY-MM-DD
> **Author:** <name or handle>
```

**Status values** (use exactly these strings, in backticks):

| Value | Meaning |
|---|---|
| `PLANNED` | Designed; not yet started |
| `IN PROGRESS` | At least one task is being actively worked on |
| `IMPLEMENTED` | All tasks are `DONE`; pending review/validation |
| `APPROVED` | Reviewed, validated, and accepted |
| `SUPERSEDED` | Replaced by another spec (link the successor) |
| `ABANDONED` | Cancelled; reason documented |

### 2. Overview

One paragraph explaining what the feature does, what problem it solves, and what it
explicitly does NOT do.

### 3. Design Decisions

A table of all significant design choices made during planning (e.g., from a
`/grill-me` session). Each row: Decision | Choice | Notes.

### 4. Constraints

Bullet list of hard constraints the implementation must respect. Cross-reference
AGENTS.md sections by number (e.g., "see AGENTS.md §3.3").

### 5. Affected Files

A table listing every file that will be created or modified. Include the type of change
(New / Modified / Deleted).

### 6. Tasks

Each task is a level-3 heading with this format:

```markdown
### T<N> — <Short title>
`STATUS: PLANNED` · `LAST EDITED: YYYY-MM-DD`

<Description paragraph>

**Acceptance criteria:**
- ...
```

**Task status values** (use exactly these strings):

| Value | Meaning |
|---|---|
| `PLANNED` | Not yet started |
| `IN PROGRESS` | Being actively worked on right now |
| `DONE` | Completed and verified against acceptance criteria |
| `BLOCKED` | Cannot proceed; blocker identified in description |
| `SKIPPED` | Intentionally omitted; reason documented |

### 7. Open Questions

A table: # | Question | Impact.
Remove a row when the question is resolved; document the resolution in the relevant
task or design decisions section.

### 8. Relationship to AGENTS.md

Bullet list cross-referencing which AGENTS.md sections this feature touches, and how.

---

## Workflow: Creating a New Spec

1. Determine the area prefix and assign the next sequential number by listing
   `flutter/specs/`.
2. Run `/grill-me` or equivalent design interview to resolve design decisions.
3. Write the spec file. Set overall `Status: PLANNED` and all tasks to `STATUS: PLANNED`.
4. Set `Last Edited` to today's date.
5. Present the spec to the user for review before writing any code.

---

## Workflow: Implementing from a Spec

Before writing any code for a spec-covered feature:

1. Read the spec file in full.
2. Confirm the overall spec `Status` is `PLANNED`, `IN PROGRESS`, or `APPROVED`.
   Do not implement a `SUPERSEDED` or `ABANDONED` spec.
3. Identify which tasks are `PLANNED` or `IN PROGRESS`.
4. Implement one task at a time:
   a. Update the task `STATUS` to `IN PROGRESS` and `LAST EDITED` to today.
   b. Implement the code changes.
   c. Verify all acceptance criteria.
   d. Update the task `STATUS` to `DONE` and `LAST EDITED` to today.
5. After all tasks are `DONE`, update the overall spec `Status` to `IMPLEMENTED`.
6. Update the overall spec `Last Edited` to today.

---

## Workflow: Updating a Spec

When a design decision changes, a task is added, or a question is resolved:

1. Open the spec file.
2. Make the change in the appropriate section.
3. Update `Last Edited` in the header block to today's date.
4. If the change affects a task, update that task's `LAST EDITED` as well.
5. Never silently change a constraint or design decision without noting why.

---

## Rules for AI Agents

- **Always read the spec before implementing.** Do not rely on your context window
  memory of a spec; re-read the file each session.
- **Never implement a feature that conflicts with its spec** without first surfacing
  the conflict to the user and updating the spec.
- **Update status markers in the spec as you work.** A spec with outdated status
  markers is misleading and must be corrected.
- **If no spec exists for a requested feature**, create one before writing code,
  or explicitly confirm with the user that a spec is not required for this change.
- **Do not mark a task DONE** unless you have verified it against its acceptance
  criteria. Do not claim a feature is complete unless all tasks are DONE.
- **Cross-reference AGENTS.md** in every spec. Specs must not contradict AGENTS.md;
  if they would, surface the conflict.
