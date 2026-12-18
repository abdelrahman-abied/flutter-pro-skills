#!/usr/bin/env bash
# Optional "know the components" hook: prints the project's shared components
# (its design system) so an agent has them in context before the first
# request, and composes them without anyone asking. Prints nothing when the
# folder isn't a Flutter project or has no component layer. Read-only. Never
# blocks: always exits 0.
#
# Usage:
#   components-hook.sh [project-dir]
# The project is $1, else $CLAUDE_PROJECT_DIR, else the current directory.
# Set FPS_COMPONENTS to the component folder(s), relative to the project and
# comma-separated, when they aren't found by path (see --components in
# check_design_system.py).
#
# The output is one line per component and is cut at about 8,000 characters,
# under the limit agents put on injected context. It takes one to four seconds
# on a project of 600 Dart files.
#
# --- Claude Code (session-start hook) -------------------------------------------
# In ~/.claude/settings.json (every project) or a project's .claude/settings.json:
#   "hooks": { "SessionStart": [ { "matcher": "startup|resume|clear|compact",
#     "hooks": [ { "type": "command", "timeout": 30,
#       "command": "bash ~/.claude/skills/flutter-design-system/scripts/components-hook.sh" } ] } ] }
# (adjust the path to wherever the suite is installed). Claude Code adds what a
# SessionStart hook prints to the model's context, and runs it in the project
# directory.
#
# --- Any other agent ------------------------------------------------------------
# If your agent can run a command when a session or task starts and add its
# output to the context, run:
#   bash <suite>/flutter-design-system/scripts/components-hook.sh "<project dir>"
# If it can't, paste the output into the project instructions file (AGENTS.md,
# GEMINI.md, .cursor/rules/...) and refresh it when components change, or add
# the one-line rule from references/design-handoff.md section 7.

dir="${1:-${CLAUDE_PROJECT_DIR:-$PWD}}"
[ -f "$dir/pubspec.yaml" ] && [ -d "$dir/lib" ] || exit 0
command -v python3 >/dev/null 2>&1 || exit 0
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -f "$here/check_design_system.py" ] || exit 0

if [ -n "${FPS_COMPONENTS:-}" ]; then
  out="$(python3 -I "$here/check_design_system.py" "$dir" --inventory --brief --components "$FPS_COMPONENTS" 2>/dev/null)"
else
  out="$(python3 -I "$here/check_design_system.py" "$dir" --inventory --brief 2>/dev/null)"
fi
case "$out" in
  ''|'no shared components found'*) exit 0 ;;
esac

cat <<'EOF'
This Flutter project has shared components (its design system). When you write or change UI here:
- compose these components. Don't build the raw Material widget, or a new widget, where one of them fits.
- if a design needs a look a component lacks, change the component first (a new variant or an optional parameter), then the screen.
- for a screen built from a design, follow the flutter-design-system skill: references/design-handoff.md (map each element to REUSE, CHANGE or NEW).
EOF
printf '%s\n' "$out" | awk '
  { if (used + length($0) + 1 > 8000) { cut = 1; exit } used += length($0) + 1; print }
  END { if (cut) print "... more components: run check_design_system.py <project> --inventory" }'
exit 0
