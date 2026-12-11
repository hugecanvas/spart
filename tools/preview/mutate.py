# Fault injection for the View Type preview harness ("does the harness catch a broken preview?").
# Each mutation copies src/ to a scratch folder, changes ONE thing a real bug could change (a missing action, a view
# branch drawing the wrong view, preview arguments different from the block's, the temporary block not deleted, a
# wrong colour, a missing note or context, a dialog without the image tile) and runs the harness on the cases of
# the module concerned. Every mutation must make at least one run FAIL; a mutation the harness does not notice is a
# hole in the harness. Supervisor round-2 proposal 1.
#   usage: mutate.py <scratch dir> [<out report.md>]
import sys, os, shutil, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE)); sys.path.insert(0, HERE)
import harness, cases as C

SRC = os.path.join(os.path.dirname(os.path.dirname(HERE)), 'src')

# (id, modules whose cases run, file, old text (must occur exactly once), new text, the bug it stands for)
MUTATIONS = [
    ('pipe-length-action', ['SPPipe'], 'SPPipe.lsp', '(action_tile "length" "(PIPE:Preview)")', '',
     'pipe length box does not refresh the preview'),
    ('bolt-thread-actions', ['SPBolt'], 'SPBolt.lsp', '(action_tile "PT" "(BLT:Preview)")\n      (action_tile "FT" "(BLT:Preview)")', '',
     'partial / full thread buttons do not refresh the preview'),
    ('bolt-length-action', ['SPBolt'], 'SPBolt.lsp', '(action_tile "length" "(BLT:Preview)")', '', 'bolt length box does not refresh'),
    ('chain-length-action', ['SPChain'], 'SPChain.lsp', '(action_tile "length" "(CHN:Preview)")', '', 'chain length box does not refresh'),
    ('profile-length-action', ['SPProfile'], 'SPProfile.lsp', '(action_tile "length" "(STL:Preview)")', '', 'profile length box does not refresh'),
    ('gear-side-action', ['SPGear'], 'SPGear.lsp', '(action_tile "S2" "(GER:Preview)")', '', 'gear Side button does not refresh'),
    ('tap-open-preview', ['SPTap'], 'SPTap.lsp', '      (TAP:Preview)\n      (action_tile "accept"', '      (action_tile "accept"',
     'tap dialog opens without drawing the preview'),
    ('bearing-unit-top-keys', ['SPBearing'], 'SPBearing.lsp', '(action_tile "T2" "(BRG:Preview (list \\"F\\" \\"S2\\" \\"T2\\"))")',
     '(action_tile "T2" "(BRG:Preview (list \\"F\\" \\"S2\\"))")', 'unit bearing Top button looks for the wrong keys'),
    ('bolt-front-side-swapped', ['SPBolt'], 'SPBolt.lsp', '(BLT:HexSide (- k) 0.0 s (= vt "F"))', '(BLT:HexSide (- k) 0.0 s (not (= vt "F")))',
     'hex bolt Front draws 2 flats and Side 3 flats (view branch swapped)'),
    ('bolt-front-is-top', ['SPBolt'], 'SPBolt.lsp', '(defun BLT:DrawHexBolt (vt dims L full / dia pch s k e)\n  (setq dia (nth 0 dims)',
     '(defun BLT:DrawHexBolt (vt dims L full / dia pch s k e)\n  (setq vt (cond ((= vt "F") "T2") ((= vt "T2") "F") (T vt)))\n  (setq dia (nth 0 dims)',
     'hex bolt Front and Top branches exchanged'),
    ('tee-side-is-section', ['SPPipe'], 'SPPipe.lsp', '((= vtype "S2") (PIPE:DrawTeePlan OD C OD C th th))', '((= vtype "S2") (PIPE:DrawPipeSection OD th))',
     'tee Side draws the cross-section'),
    ('elbow-side-is-section', ['SPPipe'], 'SPPipe.lsp', '((= vtype "S2") (PIPE:DrawElbowPlan OD th C (if is45 45.0 90.0)))', '((= vtype "S2") (PIPE:DrawPipeSection OD th))',
     'elbow Side draws the cross-section'),
    ('ucf-top-not-turned', ['SPBearing'], 'SPBearing.lsp', '(defun BRG:DrawUcfTop (dims)\n  (setq *BRG-SWAP* T)', '(defun BRG:DrawUcfTop (dims)\n  (setq *BRG-SWAP* nil)',
     'UCF Top draws the Side profile'),
    ('pipe-preview-length-doubled', ['SPPipe'], 'SPPipe.lsp', '(T (atof (get_tile "length"))))\n            args', '(T (* 2.0 (atof (get_tile "length")))))\n            args',
     'pipe preview uses another length than the block'),
    ('profile-preview-length-plus', ['SPProfile'], 'SPProfile.lsp', 'args (if vt (STL:DrawArgs STL:CurType vt STL:CurDims (atof (get_tile "length")))))',
     'args (if vt (STL:DrawArgs STL:CurType vt STL:CurDims (+ 100.0 (atof (get_tile "length"))))))', 'profile preview uses another length than the block'),
    ('temp-block-not-deleted', ['SPGear', 'SPChain'], 'SPPreview.lsp', "(vl-catch-all-apply 'SPV:DelBlock (list nm))", 'nil',
     'temporary *U block left in the drawing'),
    ('bylayer-colour-grey', ['SPGear', 'SPSprocket'], 'SPPreview.lsp', '(setq *SPV-FG*     7)', '(setq *SPV-FG*     8)', 'lines drawn in the wrong colour'),
    ('bolt-top-note-missing', ['SPBolt'], 'SPBolt.lsp', '("T2" . "Top: head seen along the axis (hexagon)")', '', 'note line empty for hex bolt Top'),
    ('gear-context-missing', ['SPGear'], 'SPGear.lsp', '(setq GER:CurDims dims)       ; 미리보기용', '', 'flow does not hand the size to the preview'),
    ('chain-dcl-no-image', ['SPChain'], 'SPChain.dcl', '    : image { key = "preview"; width = 46; height = 16; color = 0; fixed_width = true; fixed_height = true; }\n', '',
     'dialog without the image tile'),
    ('arc-step-coarse', ['SPGear'], 'SPPreview.lsp', '(setq *SPV-STEP*   (/ pi 36.0))', '(setq *SPV-STEP*   (/ pi 3.0))', 'circles drawn as hexagons (60 deg steps)'),
    ('max-length-too-small', ['SPChain'], 'SPPreview.lsp', '(setq *SPV-MAXLEN* 20000.0)', '(setq *SPV-MAXLEN* 100.0)',
     'preview skipped for ordinary lengths (limit far too small)'),
    # ---- kinds the supervisor injected in round 3 that the harness missed then
    ('bolt-front-note-wrong', ['SPBolt'], 'SPBolt.lsp', '("F" . "Front: hex bolt, 3 flats of the head seen")', '("F" . "Top: head seen along the axis (hexagon)")',
     'hex bolt Front shows the Top note'),
    ('reducer-notes-swapped', ['SPPipe'], 'SPPipe.lsp',
     '\'(("F" . "Front: large end (OD1 ring)") ("S2" . "Side: concentric taper, length H") ("T2" . "Section: small end (OD2 ring)")))',
     '\'(("F" . "Section: small end (OD2 ring)") ("S2" . "Side: concentric taper, length H") ("T2" . "Front: large end (OD1 ring)")))',
     'reducer notes for large and small end swapped'),
    ('bolt-note-only-at-open', ['SPBolt'], 'SPBolt.lsp',
     '  (vl-catch-all-apply \'set_tile (list "pvnote" (BLT:PvNote BLT:CurType vt)))\n  (if (BLT:PvReady)',
     '  (if (not BLT:NoteDone) (progn (setq BLT:NoteDone T) (vl-catch-all-apply \'set_tile (list "pvnote" (BLT:PvNote BLT:CurType vt)))))\n  (if (BLT:PvReady)',
     'bolt note written once when the dialog opens, never changed'),
    ('bolt-redraw-only-on-view-change', ['SPBolt'], 'SPBolt.lsp', '        (SPV:Show "preview" \'BLT:DrawByType args)',
     '        (if (/= vt BLT:LastVt) (progn (setq BLT:LastVt vt) (SPV:Show "preview" \'BLT:DrawByType args)))',
     'bolt preview redrawn only when the view changes (length / thread ignored)'),
    ('bolt-drawargs-ignore-length', ['SPBolt'], 'SPBolt.lsp', '(list stype vt dims L (BLT:IsFull stype (nth 0 dims) (nth 1 dims) L fullReq))',
     '(list stype vt dims 30.0 (BLT:IsFull stype (nth 0 dims) (nth 1 dims) 30.0 fullReq))', 'typed bolt length ignored by preview and block alike'),
    ('pipe-reason-line-missing', ['SPPipe'], 'SPPipe.lsp', '        (vl-catch-all-apply \'set_tile (list "error" (if why why "")))', '',
     'pipe dialog does not say why the preview is blank'),
    # the "blind depth 1e6" case is left out of this one : with the bug back, that case would really draw a hole
    # 1 km deep (interpreter loop guard, very large memory); the "L 30000 then blind 15" case catches the bug
    ('tap-depth-from-length-box', ['SPTap'], 'SPTap.lsp', '(setq depth (if blind (TAP:DrillDepth engage (nth 1 dims) (nth 2 dims)) L))', '(setq depth L)',
     'tap size check uses the through length box for blind holes (round 3 product bug)', ['MC M10 blind depth 1e6 (preview skipped)']),
]

# memory safety (2026-11-14 a run was stopped by the system for low memory): stop before a mutation when the PC has
# less than MIN_FREE_MB free, or when this process grew past MAX_RSS_MB
MIN_FREE_MB, MAX_RSS_MB = 2048, 1536


def memory_ok():
    try:
        import psutil
    except ImportError:
        return True, 'psutil not installed - memory not checked'
    free = psutil.virtual_memory().available / 1048576; rss = psutil.Process().memory_info().rss / 1048576
    return free >= MIN_FREE_MB and rss <= MAX_RSS_MB, f'free {free:.0f} MB, this process {rss:.0f} MB'


def main():
    """usage: mutate.py <scratch dir> [<out report.md>] [--module <SPxxx>]  (--module : only that module's mutations,
    so a full run can be split into separate processes)"""
    args = [a for a in sys.argv[1:]]
    only = args[args.index('--module') + 1] if '--module' in args else None
    if only: args = [a for i, a in enumerate(args) if a != '--module' and (i == 0 or args[i - 1] != '--module')]
    work = args[0]; out = args[1] if len(args) > 1 else os.path.join(work, 'mutation.md')
    rows = []
    all_cases = list(C.CASES)
    for m in MUTATIONS:
        mid, mods, fname, old, new, what = m[:6]
        skip = m[6] if len(m) > 6 else []
        if only and mods[0] != only: continue          # each mutation once, under its first module
        ok, mem = memory_ok()
        if not ok:
            print(f'STOP before {mid}: {mem}'); rows.append((mid, what, f'not run - {mem}', 0, 0, 'NOT RUN (memory)')); break
        d = os.path.join(work, mid)
        if os.path.exists(d): shutil.rmtree(d)
        shutil.copytree(SRC, d)
        p = os.path.join(d, fname)
        text = open(p, encoding='utf-8').read()
        n = text.count(old)
        if n != 1:
            rows.append((mid, what, f'old text found {n} times - mutation not applied', 0, 0, 'BAD MUTATION')); continue
        open(p, 'w', encoding='utf-8').write(text.replace(old, new))
        harness.CASES = [c for c in all_cases if c['module'] in mods and c['name'] not in skip]
        t0 = time.time()
        try:
            results, loader, session = harness.run_all(d)
            fails = [r for r in results if r['status'] in ('FAIL', 'ERROR')]
            extra = [l for l in loader if not l['ok']] + [x for x in session if not x['ok']]
            n_fail = len(fails) + len(extra)
            why = '; '.join(sorted({x.split(':')[0][:60] for r in fails for x in r['reasons']}))[:220]
        except Exception as ex:
            n_fail, results, why = 1, [], f'harness stopped: {type(ex).__name__}: {str(ex)[:150]}'
        rows.append((mid, what, why, len(results), n_fail, 'caught' if n_fail else 'NOT CAUGHT'))
        print(f'{mid:30s} runs {len(results):4d} fail {n_fail:4d} {"caught" if n_fail else "NOT CAUGHT"}  {time.time() - t0:.0f}s  {memory_ok()[1]}', flush=True)
    harness.CASES = all_cases
    caught = sum(r[5] == 'caught' for r in rows)
    L = ['# 하네스 결함 주입 시험 (tools/preview/mutate.py)', '',
         f'- {time.strftime("%Y-%m-%d %H:%M")}, 주입 {len(rows)}건: **잡음 {caught} / 놓침 {len(rows) - caught}**',
         '- 각 주입은 src 사본에서 한 곳만 바꾸고 그 모듈 경우만 돌림. 잡음 = 실패(FAIL/ERROR) 한 건 이상', '',
         '| 주입 | 흉내 낸 결함 | 실행 | 실패 | 결과 | 실패 이유 (요약) |', '|---|---|---|---|---|---|']
    for mid, what, why, n, f, res in rows: L.append(f'| {mid} | {what} | {n} | {f} | {res} | {why} |')
    open(out, 'w', encoding='utf-8').write('\n'.join(L) + '\n')
    print(f'caught {caught}/{len(rows)} -> {out}')
    return 0 if caught == len(rows) else 1


if __name__ == '__main__':
    sys.exit(main())
