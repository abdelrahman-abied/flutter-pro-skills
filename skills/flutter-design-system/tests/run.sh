#!/usr/bin/env bash
# Tests for flutter-design-system/scripts/check_design_system.py.
# No Flutter SDK or pub get needed: the checker is static. bash 3.2 compatible.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL="$(cd "$HERE/.." && pwd)"
CHECK="$SKILL/scripts/check_design_system.py"
FIX="$HERE/fixtures"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/dscheck.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
fail=0

pass() { echo "PASS $1"; }
bad() { echo "FAIL $1"; fail=1; }

# assert <name> <json-file> <python-expression over d (the report) and ids (set of rule ids)>
assert() {
  local name="$1" file="$2" expr="$3"
  if python3 -I - "$file" "$expr" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
ids = {f['id'] for f in d['findings']}
def at(rel, line, rid):
    return [f for f in d['findings'] if f['file'] == rel and f['line'] == line and f['id'] == rid]
def of(rid):
    return [f for f in d['findings'] if f['id'] == rid]
def sev(rid):
    return sorted(f['severity'] for f in of(rid))
def files(rid):
    return sorted(f['file'] for f in of(rid))
ok = eval(sys.argv[2])
if not ok:
    sys.stderr.write('    expression was false: %s\n' % sys.argv[2])
    sys.stderr.write('    findings: %s\n' % sorted((f['id'], f['severity'], f['file'], f['line']) for f in d['findings']))
sys.exit(0 if ok else 1)
PY
  then pass "$name"; else bad "$name"; fi
}

# expect_marked <name> <fixture-dir> <json-file>: the findings are exactly the lines marked `// expect: <ID>`
expect_marked() {
  if python3 -I - "$2" "$3" <<'PY'
import json, os, re, sys
root, d = sys.argv[1], json.load(open(sys.argv[2], encoding='utf-8'))
want = set()
for base, _dirs, names in os.walk(os.path.join(root, 'lib')):
    for n in names:
        p = os.path.join(base, n)
        for i, line in enumerate(open(p, encoding='utf-8'), 1):
            m = re.search(r'// expect: ([A-Z]+-\d+)', line)
            if m:
                want.add((m.group(1), os.path.relpath(p, root).replace(os.sep, '/'), i))
got = {(f['id'], f['file'], f['line']) for f in d['findings']}
for label, items in (('missed', want - got), ('false alarm', got - want)):
    for x in sorted(items):
        sys.stderr.write('    %s: %s %s:%d\n' % ((label,) + x))
sys.exit(0 if want and want == got else 1)
PY
  then pass "$1"; else bad "$1"; fi
}

checksum() { (cd "$1" && find . -type f | LC_ALL=C sort | while read -r f; do cksum "$f"; done); }
run() { python3 -I "$CHECK" "$@"; }

# --- syntax: stays Python 3.8 compatible
if python3 -I -c "import ast,sys; ast.parse(open(sys.argv[1]).read(), feature_version=(3, 8))" "$CHECK" 2>/dev/null; then
  pass "check_design_system.py parses as Python 3.8"
else
  bad "check_design_system.py parses as Python 3.8"
fi

# --- violations fixture: every rule fires
before="$(checksum "$FIX/violations")"
run "$FIX/violations" --json > "$TMP/v.json"; rc=$?
[ $rc = 0 ] && pass "violations: exit 0 with findings" || bad "violations: exit 0 with findings (got $rc)"
after="$(checksum "$FIX/violations")"
[ "$before" = "$after" ] && pass "read-only: fixture unchanged" || bad "read-only: fixture unchanged"
for n in 001 002 003 004 005 006 007 008 009 010 011 012 013 014; do
  assert "violations: DS-$n triggered" "$TMP/v.json" "'DS-$n' in ids"
done
V=lib/features/orders/presentation/view/orders_view.dart
T=lib/core/design_system/theme
assert "DS-001 low, one finding per file with a count"     "$TMP/v.json" "sev('DS-001') == ['low'] and '(+2 more in this file)' in of('DS-001')[0]['evidence']"
assert "DS-002 low on TextStyle(fontSize: 22)"             "$TMP/v.json" "at('$V', 17, 'DS-002')[0]['severity'] == 'low'"
assert "DS-003 fires because the project has AppSpacing"   "$TMP/v.json" "'AppSpacing' in of('DS-003')[0]['note'] and 'AppSpacing' in d['stats']['spacing_scale']"
assert "DS-004 fires because the project has AppRadius"    "$TMP/v.json" "at('$V', 22, 'DS-004') and 'AppRadius' in d['stats']['radius_scale']"
assert "DS-005 high: light-only extension read with !"     "$TMP/v.json" "at('$T/app_theme.dart', 14, 'DS-005')[0]['severity'] == 'high' and 'AppColors' in at('$T/app_theme.dart', 14, 'DS-005')[0]['evidence']"
assert "DS-005 high: extension in no theme, read with !"   "$TMP/v.json" "at('$V', 11, 'DS-005')[0]['severity'] == 'high'"
assert "DS-005 skips extensions registered in both themes" "$TMP/v.json" "not [f for f in of('DS-005') if 'StatusColors' in f['evidence']]"
assert "DS-006 low on a lerp that returns this"            "$TMP/v.json" "at('$T/status_colors.dart', 17, 'DS-006')[0]['severity'] == 'low'"
assert "DS-006 skips lerps that interpolate"               "$TMP/v.json" "files('DS-006') == ['$T/status_colors.dart']"
assert "DS-007 medium on a non-final extension field"      "$TMP/v.json" "at('$T/status_colors.dart', 6, 'DS-007')[0]['severity'] == 'medium'"
assert "DS-008 medium, MVN note"                           "$TMP/v.json" "of('DS-008')[0]['severity'] == 'medium' and 'MVN:' in of('DS-008')[0]['note']"
assert "DS-009 low on Theme.of(context).brightness =="     "$TMP/v.json" "at('$V', 10, 'DS-009')[0]['severity'] == 'low'"
assert "DS-010 medium on Theme(data: ThemeData(...))"      "$TMP/v.json" "of('DS-010')[0]['severity'] == 'medium' and of('DS-010')[0]['file'].endswith('promo_banner.dart')"
assert "DS-011 medium under mvn, with the MVN fix"         "$TMP/v.json" "of('DS-011')[0]['severity'] == 'medium' and of('DS-011')[0]['note'].startswith('MVN:') and '(+1 more' in of('DS-011')[0]['evidence']"
assert "DS-011 ignores the notifier without visual fields" "$TMP/v.json" "files('DS-011') == ['lib/features/orders/presentation/state/order_state.dart']"
assert "DS-012 low, reported once"                         "$TMP/v.json" "sev('DS-012') == ['low']"
A=lib/features/orders/presentation/widget/order_actions.dart
B=lib/core/design_system/components/app_button.dart
assert "DS-013 low, one per file, names the component"     "$TMP/v.json" "[(f['file'], f['line'], f['severity']) for f in of('DS-013')] == [('$A', 36, 'low')] and 'TextButton(...): the project has AppButton' in of('DS-013')[0]['evidence'] and '(+1 more in this file)' in of('DS-013')[0]['evidence']"
assert "DS-013 note points at the component layer"         "$TMP/v.json" "'lib/core/design_system' in of('DS-013')[0]['note']"
assert "DS-014 medium on a second button outside the layer" "$TMP/v.json" "[(f['file'], f['line'], f['severity']) for f in of('DS-014')] == [('$A', 6, 'medium')] and 'ReorderButton builds ElevatedButton' in of('DS-014')[0]['evidence'] and '$B' in of('DS-014')[0]['evidence']"
assert "DS-014 skips a widget that composes the component" "$TMP/v.json" "not [f for f in of('DS-014') if 'CancelOrderButton' in f['evidence']]"
assert "DS-013/014 never fire inside the component layer"  "$TMP/v.json" "not [f for f in of('DS-013') + of('DS-014') if f['file'] == '$B']"
assert "uses arch_check files[] when installed"            "$TMP/v.json" "d['classification'] == 'arch_check files[]' or d['classification'].startswith('path-based fallback (flutter-architecture')"

# --- JSON contract (CONTRACTS §22)
assert "JSON: schema and top-level keys" "$TMP/v.json" "d['schema'] == 'flutter-pro-skills/design-system@1' and set(d) >= {'schema','root','package','profile','classification','stats','findings','suppressed'}"
assert "JSON: finding keys"              "$TMP/v.json" "all(set(f) == {'id','name','severity','file','line','evidence','message','note'} for f in d['findings'])"
assert "JSON: profile and stats keys"    "$TMP/v.json" "set(d['profile']) >= {'presentation','source'} and set(d['stats']) >= {'files','themes','theme_extensions','spacing_scale','radius_scale','design_system','literal_colors','components','component_layer'}"
assert "JSON: severities are known"      "$TMP/v.json" "all(f['severity'] in ('high','medium','low','info') for f in d['findings'])"
assert "JSON: package from pubspec"      "$TMP/v.json" "d['package'] == 'ds_violations'"

# --- text output
run "$FIX/violations" --max 1 > "$TMP/v.txt"
head -1 "$TMP/v.txt" | grep -q '^== DESIGN SYSTEM$' && pass "text: header" || bad "text: header"
grep -q '^  profile: mvn' "$TMP/v.txt" && grep -q '^  classification: ' "$TMP/v.txt" && grep -q '^  scanned: ' "$TMP/v.txt" && pass "text: profile/classification/scanned lines" || bad "text: profile/classification/scanned lines"
grep -Eq '^  \[DS-005\] theme-extension-not-registered \(high\) x2 — ' "$TMP/v.txt" && pass "text: group line format" || bad "text: group line format"
grep -q '^  components: 1 in lib/core/design_system (list them with --inventory)$' "$TMP/v.txt" && pass "text: components line" || bad "text: components line"
grep -Eq '^      lib/[^ ]+\.dart:[0-9]+  ' "$TMP/v.txt" && pass "text: location lines" || bad "text: location lines"
grep -Eq '^      \.\.\. 1 more$' "$TMP/v.txt" && pass "text: --max collapses extra locations" || bad "text: --max collapses extra locations"

# --- --files (file list and comma list)
echo "lib/features/orders/presentation/widget/promo_banner.dart" > "$TMP/files.txt"
run "$FIX/violations" --json --files "$TMP/files.txt" > "$TMP/f.json"
assert "--files: only listed files reported" "$TMP/f.json" "ids == {'DS-010'}"
run "$FIX/violations" --json --files "$V,$T/status_colors.dart" > "$TMP/f2.json"
assert "--files: comma list, project-wide facts still used" "$TMP/f2.json" "ids == {'DS-001','DS-002','DS-003','DS-004','DS-005','DS-006','DS-007','DS-009'} and all(f['file'] in ('$V', '$T/status_colors.dart') for f in d['findings'])"

# --- clean fixture: design-system code and near-misses
before="$(checksum "$FIX/clean")"
run "$FIX/clean" --json > "$TMP/c.json"
assert "clean: zero findings" "$TMP/c.json" "d['findings'] == [] and d['suppressed'] == []"
assert "clean: tokens, themes and the extension were seen" "$TMP/c.json" "d['stats']['theme_extensions'] == 1 and d['stats']['spacing_scale'] and d['stats']['design_system']"
assert "clean: AppCard seen; composing it, a raw button with no button component, styleFrom and comments are fine" "$TMP/c.json" "d['stats']['components'] == 1 and d['stats']['component_layer'] == 'lib/core/design_system'"
run "$FIX/clean" > "$TMP/c.txt"
grep -q '^  no design system findings$' "$TMP/c.txt" && pass "clean: text says no findings" || bad "clean: text says no findings"
[ "$before" = "$(checksum "$FIX/clean")" ] && pass "read-only: clean fixture unchanged" || bad "read-only: clean fixture unchanged"

# --- app-aware grading: no theme at all means info
run "$FIX/notheme" --json > "$TMP/n0.json"
assert "no component layer: DS-013/014 stay silent" "$TMP/n0.json" "d['stats']['components'] == 0 and not of('DS-013') and not of('DS-014')"
run "$FIX/notheme" | grep -q '^  components: none found$' && pass "text: no components line" || bad "text: no components line"
assert "no theme: DS-001/002 graded info" "$TMP/n0.json" "ids == {'DS-001','DS-002'} and all(f['severity'] == 'info' for f in d['findings'])"

# --- suppression
run "$FIX/suppressed" --json > "$TMP/s.json"
assert "suppress: unsuppressed hit still reported" "$TMP/s.json" "[(f['id'], f['file'], f['line']) for f in d['findings']] == [('DS-002', 'lib/widgets/line_ignored.dart', 13)]"
assert "suppress: line-above, same-line and file comments honoured" "$TMP/s.json" "sorted((s['id'], s['file'], s['line']) for s in d['suppressed']) == [('DS-001','lib/widgets/line_ignored.dart',11), ('DS-001','lib/widgets/line_ignored.dart',12), ('DS-002','lib/widgets/file_ignored.dart',8)]"
assert "suppress: reasons kept" "$TMP/s.json" "all(s['reason'] and s['reason'] != '(no reason given)' for s in d['suppressed'])"
run "$FIX/suppressed" | grep -q '^  suppressed: 3 (see --json)$' && pass "suppress: text summary line" || bad "suppress: text summary line"

# --- suppression of the component rules (on a copy, so the fixture stays as it is)
cp -R "$FIX/violations" "$TMP/sup"
python3 -I - "$TMP/sup/$A" <<'PYEOF'
import sys
p = sys.argv[1]
lines = open(p).read().split('\n')
i = [k for k, l in enumerate(lines) if l.startswith('class ReorderButton')][0]
lines.insert(i, '// ds-ignore: DS-014 kept until the legacy checkout is removed')
lines.insert(0, '// ds-ignore-file: DS-013 the help row keeps platform text buttons')
open(p, 'w').write('\n'.join(lines))
PYEOF
run "$TMP/sup" --json > "$TMP/sup.json"
assert "suppress: DS-013 by file and DS-014 by line, reasons kept" "$TMP/sup.json" "not of('DS-013') and not of('DS-014') and sorted((x['id'], x['reason'][:4]) for x in d['suppressed'] if x['id'] in ('DS-013', 'DS-014')) == [('DS-013', 'the '), ('DS-013', 'the '), ('DS-014', 'kept')]"

# --- component inventory (--inventory)
mkdir -p "$TMP/lonely/scripts"
cp "$CHECK" "$TMP/lonely/scripts/check_design_system.py"
before="$(checksum "$FIX/violations")"
run "$FIX/violations" --inventory --json > "$TMP/i.json"; rc=$?
[ $rc = 0 ] && pass "inventory: exit 0" || bad "inventory: exit 0 (got $rc)"
[ "$before" = "$(checksum "$FIX/violations")" ] && pass "inventory: read-only" || bad "inventory: read-only"

# inv <name> <inventory-json> <python-expression over d (the document), by (name -> component) and params(name)>
inv() {
  local name="$1" file="$2" expr="$3"
  if python3 -I - "$file" "$expr" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
by = dict((c['name'], c) for c in d['components'])
def params(n):
    return [(p['name'], p['type'], p['required']) for p in by[n]['params']]
ok = eval(sys.argv[2])
if not ok:
    sys.stderr.write('    expression was false: %s\n' % sys.argv[2])
    sys.stderr.write('    document: %s\n' % json.dumps(d)[:1200])
sys.exit(0 if ok else 1)
PYEOF
  then pass "$name"; else bad "$name"; fi
}
inv "inventory JSON: schema and keys" "$TMP/i.json" "d['schema'] == 'flutter-pro-skills/component-inventory@1' and set(d) == {'schema','root','package','layer','components','families','findings','stats'} and set(d['stats']) == {'files','components','with_design_name'}"
inv "inventory JSON: component keys" "$TMP/i.json" "all(set(c) == {'name','file','line','design','summary','family','covers','wraps','variants','params','constructors','used_in'} for c in d['components'])"
inv "inventory: layer found by path" "$TMP/i.json" "d['layer'] == {'dirs': ['lib/core/design_system'], 'source': 'found by path'}"
inv "inventory: AppButton with file, line and doc" "$TMP/i.json" "list(by) == ['AppButton'] and by['AppButton']['file'] == '$B' and by['AppButton']['line'] == 7 and by['AppButton']['summary'] == 'The one button every screen composes.'"
inv "inventory: design name from the /// Design: line" "$TMP/i.json" "by['AppButton']['design'] == 'Button' and d['stats']['with_design_name'] == 1"
inv "inventory: variants from the enum" "$TMP/i.json" "by['AppButton']['variants'] == [{'param': 'variant', 'enum': 'AppButtonVariant', 'values': ['primary', 'secondary', 'danger']}]"
inv "inventory: parameters with types and required flags, key left out" "$TMP/i.json" "params('AppButton') == [('label', 'String', True), ('onPressed', 'VoidCallback?', True), ('variant', 'AppButtonVariant', False), ('busy', 'bool', False)] and by['AppButton']['params'][3]['default'] == 'false'"
inv "inventory: named constructors, wrapped widgets, kind covered" "$TMP/i.json" "by['AppButton']['constructors'] == ['danger'] and 'FilledButton' in by['AppButton']['wraps'] and by['AppButton']['covers'] == 'button' and d['families'] == {'button': ['AppButton']}"
inv "inventory: usage counted outside the layer" "$TMP/i.json" "by['AppButton']['used_in'] == 1"
inv "inventory: carries the DS-013/014 findings" "$TMP/i.json" "sorted(f['id'] for f in d['findings']) == ['DS-013', 'DS-014']"
run "$FIX/violations" --inventory > "$TMP/i.txt"
head -1 "$TMP/i.txt" | grep -q '^== COMPONENT INVENTORY$' && grep -q '^  layer: lib/core/design_system (found by path)$' "$TMP/i.txt" && grep -q '^  components: 1 (1 with a design name); kinds covered: button$' "$TMP/i.txt" && pass "inventory text: header lines" || bad "inventory text: header lines"
grep -q "^  AppButton  $B:7   used in 1 file$" "$TMP/i.txt" && grep -q '^      design: Button$' "$TMP/i.txt" && grep -q '^      variants (variant): primary, secondary, danger$' "$TMP/i.txt" && grep -q '^      params: label\* String, onPressed\* VoidCallback?, busy bool = false$' "$TMP/i.txt" && grep -q '^      constructors: .danger$' "$TMP/i.txt" && pass "inventory text: component block" || bad "inventory text: component block"
grep -q '^  duplicates outside the layer (DS-014): 1$' "$TMP/i.txt" && grep -q '^  files that build a raw widget beside a component (DS-013): 1$' "$TMP/i.txt" && pass "inventory text: duplicates and raw widgets" || bad "inventory text: duplicates and raw widgets"
run "$FIX/violations" --inventory --brief > "$TMP/i.brief"
[ "$(sed -n 2p "$TMP/i.brief")" = 'AppButton(label*, onPressed*, variant: primary|secondary|danger, busy) .danger  design: Button' ] && [ "$(wc -l < "$TMP/i.brief" | tr -d ' ')" = 2 ] && pass "inventory --brief: one line per component" || bad "inventory --brief: one line per component"
run "$FIX/violations" --inventory --markdown > "$TMP/i.md"
grep -q '^| Component | Design name | Variants | Parameters (\* = required) | Wraps | Files using it | File |$' "$TMP/i.md" && grep -q '^| `AppButton` `.danger` | Button | variant: primary, secondary, danger | label\* String, onPressed\* VoidCallback?, busy bool | ' "$TMP/i.md" && pass "inventory --markdown: table" || bad "inventory --markdown: table"
run "$FIX/violations" --inventory --json --components lib/features/orders/presentation/widget > "$TMP/i2.json"
inv "--components: the declared folder is the layer" "$TMP/i2.json" "d['layer'] == {'dirs': ['lib/features/orders/presentation/widget'], 'source': 'declared (--components)'} and sorted(by) == ['CancelOrderButton', 'OrderActions', 'PromoBanner', 'ReorderButton'] and d['findings'] == []"
run "$FIX/notheme" --inventory > "$TMP/i0.txt"; rc=$?
[ $rc = 0 ] && grep -q '^  layer: none$' "$TMP/i0.txt" && grep -q 'no shared components found' "$TMP/i0.txt" && grep -q -- '--components <dir>' "$TMP/i0.txt" && pass "inventory: no layer says where it looked" || bad "inventory: no layer says where it looked"
run "$FIX/notheme" --inventory --brief | grep -q '^no shared components found' && pass "inventory --brief: no layer" || bad "inventory --brief: no layer"
run "$FIX/clean" --markdown >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2: --markdown without --inventory" || bad "exit 2: --markdown without --inventory (got $rc)"
run "$FIX/clean" --inventory --json --brief >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2: two output formats" || bad "exit 2: two output formats (got $rc)"
python3 -I "$TMP/lonely/scripts/check_design_system.py" "$FIX/violations" --inventory --brief 2>/dev/null | grep -q '^AppButton(' && pass "inventory: works without the arch_check sibling" || bad "inventory: works without the arch_check sibling"

# --- the optional session hook (scripts/components-hook.sh)
HOOK="$SKILL/scripts/components-hook.sh"
bash "$HOOK" "$FIX/violations" > "$TMP/h.txt"; rc=$?
[ $rc = 0 ] && grep -q '^This Flutter project has shared components' "$TMP/h.txt" && grep -q '^AppButton(label\*, onPressed\*, variant: primary|secondary|danger, busy)' "$TMP/h.txt" && pass "hook: prints the rule and the components" || bad "hook: prints the rule and the components"
[ -z "$(bash "$HOOK" "$FIX/notheme")" ] && pass "hook: silent without a component layer" || bad "hook: silent without a component layer"
out="$(bash "$HOOK" "$TMP/nolib-hook-missing" 2>&1)"; rc=$?
[ $rc = 0 ] && [ -z "$out" ] && pass "hook: silent and exit 0 outside a Flutter project" || bad "hook: silent and exit 0 outside a Flutter project"
CLAUDE_PROJECT_DIR="$FIX/violations" bash "$HOOK" | grep -q '^AppButton(' && pass "hook: takes the project from the environment" || bad "hook: takes the project from the environment"
FPS_COMPONENTS=lib/features/orders/presentation/widget bash "$HOOK" "$FIX/violations" | grep -q '^ReorderButton(' && pass "hook: FPS_COMPONENTS declares the folder" || bad "hook: FPS_COMPONENTS declares the folder"

# --- fallback without the flutter-architecture sibling
python3 -I "$TMP/lonely/scripts/check_design_system.py" "$FIX/violations" --json > "$TMP/fb.json"
assert "fallback: says it used path-based classification" "$TMP/fb.json" "d['classification'].startswith('path-based fallback')"
assert "fallback: every rule still fires" "$TMP/fb.json" "ids == {'DS-%03d' % i for i in range(1, 15)}"
assert "fallback: profile detected from pubspec/folders" "$TMP/fb.json" "d['profile']['presentation'] == 'mvn' and d['profile']['source'].startswith('fallback')"
python3 -I "$TMP/lonely/scripts/check_design_system.py" "$FIX/violations" | grep -q '^  classification: path-based fallback' && pass "fallback: text output says so" || bad "fallback: text output says so"
python3 -I "$TMP/lonely/scripts/check_design_system.py" "$FIX/clean" --json > "$TMP/fbc.json"
assert "fallback: clean fixture still zero" "$TMP/fbc.json" "d['findings'] == []"

# --- --profile override changes the notes and DS-011's grade
run "$FIX/violations" --json --profile bloc > "$TMP/p.json"
assert "--profile bloc: Bloc notes" "$TMP/p.json" "d['profile']['presentation'] == 'bloc' and d['profile']['source'].startswith('declared') and of('DS-011')[0]['note'].startswith('Bloc:') and 'Bloc:' in of('DS-008')[0]['note']"
run "$FIX/violations" --json --profile getx > "$TMP/pg.json"
assert "--profile getx: DS-011 drops to low" "$TMP/pg.json" "sev('DS-011') == ['low'] and of('DS-011')[0]['note'].startswith('GetX:')"

# --- usage errors and edge cases
run "$TMP" >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2 without pubspec.yaml" || bad "exit 2 without pubspec.yaml (got $rc)"
run "$FIX/clean" --bogus >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2 on unknown option" || bad "exit 2 on unknown option (got $rc)"
run "$FIX/clean" --profile nope >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2 on unknown profile" || bad "exit 2 on unknown profile (got $rc)"
python3 -I "$CHECK" >/dev/null 2>&1; rc=$?
[ $rc = 2 ] && pass "exit 2 without arguments" || bad "exit 2 without arguments (got $rc)"
mkdir -p "$TMP/nolib"; printf 'name: nolib\n' > "$TMP/nolib/pubspec.yaml"
run "$TMP/nolib" --json > "$TMP/n.json"; rc=$?
[ $rc = 0 ] && pass "no lib/: exit 0" || bad "no lib/: exit 0 (got $rc)"
assert "no lib/: empty report" "$TMP/n.json" "d['findings'] == [] and d['stats']['files'] == 0"

# --- calibration regressions (references/rules.md, Calibration): FP gone, related TP still fires
run "$FIX/calib_compass_dimens" --json > "$TMP/k1.json"
assert "calib compass: screen-size Dimens is not a spacing scale (no DS-003)" "$TMP/k1.json" "'DS-003' not in ids and d['stats']['spacing_scale'] == ''"
assert "calib compass: TP DS-003 still fires with a real scale (violations)" "$TMP/v.json" "of('DS-003')"
run "$FIX/calib_compass_ext_fallback" --json > "$TMP/k2.json"
assert "calib compass: fallback after extension<T>()? is not DS-001" "$TMP/k2.json" "files('DS-001') == ['lib/ui/home/widgets/home_title.dart']"
run "$FIX/calib_compass_scrim" --json > "$TMP/k3.json"
assert "calib compass: shadows and image tints are not DS-001" "$TMP/k3.json" "not [f for f in of('DS-001') if 'result_card' in f['file']]"
assert "calib compass: lone Colors.white is info, grey[200] stays low" "$TMP/k3.json" "[(f['file'].split('/')[-1], f['severity']) for f in of('DS-001')] == [('activity_entry.dart', 'low'), ('error_indicator.dart', 'info')]"
run "$FIX/calib_bloc_weather" --json > "$TMP/k4.json"
assert "calib bloc weather: enum->Color mapping, colour maths and emoji size are clean" "$TMP/k4.json" "'DS-001' not in ids and files('DS-002') == ['lib/weather/widgets/weather_populated.dart'] and of('DS-002')[0]['line'] == 13"
run "$FIX/calib_bloc_shopping_model" --json > "$TMP/k5.json"
assert "calib bloc shopping: a colour in a plain model is not DS-001; the page still is" "$TMP/k5.json" "files('DS-001') == ['lib/catalog/view/catalog_page.dart']"
run "$FIX/calib_marvel_local_theme" --json > "$TMP/k6.json"
assert "calib riverpod marvel: AnimatedTheme light/dark is not an app theme (no DS-005)" "$TMP/k6.json" "'DS-005' not in ids and d['stats']['themes'] == 1"
run "$FIX/calib_wonderous" --json > "$TMP/k7.json"
assert "calib wonderous: transparent hex and illustration art are not DS-001" "$TMP/k7.json" "'DS-001' not in ids"
assert "calib wonderous: pill radius 99 skipped, radius 10 still DS-004" "$TMP/k7.json" "[f['line'] for f in of('DS-004')] == [10]"
run "$FIX/calib_lichess" --json > "$TMP/k8.json"
assert "calib lichess: private padding constants in a widget file are not a scale" "$TMP/k8.json" "'DS-003' not in ids"
assert "calib lichess: static Color helper skipped, instance Color field is DS-011" "$TMP/k8.json" "[(f['line'], f['evidence'].split(':')[0]) for f in of('DS-011')] == [(12, 'GeneralPrefsState.boardAccent')]"
assert "calib lichess: primary-constructor extension found (DS-006 TP)" "$TMP/k8.json" "files('DS-006') == ['lib/src/styles/styles.dart']"
assert "calib lichess: copyWith(extensions: unresolved) means no DS-005" "$TMP/k8.json" "'DS-005' not in ids"
assert "calib lichess: forwarded brightness is not DS-009, a branch is" "$TMP/k8.json" "files('DS-009') == ['lib/src/widgets/side_indicator.dart']"
run "$FIX/calib_samples_m3demo" --json > "$TMP/k9.json"
assert "calib samples m3 demo: app root resolving ThemeMode.system is not DS-009" "$TMP/k9.json" "files('DS-009') == ['lib/src/buttons.dart']"

run "$FIX/calib_lichess_components" --json > "$TMP/k10.json"
assert "calib lichess components: one-off widgets in the shared folder are not the generic ListTile/Card" "$TMP/k10.json" "not [f for f in d['findings'] if 'game_list_screen' in f['file']] and 'DS-014' not in ids and d['stats']['components'] == 3"
assert "calib lichess components: a raw Dialog beside a wrapper of AlertDialog is fine; the raw AlertDialog is DS-013 (TP)" "$TMP/k10.json" "[(f['file'], f['line']) for f in of('DS-013')] == [('lib/src/view/game/resign_dialog.dart', 6)] and 'PlatformAlertDialog' in of('DS-013')[0]['evidence']"
run "$FIX/calib_lichess_components" --inventory --json > "$TMP/k10i.json"
inv "calib lichess components: primary-constructor parameters are read" "$TMP/k10i.json" "params('PlatformAlertDialog') == [('title', 'Widget?', False), ('content', 'Widget?', False), ('actions', 'List<Widget>?', False), ('scrollable', 'bool', False)] and params('StatCard') == [('stat', 'String', True), ('child', 'Widget?', False)]"
cp -R "$FIX/calib_lichess_components" "$TMP/tagged"
python3 -I - "$TMP/tagged/lib/src/widgets/rating_list_tile.dart" <<'PYEOF'
import sys
p = sys.argv[1]
t = open(p).read().replace('class const StatCard(', '/// Design: Stat card\nclass const StatCard(')
open(p, 'w').write(t)
PYEOF
run "$TMP/tagged" --json > "$TMP/k10t.json"
assert "a /// Design: line declares a component, so the raw Card becomes DS-013" "$TMP/k10t.json" "[(f['file'], f['line']) for f in of('DS-013')] == [('lib/src/view/game/game_list_screen.dart', 11), ('lib/src/view/game/resign_dialog.dart', 6)]"
run "$FIX/calib_immich_settings_prefix" --json > "$TMP/k11.json"
assert "calib immich: a domain word on three kinds (SettingsCard, SettingsSwitchListTile...) is not a system prefix" "$TMP/k11.json" "d['findings'] == [] and d['stats']['components'] == 3"

# --- dot shorthands: `brightness: .dark` is a dark theme
run "$FIX/dot_shorthand" --json > "$TMP/dot.json"
expect_marked "dot_shorthand: DS-005 at the dark theme that lacks the extension" "$FIX/dot_shorthand" "$TMP/dot.json"

[ $fail = 0 ] && echo "ALL flutter-design-system TESTS PASSED" || echo "flutter-design-system: SOME TESTS FAILED"
exit $fail
