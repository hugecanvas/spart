import sys, dlgsim, minilisp as M
# Scripted SPPIPE dialog runs (see dlgsim.py): pick the fitting, the input mode, the sizes (then the schedule, v3.5)
# or type the values, pick the view, and compare the block that would be built.
# usage: pipe_dialogsim.py <dir with SPPipe.lsp + SPPipe.dcl>
D = sys.argv[1]
LSP = open(f'{D}/SPPipe.lsp', encoding='utf-8').read()
DCL = open(f'{D}/SPPipe.dcl', encoding='utf-8').read()


def view(k): return ('pipe_viewtype_ft', 'radio', k)
def pview(k): return ('pipe_viewtype', 'radio', k)          # pipe / sleeve dialog (length box)
def std(): return ('pipe_inputmode', 'radio', 'S')
def custom(*v): return [('pipe_inputmode', 'radio', 'D'), ('pipe_custom', 'edit', dict(zip(('val1', 'val2', 'val3'), v)))]
FT = ('pipe_cat1', 'radio', 'FT')
PIPE = ('pipe_cat1', 'radio', 'P')
def ft(k): return [FT, ('pipe_cat2', 'radio', k)]
def pick(s): return ('pipe_stdlist', 'list', s)
def sch(s): return ('pipe_schlist', 'list', s)

# every schedule the list may show, in list order (SPP first)
ALL = ['SPP', 'SCH20', 'SCH30', 'SCH40', 'SCH60', 'SCH80', 'SCH100', 'SCH120', 'SCH140', 'SCH160', 'SCH5S', 'SCH10S', 'SCH20S']
SMALL = ['SPP', 'SCH40', 'SCH60', 'SCH80', 'SCH160', 'SCH5S', 'SCH10S', 'SCH20S']          # 15A ~ 40A
MID = ['SPP', 'SCH20', 'SCH40', 'SCH60', 'SCH80', 'SCH160', 'SCH5S', 'SCH10S', 'SCH20S']   # 50A ~ 90A

# (title, script, block name, dims (None = not checked), schedule list shown (None = not checked))
CASES = [
    # ---- v3.4 cases, now with the schedule step : SPP keeps the v3.4 block name and thickness ----
    # 40A has no SCH20 (KS D 3562 SCH20 starts at 50A) -> only the schedules both sizes have
    ('concentric reducer 50Ax40A side', ft('RED') + [std(), pick('50A'), pick('40A'), sch('SPP'), view('S2')],
     'RED-50Ax40A-SIDE', [60.5, 3.65, 48.6, 3.25, 76.2], SMALL),
    ('eccentric reducer 300Ax250A front', ft('ERED') + [std(), pick('300A'), pick('250A'), sch('SPP'), view('F')],
     'ERED-300Ax250A-F', [318.5, 7.0, 267.4, 6.4, 203.2], ALL),
    # reducing tee : 6th value = branch thickness (v3.5; v3.4 drew the branch with the run thickness 4.5)
    ('reducing tee 100Ax50A side', ft('RT') + [std(), pick('100A'), pick('50A'), sch('SPP'), view('S2')],
     'RTEE-100Ax50A-SIDE', [114.3, 4.5, 104.8, 60.5, 88.9, 3.65], MID),
    ('reducing tee 300Ax125A side', ft('RT') + [std(), pick('300A'), pick('125A'), sch('SPP'), view('S2')],
     'RTEE-300Ax125A-SIDE', [318.5, 7.0, 254.0, 139.8, 215.9, 4.85],
     ['SPP', 'SCH20', 'SCH40', 'SCH60', 'SCH80', 'SCH120', 'SCH160', 'SCH5S', 'SCH10S', 'SCH20S']),
    ('custom reducer OD 60.3 x 48.3 (auto H)', ft('RED') + custom('60.3', '48.3') + [view('S2')],
     'RED-OD60.3xOD48.3-SIDE', [60.3, None, 48.3, None, 76.2], None),
    ('custom reducing tee 114.3 x 60.3 (auto C, M)', ft('RT') + custom('114.3', '6.0', '60.3') + [view('S2')],
     'RTEE-OD114.3xOD60.3-T6-SIDE', [114.3, 6.0, 104.8, 60.3, 88.9], None),
    ('custom equal tee OD 60.3 (auto C)', ft('TE') + custom('60.3', '3.9', '0') + [view('S2')],
     'TEE-OD60.3-T3.9-C63.5-SIDE', [60.3, 3.9, 63.5], None),
    ('cap 15A side (SPP)', ft('CAP') + [std(), pick('15A'), sch('SPP'), view('S2')], 'CAP-15A-SIDE', [21.7, 2.65, 25.4], SMALL),
    ('90 elbow long 50A front (SPP)', ft('EL90L') + [std(), pick('50A'), sch('SPP'), view('F')], 'EL90L-50A-F', [60.5, 3.65, 76.2], MID),
    # ---- v3.5 schedules : size first, then the schedule ----
    ('pipe 50A SCH40 front L1000', [PIPE, std(), pick('50A'), sch('SCH40'), pview('F')], 'PIPE-50A-SCH40-F-L1000', [60.5, 3.9], MID),
    ('pipe 50A SPP top (v3.4 name)', [PIPE, std(), pick('50A'), sch('SPP'), pview('T2')], 'PIPE-50A-T-L1000', [60.5, 3.65], MID),
    ('pipe 15A SCH160 section', [PIPE, std(), pick('15A'), sch('SCH160'), pview('S2')], 'PIPE-15A-SCH160-S', [21.7, 4.7], SMALL),
    ('pipe 300A SCH140 section', [PIPE, std(), pick('300A'), sch('SCH140'), pview('S2')], 'PIPE-300A-SCH140-S', [318.5, 28.6], ALL),
    ('pipe 200A SCH30 front', [PIPE, std(), pick('200A'), sch('SCH30'), pview('F')], 'PIPE-200A-SCH30-F-L1000', [216.3, 7.0], ALL),
    ('pipe 100A SCH120 section', [PIPE, std(), pick('100A'), sch('SCH120'), pview('S2')], 'PIPE-100A-SCH120-S', [114.3, 11.1],
     ['SPP', 'SCH20', 'SCH40', 'SCH60', 'SCH80', 'SCH120', 'SCH160', 'SCH5S', 'SCH10S', 'SCH20S']),
    ('pipe 175A : not in the schedule standards -> SPP only', [PIPE, std(), pick('175A'), sch('SPP'), pview('S2')],
     'PIPE-175A-S', [190.7, 5.3], ['SPP']),
    ('pipe 225A : SPP only', [PIPE, std(), pick('225A'), sch('SPP'), pview('S2')], 'PIPE-225A-S', [241.8, 6.2], ['SPP']),
    ('sleeve 50A SCH80 (fixed L)', ft('SL') + [std(), pick('50A'), sch('SCH80'), pview('F')], 'SLV-50A-SCH80-F-L100', [60.5, 5.5, 100.0], MID),
    ('90 elbow long 50A SCH80 side', ft('EL90L') + [std(), pick('50A'), sch('SCH80'), view('S2')], 'EL90L-50A-SCH80-SIDE', [60.5, 5.5, 76.2], MID),
    ('90 elbow short 25A SCH5S section', ft('EL90S') + [std(), pick('25A'), sch('SCH5S'), view('T2')], 'EL90S-25A-SCH5S-SEC', [34.0, 1.65, 25.4], SMALL),
    ('45 elbow long 25A SCH10S front', ft('EL45L') + [std(), pick('25A'), sch('SCH10S'), view('F')], 'EL45L-25A-SCH10S-F', [34.0, 2.8, 15.8], SMALL),
    ('45 elbow short 65A SCH20 side', ft('EL45S') + [std(), pick('65A'), sch('SCH20'), view('S2')], 'EL45S-65A-SCH20-SIDE', [76.3, 4.5, 26.3], MID),
    ('180 elbow short 300A SCH160 side', ft('EL180S') + [std(), pick('300A'), sch('SCH160'), view('S2')], 'EL180S-300A-SCH160-SIDE', [318.5, 33.3, 304.8], ALL),
    ('180 elbow long 80A SCH20S front', ft('EL180L') + [std(), pick('80A'), sch('SCH20S'), view('F')], 'EL180L-80A-SCH20S-F', [89.1, 4.0, 114.3], MID),
    ('equal tee 200A SCH30 side', ft('TE') + [std(), pick('200A'), sch('SCH30'), view('S2')], 'TEE-200A-SCH30-SIDE', [216.3, 7.0, 177.8], ALL),
    ('cap 15A SCH160 side', ft('CAP') + [std(), pick('15A'), sch('SCH160'), view('S2')], 'CAP-15A-SCH160-SIDE', [21.7, 4.7, 25.4], SMALL),
    ('reducing tee 100Ax50A SCH40 side (no SCH120 : 50A has none)', ft('RT') + [std(), pick('100A'), pick('50A'), sch('SCH40'), view('S2')],
     'RTEE-100Ax50A-SCH40-SIDE', [114.3, 6.0, 104.8, 60.5, 88.9, 3.9], MID),
    ('reducing tee 25Ax15A SCH160 front', ft('RT') + [std(), pick('25A'), pick('15A'), sch('SCH160'), view('F')],
     'RTEE-25Ax15A-SCH160-F', [34.0, 6.4, 38.1, 21.7, 38.1, 4.7], SMALL),
    ('reducer 300Ax250A SCH160 side', ft('RED') + [std(), pick('300A'), pick('250A'), sch('SCH160'), view('S2')],
     'RED-300Ax250A-SCH160-SIDE', [318.5, 33.3, 267.4, 28.6, 203.2], ALL),
    ('eccentric reducer 100Ax50A SCH10S front', ft('ERED') + [std(), pick('100A'), pick('50A'), sch('SCH10S'), view('F')],
     'ERED-100Ax50A-SCH10S-F', [114.3, 3.0, 60.5, 2.8, 101.6], MID),
    ('reducer 250Ax200A SCH30 section', ft('RED') + [std(), pick('250A'), pick('200A'), sch('SCH30'), view('T2')],
     'RED-250Ax200A-SCH30-SEC', [267.4, 7.8, 216.3, 7.0, 177.8], ALL),
]
bad = 0
for title, script, want_blk, want_dims, want_sch in CASES:
    try:
        st = dlgsim.run(LSP, DCL, 'pipe:rundialogflow', 'pipe:makeblockandinsert', script)
    except Exception as e:
        bad += 1; print(f'FAIL {title}: {type(e).__name__}: {e}'); continue
    if len(st['made']) != 1:
        bad += 1; print(f'FAIL {title}: {len(st["made"])} blocks made, log {st["log"]}'); continue
    blk, pt, vt, dims, L = st['made'][0]
    ok = blk == want_blk and len(dims) == len(want_dims) and all(w is None or abs(d - w) < 1e-6 for d, w in zip(dims, want_dims))
    shown = [x[3] for x in st['log'] if x[0] == 'list' and x[1] == 'pipe_schlist']
    if want_sch is not None and (len(shown) != 1 or shown[0] != want_sch):
        ok = False; print(f'       schedule list {shown} (want {want_sch})')
    lists = '; '.join(f'{x[2]!r}: {x[3]}' for x in st['log'] if x[0] == 'list')
    print(f'{"ok  " if ok else "FAIL"} {title}: {blk} dims {[round(d, 3) for d in dims]}' + ('' if ok else f'  (want {want_blk} {want_dims})'))
    if lists: print(f'       lists {lists}')
    bad += 0 if ok else 1

# ---- the schedule list opens on the schedule picked last (same drawing session), SPP when that one is not offered ----
I = M.new(); I.run(LSP)
seq = [('P 50A SCH80', [PIPE, std(), pick('50A'), sch('SCH80'), pview('S2')], '0', 'PIPE-50A-SCH80-S'),
       ('EL90L 100A (opens on SCH80, row 4 of SPP SCH20 SCH40 SCH60 SCH80 ...)', ft('EL90L') + [std(), pick('100A'), sch('SCH80'), view('S2')], '4', 'EL90L-100A-SCH80-SIDE'),
       ('P 175A (no SCH80 -> opens on SPP)', [PIPE, std(), pick('175A'), sch('SPP'), pview('S2')], '0', 'PIPE-175A-S'),
       ('P 50A (SPP picked last -> opens on SPP)', [PIPE, std(), pick('50A'), sch('SCH10S'), pview('S2')], '0', 'PIPE-50A-SCH10S-S'),
       ('RED 100Ax50A (SCH10S picked last -> opens on it)', ft('RED') + [std(), pick('100A'), pick('50A'), sch('SCH10S'), view('S2')], '7', 'RED-100Ax50A-SCH10S-SIDE')]
for title, script, want_default, want_blk in seq:
    try:
        st = dlgsim.run(LSP, DCL, 'pipe:rundialogflow', 'pipe:makeblockandinsert', script, interp=I)
        got = [d[2] for d in st['listdefaults'] if d[0] == 'pipe_schlist']
        ok = got == [want_default] and st['made'] and st['made'][-1][0] == want_blk
        print(f'{"ok  " if ok else "FAIL"} last schedule kept: {title}: schedule list opened on row {got} (want {want_default}), {st["made"][-1][0] if st["made"] else None}')
    except Exception as e:
        ok = False; print(f'FAIL last schedule kept: {title}: {type(e).__name__}: {e}')
    bad += 0 if ok else 1

# ---- Cancel on the schedule list : no block, no message box, and the remembered schedule stays as it was ----
I = M.new(); I.run(LSP)
cseq = [('P 50A SCH80', [PIPE, std(), pick('50A'), sch('SCH80'), pview('S2')], None, 'PIPE-50A-SCH80-S'),
        ('EL90L 100A, Cancel on the schedule list', ft('EL90L') + [std(), pick('100A'), ('pipe_schlist', 'cancel', None)], None, None),
        ('RED 100Ax50A, Cancel on the schedule list', ft('RED') + [std(), pick('100A'), pick('50A'), ('pipe_schlist', 'cancel', None)], None, None),
        ('P 80A after the cancels (still opens on SCH80, row 4)', [PIPE, std(), pick('80A'), sch('SCH40'), pview('S2')], '4', 'PIPE-80A-SCH40-S')]
for title, script, want_default, want_blk in cseq:
    try:
        st = dlgsim.run(LSP, DCL, 'pipe:rundialogflow', 'pipe:makeblockandinsert', script, interp=I)
        made = st['made'][-1][0] if st['made'] else None
        alerts = [x for x in st['log'] if x[0] == 'alert']
        got = [d[2] for d in st['listdefaults'] if d[0] == 'pipe_schlist']
        ok = made == want_blk and not alerts and (want_default is None or got == [want_default])
        print(f'{"ok  " if ok else "FAIL"} schedule cancel: {title}: block {made} (want {want_blk})'
              + (f', schedule list opened on row {got} (want {want_default})' if want_default else '')
              + (f', alerts {alerts}' if alerts else ''))
    except Exception as e:
        ok = False; print(f'FAIL schedule cancel: {title}: {type(e).__name__}: {e}')
    bad += 0 if ok else 1

# ---- an old SPPipe.dcl (v3.4, no pipe_schlist) : the flow goes on with SPP, the v3.4 thickness ----
# dlgsim's new_dialog accepts any name, so new_dialog is wrapped to fail for the dialog the old DCL does not have
# (dlgsim installs its stubs with I.g.update; the wrapper is put in right after that)
OLD = DCL[:DCL.index('// ---- Schedule')] + DCL[DCL.index('// ---- Custom dimension entry'):]
class OldDclGlobals(dict):
    def update(self, *a, **k):
        super().update(*a, **k)
        f = self.get('new_dialog')
        if f and not getattr(f, 'old_dcl', False):
            w = lambda name, dclid, *x: None if name == 'pipe_schlist' else f(name, dclid, *x)
            w.old_dcl = True
            dict.__setitem__(self, 'new_dialog', w)
try:
    I = M.new(); I.run(LSP); I.g = OldDclGlobals(I.g)
    st = dlgsim.run(LSP, OLD, 'pipe:rundialogflow', 'pipe:makeblockandinsert', [PIPE, std(), pick('80A'), pview('S2')], interp=I)
    blk, dims = (st['made'][0][0], st['made'][0][3]) if st['made'] else (None, None)
    ok = blk == 'PIPE-80A-S' and dims == [89.1, 4.05]
    print(f'{"ok  " if ok else "FAIL"} old DCL without pipe_schlist: {blk} dims {dims} (want PIPE-80A-S [89.1, 4.05])')
except Exception as e:
    ok = False; print(f'FAIL old DCL without pipe_schlist: {type(e).__name__}: {e}')
bad += 0 if ok else 1

n = len(CASES) + len(seq) + len(cseq) + 1
print(f'dialog flow: {n} scripted runs, {bad} failures')
sys.exit(1 if bad else 0)
