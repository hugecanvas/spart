import sys, dlgsim
# Scripted SPCHAIN dialog runs (see dlgsim.py). usage: chain_dialogsim.py <dir with SPChain.lsp + SPChain.dcl>
D = sys.argv[1]
LSP = open(f'{D}/SPChain.lsp', encoding='utf-8').read()
DCL = open(f'{D}/SPChain.dcl', encoding='utf-8').read()
STD = ('chn_inputmode', 'radio', 'S')
CUS = ('chn_inputmode', 'radio', 'D')
def pick(no): return ('chn_chainlist', 'list', f'No.{no}')
# the view dialog opens with Side selected and length 300, the custom dialog with the No.50 values

CASES = [
    ('No.40 section', [STD, pick('40'), ('chn_view', 'radio', 'S2')], 'CHN-No40-SEC', [12.7, 7.92, 3.97, 12.0, 7.95, 1.5, 16.5]),
    ('No.140 section', [STD, pick('140'), ('chn_view', 'radio', 'S2')], 'CHN-No140-SEC', [44.45, 25.4, 12.71, 42.2, 25.4, 5.6, 53.8]),
    ('No.80 side L 300 (default length)', [STD, pick('80'), ('chn_view', 'radio', 'T2')], 'CHN-No80-L300', [25.4, 15.88, 7.94, 24.1, 15.88, 3.2, 32.5]),
    ('custom (dialog defaults = No.50) section', [CUS, ('chn_custom', 'edit', {}), ('chn_view', 'radio', 'S2')],
     'CHN-P15.875-R10.16-D5.09-H15-W9.53-T2-PL20.6-SEC', [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6]),
    ('custom side keeps the v1 name', [CUS, ('chn_custom', 'edit', {}), ('chn_view', 'radio', 'T2')],
     'CHN-P15.875-R10.16-D5.09-H15-L300', [15.875, 10.16, 5.09, 15.0, 9.53, 2.0, 20.6]),
    ('custom pin too short is refused', [CUS, ('chn_custom', 'edit', {'pinlen': '15'})], None, 'Pin length must be at least b1 + 4T'),
]
bad = 0
for title, script, want_blk, want in CASES:
    try:
        st = dlgsim.run(LSP, DCL, 'chn:rundialogflow', 'chn:makeblockandinsert', script)
    except RuntimeError as e:
        if want_blk is None and isinstance(want, str) and want in str(e):
            print(f'ok   {title}: dialog stayed open with "{str(e).split("error tile = ")[-1]}"'); continue
        bad += 1; print(f'FAIL {title}: {e}'); continue
    if want_blk is None:
        bad += 1; print(f'FAIL {title}: accepted, made {st["made"]}'); continue
    if len(st['made']) != 1:
        bad += 1; print(f'FAIL {title}: {len(st["made"])} blocks made'); continue
    blk, vt, dims, L = st['made'][0]
    ok = blk == want_blk and len(dims) == len(want) and all(abs(d - w) < 1e-6 for d, w in zip(dims, want))
    print(f'{"ok  " if ok else "FAIL"} {title}: {blk} dims {dims}' + ('' if ok else f'  (want {want_blk} {want})'))
    bad += 0 if ok else 1
print(f'chain dialog flow: {len(CASES)} scripted runs, {bad} failures')
