import re, sys, glob, os
# Radio-dialog key check: every (XXX:RunChoiceDialog dclid "dlg" (list "k" ...) ...) call must list exactly
# the radio_button keys that dialog "dlg" has in the module's DCL. A key missing from the LISP list can be
# clicked but is never read back (FindSelected only looks at the listed keys) -> silently becomes the default.
# usage: dlgkeys.py <dir with *.lsp + *.dcl>


def strip_comments(t):
    # drop ;... to the end of the line when the ; is outside a string (line numbers stay the same)
    out = []
    for ln in t.split('\n'):
        q = False; esc = False; cut = len(ln)
        for i, ch in enumerate(ln):
            if esc: esc = False; continue
            if ch == '\\': esc = True; continue
            if ch == '"': q = not q
            elif ch == ';' and not q: cut = i; break
        out.append(ln[:cut])
    return '\n'.join(out)


src = sys.argv[1] if len(sys.argv) > 1 else 'src'
bad = 0; n = 0
for lsp in sorted(glob.glob(os.path.join(src, '*.lsp'))):
    dcl = lsp[:-4] + '.dcl'
    if not os.path.exists(dcl): continue
    L = strip_comments(open(lsp, encoding='utf-8').read()); D = open(dcl, encoding='utf-8').read()
    dlgs = {}
    for m in re.finditer(r'^(\w+)\s*:\s*dialog\s*\{', D, re.M):
        depth, i = 0, m.end() - 1
        while True:
            if D[i] == '{': depth += 1
            elif D[i] == '}':
                depth -= 1
                if depth == 0: break
            i += 1
        dlgs[m.group(1)] = re.findall(r'radio_button\s*\{\s*key\s*=\s*"([^"]+)"', D[m.end():i])
    calls = len(re.findall(r'RunChoiceDialog\s+dclid\s+"', L))
    found = 0
    for m in re.finditer(r'RunChoiceDialog\s+dclid\s+"(\w+)"\s*\(list((?:\s+"[^"]*")+)\s*\)', L):
        n += 1; found += 1
        keys = re.findall(r'"([^"]*)"', m.group(2)); want = dlgs.get(m.group(1))
        line = L[:m.start()].count('\n') + 1
        if want is None: print(f'?? {os.path.basename(lsp)}:{line} dialog {m.group(1)} not in DCL'); bad += 1; continue
        miss = [k for k in want if k not in keys]; extra = [k for k in keys if k not in want]
        if miss or extra:
            bad += 1; print(f'FAIL {os.path.basename(lsp)}:{line} {m.group(1)}: DCL keys not read back {miss}, listed but not in DCL {extra}')
        else: print(f'ok   {os.path.basename(lsp)}:{line} {m.group(1)} {len(keys)} keys')
    if found != calls:   # a call whose key list is not a plain (list "..." ...) is not checked - say so
        bad += 1; print(f'FAIL {os.path.basename(lsp)}: {calls} RunChoiceDialog calls but only {found} with a readable key list')
print(f'dialog key check: {n} radio dialogs, {bad} failures')
