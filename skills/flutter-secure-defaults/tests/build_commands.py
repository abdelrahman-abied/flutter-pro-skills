"""SEC-012 on build commands of every shape: run by run.sh with the checker's path. Each case is one CI or build file
and the lines that must be reported."""
import json
import os
import subprocess
import sys
import tempfile

STEP = 'jobs:\n  build:\n    steps:\n'
CASES = [
    ('a folded block with the flag on the sixth line', '.github/workflows/folded.yml', STEP + '''\
      - name: Build
        run: >-
          flutter build appbundle
          --release
          --flavor production
          -t lib/main_production.dart
          --build-number 42
          --dart-define-from-file=config/production.json
          --obfuscate
          --split-debug-info=build/symbols
''', []),
    ('a folded block without the flag', '.github/workflows/folded_bad.yml', STEP + '''\
      - run: >
          flutter build appbundle
          --release
          --flavor production
          -t lib/main_production.dart
          --build-number 42
      - run: echo --obfuscate
''', [5]),
    ('a value on a line of its own in a folded block', '.github/workflows/folded_value.yml', STEP + '''\
      - run: >
          flutter build apk --target-platform
          android-arm,android-arm64
          --flavor
          production
          --obfuscate
''', []),
    ('a plain value over several lines', '.github/workflows/plain.yml', STEP + '''\
      - run: flutter build ipa
          --release
          --flavor production
          --export-options-plist ios/ExportOptions.plist
          --build-number 42
          --obfuscate
        env:
          CI: true
''', []),
    ('a list of flags, with values and a comment', '.gitlab-ci.yml', '''\
build:
  command: flutter build apk
  args:
    - --release
    - --flavor
    - production
    # the store wants one APK per ABI
    - --split-per-abi
    - --build-number=42
    - --obfuscate
''', []),
    ('args in a literal block', 'codemagic.yaml', '''\
build:
  command: flutter build apk
  args: |
    --release
    --flavor=production
    --split-per-abi
    --build-number=42
    --obfuscate
''', []),
    ('the flag of the next step is not this command\'s', '.github/workflows/next_step.yml', STEP + '''\
      - run: flutter build apk --release
      - run: |
          flutter build appbundle \\
            --obfuscate \\
            --split-debug-info=build/symbols
''', [4]),
    ('the flag of the next step\'s args is not this command\'s', '.circleci/config.yml', '''\
steps:
  - command: flutter build apk
  - args: --obfuscate
    command: flutter build ipa
''', [2, 4]),
    ('a literal block: each line is a command', '.github/workflows/literal.yml', STEP + '''\
      - run: |
          if [ "$DEPLOY" = true ]; then
            flutter build apk --release
            flutter build ipa --obfuscate --split-debug-info=build/symbols
          fi
''', [6]),
    ('two commands on one line', 'scripts/both.sh', '''\
flutter build apk --release && flutter build ipa --obfuscate --split-debug-info=build/symbols
flutter build apk --debug && flutter build ipa --release
flutter build apk --obfuscate --split-debug-info=build/symbols | tee build.log
''', [1, 2]),
    ('separators inside a substitution, an expression or quotes', 'scripts/substitution.sh', '''\
flutter build apk --build-number $(git rev-list HEAD | wc -l) --obfuscate
flutter build apk --flavor ${{ inputs.flavor || 'production' }} --obfuscate
flutter build apk --dart-define="NAME=a;b" --obfuscate
flutter build apk --build-number `git rev-list HEAD | wc -l` --obfuscate
flutter build apk --build-number $(git rev-list HEAD | wc -l) --release
''', [5]),
    ('a commented-out flag', 'scripts/commented.sh', '''\
flutter build apk \\
  --release \\
  --flavor production \\
  --split-per-abi
# --obfuscate
flutter build ipa --release # --obfuscate
# flutter build ipa --release
''', [1, 6]),
    ('a long command with backslashes', 'Makefile', '''\
release:
\tflutter build apk \\
\t\t--release \\
\t\t--flavor production \\
\t\t--split-per-abi \\
\t\t--build-number 42 \\
\t\t--obfuscate
\tflutter build ipa --release
''', [8]),
    ('strings joined in Ruby', 'fastlane/Fastfile', '''\
lane :release do
  sh "flutter build ipa --release " \\
     "--flavor production " \\
     "--build-number 42 " \\
     "--export-options-plist ios/ExportOptions.plist " \\
     "--obfuscate"
end
''', []),
]


def main(check):
    failed = False
    with tempfile.TemporaryDirectory() as root:
        with open(os.path.join(root, 'pubspec.yaml'), 'w') as f:
            f.write('name: build_commands\n')
        for _name, rel, text, _want in CASES:
            path = os.path.join(root, rel)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, 'w') as f:
                f.write(text)
        out = subprocess.run([sys.executable, '-I', check, root, '--json'], stdout=subprocess.PIPE, check=True, timeout=60).stdout
    findings = json.loads(out.decode('utf-8'))['findings']
    for name, rel, _text, want in CASES:
        got = sorted(f['line'] for f in findings if f['file'] == rel and f['id'] == 'SEC-012')
        print('%s SEC-012 %s%s' % ('PASS' if got == want else 'FAIL', name, '' if got == want else ': want %s, got %s' % (want, got)))
        failed = failed or got != want
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
