#!/usr/bin/env python3
"""A checker must report the same thing however a class declares its constructor (docs/CONTRACTS.md §45).

    python3 -I tests/test_primary_constructors.py [skills folder]

Copies the fixtures of every skill that has a checker (and tests/fixtures/class_rules, for the rules that need to know the
class and that those fixtures don't cover), rewrites their classes with Dart primary constructors
(`class const V({super.key, required final int x}) extends StatelessWidget {`), runs the skill's checker on both copies and
compares the findings. The rewrite keeps every line number: a field moves to the line of its class header, and the lines it
leaves are blank. Where `dart` is on PATH, it also checks that the rewritten files are valid Dart.
"""
import collections
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHECKERS = [
    ('flutter-architecture', 'arch_check.py'), ('flutter-accessibility', 'check_accessibility.py'),
    ('flutter-adaptive-layout', 'check_adaptive.py'), ('flutter-design-system', 'check_design_system.py'),
    ('flutter-error-handling', 'check_errors.py'), ('flutter-firebase', 'check_firebase.py'),
    ('flutter-forms', 'check_forms.py'), ('flutter-i18n', 'check_i18n.py'), ('flutter-navigation', 'check_navigation.py'),
    ('flutter-networking', 'check_networking.py'), ('flutter-performance', 'check_performance.py'),
    ('flutter-persistence', 'check_persistence.py'), ('flutter-platform-integration', 'check_platform.py'),
    ('flutter-secure-defaults', 'check_secure_defaults.py'), ('flutter-testing', 'test_gaps.py'),
    ('dart-flutter-review', 'heuristics.py')]
MIN_DART = (3, 13)        # the first release with primary constructors
# copied into each checker, because a skill can be installed alone; the copies must not drift apart
SHARED = ('primary_params', 'plain_headers', 'header_fields')


# ---------------------------------------------------------------- the rewrite
def mask(t):
    """`t` at the same length, with comments and strings blanked."""
    out, i, n = list(t), 0, len(t)
    while i < n:
        if t.startswith('//', i):
            j = t.find('\n', i)
        elif t.startswith('/*', i):
            j = t.find('*/', i)
            j = j if j < 0 else j + 2
        elif t[i] in '\'"':
            q = t[i:i + 3] if t[i:i + 3] in ("'''", '"""') else t[i]
            raw, j = i > 0 and t[i - 1] == 'r', i + len(q)
            while j < n and not t.startswith(q, j):
                j += 2 if t[j] == '\\' and not raw else 1
            j += len(q)
        else:
            i += 1
            continue
        j = n if j < 0 else min(j, n)
        out[i:j] = re.sub(r'[^\n]', ' ', t[i:j])
        i = j
    return ''.join(out)


def closing(m, o):
    depth = 0
    for i in range(o, len(m)):
        depth += 1 if m[i] in '([{' else -1 if m[i] in ')]}' else 0
        if depth == 0:
            return i
    return None


HEADER = re.compile(r'^((?:(?:abstract|final|base|sealed|interface)\s+)*class)\s+([A-Za-z_]\w*)((?:\s*<[^{}()]*?>)?)(?=\s|\{)'
                    r'([^{};()]*)\{', re.M)
FIELD = (r'(?m)^[ \t]*(?:@override\s+)?(?:(final)\s+)?(?!(?:final|late|static|var)\b)'
         r'((?:Function|[\w$.]+(?:\s*<[^;=]*>)?\??(?:\s+Function)?)(?:\s*<[^;=()]*>)?(?:\([^;=]*\)\??)?)\s+%s;')


def convert(t):
    """(new text, lines of the rewritten headers): every class with one plain constructor gets a primary one."""
    m, edits, lines = mask(t), [], set()

    def cut(a, b):
        edits.append((a, b, '\n' * t.count('\n', a, b)))

    for h in HEADER.finditer(m):
        name, o, at = h.group(2), h.end() - 1, h.end(3)
        end = closing(m, o)
        if end is None:
            continue
        body = m[o + 1:end]
        ctors = list(re.finditer(r'(?m)^[ \t]*(const\s+)?%s\s*(\.\s*\w+\s*)?\(' % re.escape(name), body))
        if not ctors and re.search(r'\bextends\s+(?:\w*State\s*<|_\$)', h.group(4)):
            edits.append((at, at, '()'))
            lines.add(t.count('\n', 0, h.start(2)) + 1)
        if len(ctors) != 1 or ctors[0].group(2) or body[:ctors[0].start()].count('{') != body[:ctors[0].start()].count('}'):
            continue
        k = ctors[0]
        po = o + k.end()
        pc = closing(m, po)
        if pc is None or m[pc + 1:pc + 2] != ';' or re.search(r'//|/\*|\'\'\'', t[po:pc]):
            continue                    # a body, an initializer list or a comment: left as it is
        if re.search(r'@(?!override\b)\w+(?:\([^()]*\))?\s*(?:late\s+)?final\b', body):
            continue                    # an annotated field, such as Hive's
        gone = []

        def field(p):
            f = [x for x in re.finditer(FIELD % re.escape(p.group(1)), body) if body[:x.start()].count('{') == body[:x.start()].count('}')]
            gone.append(f[0] if len(f) == 1 else None)
            return '%s %s %s' % ('final' if f[0].group(1) else 'var', t[o + 1 + f[0].start(2):o + 1 + f[0].end(2)], p.group(1)) if len(f) == 1 else ''

        params = ' '.join(re.sub(r'\bthis\.(\w+)', field, t[po + 1:pc]).split())
        if None in gone:
            continue
        if k.group(1):
            edits.append((h.end(1), h.end(1), ' const'))
        edits.append((at, at, '(' + re.sub(r',\s*([}\])])', r'\1', params).rstrip(', ') + ')'))
        cut(o + 1 + k.start(), pc + 2)
        for f in gone:
            cut(o + 1 + f.start(), o + 1 + f.end())
        lines.add(t.count('\n', 0, h.start(2)) + 1)
    for a, b, new in sorted(edits, key=lambda e: e[:2], reverse=True):
        t = t[:a] + new + t[b:]
    return t, lines


def rewrite(src, dst):
    """Copy a project with its classes rewritten: {(file, line of a rewritten header)}."""
    out = set()
    for base, dirs, names in os.walk(src):
        dirs[:] = [d for d in dirs if d not in ('.dart_tool', 'build', '.gradle')]
        for n in names:
            a = os.path.join(base, n)
            rel = os.path.relpath(a, src)
            b = os.path.join(dst, rel)
            os.makedirs(os.path.dirname(b), exist_ok=True)
            if not n.endswith('.dart') or n.endswith(('.g.dart', '.freezed.dart')):
                shutil.copyfile(a, b)
                continue
            with open(a, encoding='utf-8', newline='') as fh:
                old = fh.read()
            new, lines = convert(old)
            assert new.count('\n') == old.count('\n'), rel
            out |= {(rel.replace(os.sep, '/'), i) for i in lines}
            with open(b, 'w', encoding='utf-8', newline='') as fh:
                fh.write(new)
    return out


# ---------------------------------------------------------------- the comparison
def review_candidates(script, project):
    files = [os.path.relpath(os.path.join(b, n), project) for b, _d, names in os.walk(project) for n in names if n.endswith('.dart')]
    with tempfile.NamedTemporaryFile('w', suffix='.txt') as fh:
        fh.write('\n'.join(sorted(files)) + '\n')
        fh.flush()
        p = subprocess.run([sys.executable, '-I', script, 'grep', project, fh.name, '999', '1'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    out, rule = [], None
    for line in p.stdout.decode('utf-8').split('\n'):
        m = re.match(r'\s*\[CANDIDATE\] (\S+)', line)
        rule = m.group(1) if m else rule
        m = re.match(r'\s+(\S+\.dart)(?::(\d+))?\s', line)
        if m and rule:
            out.append((rule, 'candidate', m.group(1).replace(os.sep, '/'), int(m.group(2) or 0)))
    return collections.Counter(out) if p.returncode == 0 else None


def findings(script, project):
    if script.endswith('heuristics.py'):
        return review_candidates(script, project)
    p = subprocess.run([sys.executable, '-I', script, project, '--json'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        d = json.loads(p.stdout.decode('utf-8'))
    except ValueError:
        return None
    out = [(f['id'], f['severity'], f['file'], f['line']) for k in ('findings', 'violations', 'smells') for f in d.get(k) or []]
    if script.endswith('arch_check.py'):
        out += [('role', '%s/%s' % (f['layer'], f['role']), f['file'], 0) for f in d['files']]
        out.append(('profile', d['profile']['presentation'], '', 0))
    out += [('unit', f['role'], f['file'], 0) for f in d.get('units') or []]
    return collections.Counter(out)


def differences(old, new, headers):
    """Findings that only one copy has. One that moved to a class header, together with its field, is the same finding."""
    lost, extra = list((old - new).elements()), []
    for f in (new - old).elements():
        twin = next((x for x in lost if x[:3] == f[:3]), None) if (f[2], f[3]) in headers else None
        if twin:
            lost.remove(twin)
        else:
            extra.append(f)
    return ['missed %s %s %s:%d' % f for f in sorted(lost)] + ['new %s %s %s:%d' % f for f in sorted(extra)]


def source_of(path, name):
    with open(path, encoding='utf-8') as fh:
        m = re.search(r'(?ms)^def %s\(.*?(?=^\S)' % name, fh.read())
    return m.group(0).strip() if m else None


def main():
    skills = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(ROOT, 'skills')
    failed = 0

    def report(ok, name, details=()):
        nonlocal failed
        failed += not ok
        print(('PASS ' if ok else 'FAIL ') + name)
        for x in details:
            print('    ' + x)

    tmp = os.path.realpath(tempfile.mkdtemp(prefix='primary.'))
    try:
        jobs, headers = [], {}
        for skill, script in CHECKERS:
            own = os.path.join(ROOT, 'skills', skill, 'tests', 'fixtures')
            for src in [os.path.join(own, x) for x in sorted(os.listdir(own))] + [os.path.join(ROOT, 'tests', 'fixtures', 'class_rules')]:
                fx = os.path.basename(src)
                dst = os.path.join(tmp, skill, fx)
                if os.path.isfile(os.path.join(src, 'pubspec.yaml')):
                    headers[(skill, fx)] = rewrite(src, dst)
                    jobs += [(skill, script, fx, src), (skill, script, fx, dst)]
        with ThreadPoolExecutor(min(8, os.cpu_count() or 2)) as ex:
            results = list(ex.map(lambda j: findings(os.path.join(skills, j[0], 'scripts', j[1]), j[3]), jobs))
        by_skill = collections.OrderedDict()
        for (skill, _script, fx, _dir), old, new in zip(jobs[::2], results[::2], results[1::2]):
            n = by_skill.setdefault(skill, [0, 0, []])
            n[0] += len(headers[(skill, fx)])
            if old is None or new is None:
                n[2].append('%s: the checker printed no report' % fx)
                continue
            n[1] += sum(old.values())
            n[2] += ['%s: %s' % (fx, x) for x in differences(old, new, headers[(skill, fx)])]
        for skill, (classes, total, diff) in by_skill.items():
            report(classes > 0 and total > 0 and not diff,
                   '%s: same report with primary constructors (%d classes, %d findings and roles)' % (skill, classes, total), diff)

        copies = collections.defaultdict(lambda: collections.defaultdict(list))
        for base, _dirs, names in os.walk(skills):
            for n in names:
                if n.endswith('.py') and os.path.basename(base) == 'scripts':
                    for fn in SHARED:
                        src = source_of(os.path.join(base, n), fn)
                        if src:
                            copies[fn][src].append(n)
        for fn in SHARED:
            groups = sorted(copies[fn].values(), key=len, reverse=True)
            report(len(groups) == 1, '%s() is the same in every script that has it (%d)' % (fn, sum(map(len, groups))),
                   ['differs in %s' % ', '.join(sorted(g)) for g in groups[1:]])

        version = ''
        if shutil.which('dart'):
            p = subprocess.run(['dart', '--version'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            version = (re.search(r'(\d+\.\d+)\.\d+', p.stdout.decode('utf-8', 'replace')) or [''])[0]
        if version and tuple(map(int, version.split('.')[:2])) >= MIN_DART:
            p = subprocess.run(['dart', 'format', '--output=none', '--language-version=latest', tmp],
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            bad = set(re.findall(r'line \d+, column \d+ of (\S+\.dart)', p.stdout.decode('utf-8', 'replace')))
            report(not bad, 'the rewritten classes are valid Dart %s' % version, sorted(bad)[:10])
        else:
            print('SKIP the rewritten classes are valid Dart (needs dart %d.%d)' % MIN_DART)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
