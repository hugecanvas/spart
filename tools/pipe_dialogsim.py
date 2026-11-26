import sys, dlgsim
# Scripted SPPIPE dialog runs (see dlgsim.py): pick the fitting, the input mode, the sizes or type the values,
# pick the view, and compare the block that would be built. usage: pipe_dialogsim.py <dir with SPPipe.lsp + SPPipe.dcl>
D = sys.argv[1]
LSP = open(f'{D}/SPPipe.lsp', encoding='utf-8').read()
DCL = open(f'{D}/SPPipe.dcl', encoding='utf-8').read()


def view(k): return ('pipe_viewtype_ft', 'radio', k)
def std(): return ('pipe_inputmode', 'radio', 'S')
def custom(*v): return [('pipe_inputmode', 'radio', 'D'), ('pipe_custom', 'edit', dict(zip(('val1', 'val2', 'val3'), v)))]
FT = ('pipe_cat1', 'radio', 'FT')
def ft(k): return [FT, ('pipe_cat2', 'radio', k)]
def pick(s): return ('pipe_stdlist', 'list', s)

CASES = [
    ('concentric reducer 50Ax40A side', ft('RED') + [std(), pick('50A'), pick('40A'), view('S2')],
     'RED-50Ax40A-SIDE', [60.5, 3.65, 48.6, 3.25, 76.2]),
    ('eccentric reducer 300Ax250A front', ft('ERED') + [std(), pick('300A'), pick('250A'), view('F')],
     'ERED-300Ax250A-F', [318.5, 7.0, 267.4, 6.4, 203.2]),
    ('reducing tee 100Ax50A side', ft('RT') + [std(), pick('100A'), pick('50A'), view('S2')],
     'RTEE-100Ax50A-SIDE', [114.3, 4.5, 104.8, 60.5, 88.9]),
    ('reducing tee 300Ax125A side', ft('RT') + [std(), pick('300A'), pick('125A'), view('S2')],
     'RTEE-300Ax125A-SIDE', [318.5, 7.0, 254.0, 139.8, 215.9]),
    ('custom reducer OD 60.3 x 48.3 (auto H)', ft('RED') + custom('60.3', '48.3') + [view('S2')],
     'RED-OD60.3xOD48.3-SIDE', [60.3, None, 48.3, None, 76.2]),
    ('custom reducing tee 114.3 x 60.3 (auto C, M)', ft('RT') + custom('114.3', '6.0', '60.3') + [view('S2')],
     'RTEE-OD114.3xOD60.3-T6-SIDE', [114.3, 6.0, 104.8, 60.3, 88.9]),
    ('custom equal tee OD 60.3 (auto C)', ft('TE') + custom('60.3', '3.9', '0') + [view('S2')],
     'TEE-OD60.3-T3.9-C63.5-SIDE', [60.3, 3.9, 63.5]),
    ('cap 15A side (unchanged)', ft('CAP') + [std(), pick('15A'), view('S2')], 'CAP-15A-SIDE', [21.7, 2.65, 25.4]),
    ('90 elbow long 50A front (unchanged)', ft('EL90L') + [std(), pick('50A'), view('F')], 'EL90L-50A-F', [60.5, 3.65, 76.2]),
]
bad = 0
for title, script, want_blk, want_dims in CASES:
    try:
        st = dlgsim.run(LSP, DCL, 'pipe:rundialogflow', 'pipe:makeblockandinsert', script)
    except Exception as e:
        bad += 1; print(f'FAIL {title}: {type(e).__name__}: {e}'); continue
    if len(st['made']) != 1:
        bad += 1; print(f'FAIL {title}: {len(st["made"])} blocks made, log {st["log"]}'); continue
    blk, pt, vt, dims, L = st['made'][0]
    ok = blk == want_blk and len(dims) == len(want_dims) and all(w is None or abs(d - w) < 1e-6 for d, w in zip(dims, want_dims))
    lists = '; '.join(f'{x[2]!r}: {x[3]}' for x in st['log'] if x[0] == 'list')
    print(f'{"ok  " if ok else "FAIL"} {title}: {blk} dims {[round(d, 3) for d in dims]}' + ('' if ok else f'  (want {want_blk} {want_dims})'))
    if lists: print(f'       lists {lists}')
    bad += 0 if ok else 1
print(f'dialog flow: {len(CASES)} scripted runs, {bad} failures')
