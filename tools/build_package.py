# Build the SPart distribution (v1.1 moai spart-0ftk.y7g, v1.2 moai spart-3wpt)
#   python tools/build_package.py            -> dist/SPart-Installer.zip + dist/SPart_Setup.exe + dist/manifest.txt
#   python tools/build_package.py --no-exe   -> zip only
# Run with:  uv run -q --with pefile python tools/build_package.py
#
# The package keeps the layout of the original SPart-Installer.zip (all files at the top level):
#   build/        8 modules (.lsp + .dcl) + SPart.lsp/.dcl + SPPreview.lsp   (CP949, deployed to D:\설계자료\LISP)
#   installer/    install.ps1, uninstall.ps1, README_Install.md
#   package/      install.bat, uninstall.bat, build_exe.bat, SPart_Setup.SED
#   package/docs/ SPart_매뉴얼.md, SPart_사용매뉴얼.pptx, README_*.md
# SPart_Setup.exe is made by Windows IExpress from SPart_Setup.SED inside the staged folder (the same way
# build_exe.bat does it). The exe is never started here: it is checked by reading the CAB and the
# command line stored inside it.
import sys, os, shutil, zipfile, hashlib, subprocess, time, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIST = os.path.join(ROOT, 'dist')
VERSION = 'v1.2'                        # also in package/SPart_Setup.SED and tools/test_package.ps1
STAGE = os.path.join(DIST, f'SPart-Installer-{VERSION}')
DEPLOYED = 'D:\\설계자료\\LISP'

MODULES = [f'{m}.{e}' for m in ('SPPipe', 'SPProfile', 'SPBolt', 'SPTap', 'SPGear', 'SPSprocket',
                                'SPBearing', 'SPChain', 'SPart') for e in ('lsp', 'dcl')] + ['SPPreview.lsp']
# a module never changed since the original package (SPart.dcl) is not in build/ - take it from orig/
SOURCES = ([(os.path.join(ROOT, 'build' if os.path.exists(os.path.join(ROOT, 'build', f)) else 'orig'), f)
            for f in MODULES]
           + [(os.path.join(ROOT, 'installer'), f) for f in ('install.ps1', 'uninstall.ps1', 'README_Install.md')]
           + [(os.path.join(ROOT, 'package'), f) for f in ('install.bat', 'uninstall.bat', 'build_exe.bat',
                                                           'SPart_Setup.SED')])
DOCS = os.path.join(ROOT, 'package', 'docs')
SOURCES += [(DOCS, f) for f in sorted(os.listdir(DOCS))]


def sha(path):
    return hashlib.sha256(open(path, 'rb').read()).hexdigest()


def stage():
    if os.path.isdir(STAGE):
        shutil.rmtree(STAGE)
    os.makedirs(STAGE)
    for folder, name in SOURCES:
        shutil.copy2(os.path.join(folder, name), os.path.join(STAGE, name))
    # the modules in the package must be the files GstarCAD runs on this PC
    diff = [m for m in MODULES if sha(os.path.join(STAGE, m)) != sha(os.path.join(DEPLOYED, m))]
    print(f'staged {len(SOURCES)} files; modules = {DEPLOYED}: {len(MODULES) - len(diff)}/{len(MODULES)}'
          + (f'  DIFFERENT: {diff}' if diff else ''))
    return not diff


def make_zip():
    path = os.path.join(DIST, 'SPart-Installer.zip')
    if os.path.exists(path):
        os.remove(path)
    names = sorted((n for _, n in SOURCES), key=str.lower)
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for n in names:                        # non-ASCII names are stored as UTF-8 (flag 0x800)
            z.write(os.path.join(STAGE, n), n)
    with zipfile.ZipFile(path) as z:
        bad = [i.filename for i in z.infolist() if z.read(i) != open(os.path.join(STAGE, i.filename), 'rb').read()]
        print(f'zip {os.path.getsize(path)} bytes, {len(z.infolist())} entries, read back = staged: '
              f'{len(z.infolist()) - len(bad)}/{len(z.infolist())}')
    return path, not bad


def sed_files():
    files = []
    for line in open(os.path.join(STAGE, 'SPart_Setup.SED'), encoding='ascii'):
        k, _, v = line.strip().partition('=')
        if k.startswith('FILE') and k[4:].isdigit():
            files.append(v)
    return files


def make_exe():
    exe = os.path.join(STAGE, 'SPart_Setup.exe')
    if os.path.exists(exe):
        os.remove(exe)
    r = subprocess.run(['iexpress', '/N', '/Q', 'SPart_Setup.SED'], cwd=STAGE, capture_output=True)
    for _ in range(120):                        # iexpress may return before the file is complete
        if os.path.exists(exe) and os.path.getsize(exe) > 0:
            break
        time.sleep(0.5)
    time.sleep(1.0)
    if not os.path.exists(exe):
        print('IExpress made no exe, exit code', r.returncode, r.stdout[-300:], r.stderr[-300:])
        return None
    out = os.path.join(DIST, 'SPart_Setup.exe')
    if os.path.exists(out):
        os.remove(out)
    shutil.move(exe, out)
    print(f'exe {os.path.getsize(out)} bytes')
    return out


def check_exe(exe):
    import pefile
    pe = pefile.PE(exe)
    res = {}
    for t in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        for e in t.directory.entries:
            if e.name is None:
                continue
            d = e.directory.entries[0].data.struct
            res[str(e.name)] = pe.get_data(d.OffsetToData, d.Size)
    text = lambda k: res.get(k, b'').split(b'\0')[0].decode('mbcs', 'replace')
    print('  RUNPROGRAM :', text('RUNPROGRAM'))
    print('  TITLE      :', text('TITLE'))
    print('  FINISHMSG  :', text('FINISHMSG'))
    ok = text('RUNPROGRAM').lower() == 'cmd /c install.bat'
    tmp = tempfile.mkdtemp(prefix='spart-cab-')
    cab = os.path.join(tmp, 'payload.cab')
    open(cab, 'wb').write(res['CABINET'])
    out = os.path.join(tmp, 'files')
    os.makedirs(out)
    subprocess.run(['expand.exe', cab, '-F:*', out], capture_output=True)
    got = sorted(os.listdir(out))
    want = sorted(sed_files())
    same = [f for f in want if f in got and sha(os.path.join(out, f)) == sha(os.path.join(STAGE, f))]
    print(f'  CAB files {len(got)}, listed in SED {len(want)}, byte-identical to the package {len(same)}/{len(want)}'
          + (f'  extra {sorted(set(got) - set(want))}' if set(got) - set(want) else ''))
    shutil.rmtree(tmp)
    return ok and len(same) == len(want) == len(got)


def main():
    os.makedirs(DIST, exist_ok=True)
    ok = stage()
    zpath, zok = make_zip()
    ok = ok and zok
    exe = None
    if '--no-exe' not in sys.argv:
        exe = make_exe()
        ok = ok and exe is not None and check_exe(exe)
    lines = [f'# SPart {VERSION} package manifest (sha256)', '']
    for _, n in sorted(SOURCES, key=lambda s: s[1].lower()):
        lines.append(f'{sha(os.path.join(STAGE, n))}  {n}')
    lines.append('')
    for p in (zpath, exe):
        if p:
            lines.append(f'{sha(p)}  {os.path.basename(p)}  ({os.path.getsize(p)} bytes)')
    open(os.path.join(DIST, 'manifest.txt'), 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    print('OK' if ok else 'PROBLEM - see above')
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
