# One review round of the View Type preview harness.
#   run_round.py <N> [--live] [--lazy] [--src <dir>] [--build <dir>] [--out <dir>]
#   --build <dir> : CP949 files GstarCAD loads in the replay (default ../../build; the final check uses the deployed
#                   folder D:/설계자료/LISP), --lazy : the replay lets the modules find SPPreview.lsp themselves,
#   --out <dir>   : write somewhere else than rounds/round-N (a checker's scratch folder), --label <text> : round name in the report
# -> tools/preview/rounds/round-N/ : report.md, report.json, sheets/*.png, live_cases.lsp,
#    live_vecs.txt + live comparison (with --live : GstarCAD replay through tools/gcad_previewtest.ps1),
#    diff.md (what changed since round N-1). The supervisor's review of the round is kept next to them as review.md.
import sys, os, json, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.dirname(HERE); ROOT = os.path.dirname(TOOLS)
sys.path.insert(0, HERE)
import harness


def arg(name, default):
    return sys.argv[sys.argv.index(name) + 1] if name in sys.argv else default


def main():
    n = int(sys.argv[1])
    src = os.path.abspath(arg('--src', os.path.join(ROOT, 'src')))
    build = os.path.abspath(arg('--build', os.path.join(ROOT, 'build')))
    out = os.path.join(HERE, 'rounds', f'round-{n}')
    out = os.path.abspath(arg('--out', out))
    rc = harness.main([src, out, '--live-build', build, '--round', arg('--label', str(n))] + (['--lazy'] if '--lazy' in sys.argv else []))
    if '--live' in sys.argv:
        ps = os.path.join(TOOLS, 'gcad_previewtest.ps1')
        # 1) the build (or deployed) lsp + dcl, 2) the same lsp with the original DCL files (no preview tile)
        for name in ('live', 'compat'):
            r = subprocess.run(['powershell', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ps,
                                '-Cases', os.path.join(out, f'{name}_cases.lsp'), '-Vecs', os.path.join(out, f'{name}_vecs.txt')],
                               capture_output=True, text=True, encoding='cp949', errors='replace')
            print(name, r.stdout.strip()); print(r.stderr.strip()) if r.stderr.strip() else None
        harness.add_live(out)
    prev = os.path.join(HERE, 'rounds', f'round-{n - 1}', 'report.json')
    lines = [f'# round {n} - 이전 라운드와 달라진 것', '']
    cur = json.load(open(os.path.join(out, 'report.json'), encoding='utf-8'))
    if os.path.exists(prev):
        old = {(r['module'], r['case'], r['view']): r['status'] for r in json.load(open(prev, encoding='utf-8'))['results']}
        new = {(r['module'], r['case'], r['view']): r['status'] for r in cur['results']}
        for k in sorted(set(old) | set(new)):
            if old.get(k) != new.get(k): lines.append(f'- {" / ".join(k)}: {old.get(k, "(없음)")} -> {new.get(k, "(없음)")}')
        if len(lines) == 2: lines.append('- 결과 상태가 바뀐 경우 없음')
    else:
        lines.append('- 첫 라운드')
    open(os.path.join(out, 'diff.md'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    print('\n'.join(lines))
    return rc


if __name__ == '__main__':
    sys.exit(main())
