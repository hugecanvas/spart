# Cases for the SPart View Type preview harness (tools/preview/harness.py).
# A case = how to reach one module's last "View Type" dialog through the real dialog flow (dlgsim script),
# which dialog that is, and optional edits / extra clicks made in it before the view buttons are clicked.
# The harness then runs the case once per view button (that button picked last) and compares the preview
# drawn for it with the block the command would really build.
#
# list picks: first word of the row label, or '#n' = n-th row (0-based) where labels are long.

MODULES = {
    # name: flow function, block maker (replaced by a recorder), draw function, context globals the preview reads
    # (captured for the GstarCAD replay), preview call per view dialog, dialogs with a note line, the variable the
    # view dialog's OK action fills (XXX:Tmp), the expression the flow evaluates after the dialog to get the block's
    # draw arguments (copied from XXX:RunDialogFlow; evaluated in the flow's own context, so the harness learns what
    # OK would build at any moment without asking the preview code), position of the length L in those arguments
    'SPBolt': dict(flow='blt:rundialogflow', make='blt:makeblockandinsert', draw='blt:drawbytype',
                   ctx=['BLT:CurType', 'BLT:CurDims'], call={'blt_viewtype': '(BLT:Preview)'}, note={'blt_viewtype'},
                   tmp='blt:tmp', flowargs='(BLT:DrawArgs stype (car BLT:Tmp) dims (cadr BLT:Tmp) (caddr BLT:Tmp))', lidx=3, typevar='blt:curtype'),
    'SPProfile': dict(flow='stl:rundialogflow', make='stl:makeblockandinsert', draw='stl:drawbytype',
                      ctx=['STL:CurType', 'STL:CurDims'], call={'stl_viewtype': '(STL:Preview)'}, note=set(),
                      tmp='stl:tmp', flowargs='(STL:DrawArgs stype (car STL:Tmp) dims (cadr STL:Tmp))', lidx=3, typevar='stl:curtype'),
    'SPPipe': dict(flow='pipe:rundialogflow', make='pipe:makeblockandinsert', draw='pipe:drawbytype',
                   ctx=['PIPE:CurPtype', 'PIPE:CurFixL', 'PIPE:CurDims'],
                   call={'pipe_viewtype': '(PIPE:Preview)', 'pipe_viewtype_ft': '(PIPE:Preview)'}, note={'pipe_viewtype_ft'},
                   tmp='pipe:tmp', flowargs='(PIPE:DrawArgs ptype (car PIPE:Tmp) dims (cadr PIPE:Tmp))', lidx=3, typevar='pipe:curptype'),
    'SPTap': dict(flow='tap:rundialogflow', make='tap:makeblockandinsert', draw='tap:drawbytype',
                  ctx=['TAP:CurArgs'], call={'tap_viewtype': '(TAP:Preview)'}, note={'tap_viewtype'},
                  tmp='tap:tmp', flowargs='(list TAP:Tmp dims L blind engage chamf hatchOn)', lidx=None, typevar='tap:curtype'),
    'SPGear': dict(flow='ger:rundialogflow', make='ger:makeblockandinsert', draw='ger:drawbytype',
                   ctx=['GER:CurDims'], call={'ger_view': '(GER:Preview)'}, note=set(),
                   tmp='ger:tmp', flowargs='(list GER:Tmp dims)', lidx=None, typevar=None),
    'SPSprocket': dict(flow='spk:rundialogflow', make='spk:makeblockandinsert', draw='spk:drawbytype',
                       ctx=['SPK:CurDims'], call={'spk_view': '(SPK:Preview)'}, note=set(),
                       tmp='spk:tmp', flowargs='(list SPK:Tmp dims)', lidx=None, typevar=None),
    'SPBearing': dict(flow='brg:rundialogflow', make='brg:makeblockandinsert', draw='brg:drawbytype',
                      ctx=['BRG:CurKind', 'BRG:CurDims'],
                      call={'brg_view': '(BRG:Preview (list "F" "S2"))', 'brg_view_ucp': '(BRG:Preview (list "F" "S2" "T2"))'}, note=set(),
                      tmp='brg:tmp', flowargs='(list kind BRG:Tmp dims)', lidx=None, typevar='brg:curkind'),
    'SPChain': dict(flow='chn:rundialogflow', make='chn:makeblockandinsert', draw='chn:drawbytype',
                    ctx=['CHN:CurDims'], call={'chn_view': '(CHN:Preview)'}, note=set(),
                    tmp='chn:tmp', flowargs='(CHN:DrawArgs (car CHN:Tmp) dims (cadr CHN:Tmp))', lidx=2, typevar=None),
}

# dialogs that show why the preview is blank in their error tile (the others with a note line use the note)
REASON_IN_ERROR = {'blt_viewtype', 'stl_viewtype', 'pipe_viewtype', 'chn_view'}
MAXLEN = 20000.0
MSG_LONG = 'No preview: over 20 m (block made as typed)'
MSG_LEN = 'Length L must be greater than 0.'

# expected note line under the preview, written here separately from the LISP on purpose (a swapped or stale
# note in BLT:PvNote / PIPE:PvNote shows up as a difference). (module, item, view) -> text
_SEC = 'Section: pipe cross-section (ring)'
NOTES = {
    ('SPBolt', 'HB', 'F'): 'Front: hex bolt, 3 flats of the head seen', ('SPBolt', 'HB', 'S2'): 'Side: turned 30 deg, 2 flats of the head',
    ('SPBolt', 'HB', 'T2'): 'Top: head seen along the axis (hexagon)',
    ('SPBolt', 'HN', 'F'): 'Front: hex nut, 3 flats seen', ('SPBolt', 'HN', 'S2'): 'Side: turned 30 deg, 2 flats seen',
    ('SPBolt', 'HN', 'T2'): 'Top: along the axis (hexagon + thread)',
    ('SPBolt', 'WB', 'F'): 'Front: socket head bolt, side (round head)', ('SPBolt', 'WB', 'T2'): 'Top: round head with the hex socket',
    ('SPBolt', 'FW', 'F'): 'Front: flat washer seen edge-on (thickness)', ('SPBolt', 'FW', 'T2'): 'Top: washer face (inner + outer circle)',
    ('SPBolt', 'SW', 'F'): 'Front: spring washer seen edge-on', ('SPBolt', 'SW', 'T2'): 'Top: washer face (ring with the split)',
}
for _t in ('EL90L', 'EL90S'):
    NOTES.update({('SPPipe', _t, 'F'): 'Front: one opening (circle) + the other leg', ('SPPipe', _t, 'S2'): 'Side: 90 deg bend profile', ('SPPipe', _t, 'T2'): _SEC})
for _t in ('EL45L', 'EL45S'):
    NOTES.update({('SPPipe', _t, 'F'): 'Front: opening seen as an ellipse + the leg', ('SPPipe', _t, 'S2'): 'Side: 45 deg bend profile', ('SPPipe', _t, 'T2'): _SEC})
for _t in ('EL180L', 'EL180S'):
    NOTES.update({('SPPipe', _t, 'F'): 'Front: both openings seen from the end', ('SPPipe', _t, 'S2'): 'Side: U-bend (180 deg) profile', ('SPPipe', _t, 'T2'): _SEC})
for _t in ('TE', 'RT'):
    NOTES.update({('SPPipe', _t, 'F'): 'Front: branch opening (circle) + run pipe', ('SPPipe', _t, 'S2'): 'Side: run + branch profile',
                  ('SPPipe', _t, 'T2'): 'Section: run pipe cross-section'})
NOTES.update({('SPPipe', 'CAP', 'F'): 'Front: cap seen from the open end (ring)', ('SPPipe', 'CAP', 'S2'): 'Side: dome profile, length E',
              ('SPPipe', 'RED', 'F'): 'Front: large end (OD1 ring)', ('SPPipe', 'RED', 'S2'): 'Side: concentric taper, length H',
              ('SPPipe', 'RED', 'T2'): 'Section: small end (OD2 ring)',
              ('SPPipe', 'ERED', 'F'): 'Front: large end (OD1 ring)', ('SPPipe', 'ERED', 'S2'): 'Side: eccentric taper (flat side), length H',
              ('SPPipe', 'ERED', 'T2'): 'Section: small end (OD2 ring)'})


def extent(module, args):
    """how big the drawing gets - written apart from SPV:Extent / TAP:PvExtent: the largest number in the block's
    draw arguments; chain : also 10 x pitches; tap : the depth really drawn (blind = drill depth), x 4 with hatching"""
    def mx(x):
        if isinstance(x, list): return max([mx(v) for v in x] or [0.0])
        return abs(x) if isinstance(x, (int, float)) and not isinstance(x, bool) else 0.0
    if module == 'SPTap':
        vt, dims, L, blind, engage, chamf, hatch = args
        depth = (engage + 3.0 * dims[1] + 0.3 * dims[2]) if blind else (L or 0.0)
        return max(mx(dims), (4.0 if hatch else 1.0) * depth)
    e = mx(args)
    if module == 'SPChain' and args[2]: e = max(e, 10.0 * args[2] / args[1][0])
    return e


# the view buttons of each View Type dialog (the harness checks this equals the DCL radio group)
VIEWKEYS = {'blt_viewtype': ['F', 'S2', 'T2'], 'stl_viewtype': ['F', 'S2', 'T2'], 'pipe_viewtype': ['F', 'S2', 'T2'],
            'pipe_viewtype_ft': ['F', 'S2', 'T2'], 'tap_viewtype': ['S2', 'T2'], 'ger_view': ['F', 'S2'],
            'spk_view': ['F', 'S2'], 'brg_view': ['F', 'S2'], 'brg_view_ucp': ['F', 'S2', 'T2'], 'chn_view': ['T2', 'S2']}


def case(module, name, steps, dialog, edits=None, pre=None, kind='std', views=None):
    """kind: 'std' | 'custom' (typed dimensions) | 'blocked' (invalid input: the preview must be empty and OK must
    not close the dialog) | 'toolong' (length over *SPV-MAXLEN*: the preview is skipped, OK still builds the block).
    views: test only these view buttons (default: all of the dialog)."""
    return dict(module=module, name=name, steps=steps, dialog=dialog, edits=edits or {}, pre=pre or [], kind=kind, views=views)


def pipe(ptype, *sizes, sch='SPP'):
    """sizes, then the schedule (v3.5 : the list after the size lists; SPP = the v3.4 thickness)"""
    s = [('pipe_cat1', 'radio', 'P')] if ptype == 'P' else [('pipe_cat1', 'radio', 'FT'), ('pipe_cat2', 'radio', ptype)]
    return s + [('pipe_inputmode', 'radio', 'S')] + [('pipe_stdlist', 'list', z) for z in sizes] + [('pipe_schlist', 'list', sch)]


def pipe_custom(ptype, **vals):
    return [('pipe_cat1', 'radio', 'FT'), ('pipe_cat2', 'radio', ptype), ('pipe_inputmode', 'radio', 'D'), ('pipe_custom', 'edit', vals)]


def blt(st, size='M10'): return [('blt_cat', 'radio', st), ('blt_inputmode', 'radio', 'S'), ('blt_stdlist', 'list', size)]
def stl(st, row): return [('stl_cat', 'radio', st), ('stl_inputmode', 'radio', 'S'), ('stl_stdlist', 'list', f'#{row}')]
def tap(st, row, hole=None):
    return [('tap_cat', 'radio', st), ('tap_inputmode', 'radio', 'S'), ('tap_stdlist', 'list', f'#{row}'), hole or ('tap_hole', 'edit', {})]
def brg_ball(series, size): return [('brg_cat', 'radio', 'BALL'), ('brg_series', 'radio', series), ('brg_inputmode', 'radio', 'S'), ('brg_stdlist', 'list', size)]
def brg_unit(u, size): return [('brg_cat', 'radio', 'UNIT'), ('brg_unittype', 'radio', u), ('brg_inputmode', 'radio', 'S'), ('brg_stdlist', 'list', size)]
def chn(no='No.40'): return [('chn_inputmode', 'radio', 'S'), ('chn_chainlist', 'list', no)]
def ger(mod='2', **dims): return [('ger_inputmode', 'radio', 'S'), ('ger_modlist', 'list', mod), ('ger_dims', 'edit', dims)]
def spk(no='No.40', **dims): return [('spk_inputmode', 'radio', 'S'), ('spk_chainlist', 'list', no), ('spk_dims', 'edit', dims)]
def bltc(st, **vals): return [('blt_cat', 'radio', st), ('blt_inputmode', 'radio', 'D'), ('blt_custom', 'edit', vals)]
def stlc(st, **vals): return [('stl_cat', 'radio', st), ('stl_inputmode', 'radio', 'D'), ('stl_custom', 'edit', vals)]
def unitc(u, *v): return [('brg_cat', 'radio', 'UNIT'), ('brg_unittype', 'radio', u), ('brg_inputmode', 'radio', 'D'),
                          ('brg_unitcustom', 'edit', {f'u{i + 1}': x for i, x in enumerate(v)})]
def thru(**more): return ('tap_hole', 'edit', dict(BLIND='0', THRU='1', **more))


CASES = [
    # ================= round 1 =================
    # ---- SPBolt : hex bolt / nut / socket bolt / washers (Side is only for the hexagon items) ----
    # M10 L30 : b = 26 >= L - run-out -> the module draws a full thread by itself (supervisor round 1, finding 2)
    case('SPBolt', 'HB M10 L30 (auto full)', blt('HB'), 'blt_viewtype'),
    case('SPBolt', 'HB M10 L12 (auto full)', blt('HB'), 'blt_viewtype', edits={'length': '12'}),
    case('SPBolt', 'HN M10', blt('HN'), 'blt_viewtype'),
    case('SPBolt', 'WB M10 L30 (auto full)', blt('WB'), 'blt_viewtype'),
    case('SPBolt', 'FW M10', blt('FW'), 'blt_viewtype'),
    case('SPBolt', 'SW M10', blt('SW'), 'blt_viewtype'),
    # ---- SPProfile : one size of each section, default length 1000 and one shorter ----
    case('SPProfile', 'AN row 5', stl('AN', 5), 'stl_viewtype'),
    case('SPProfile', 'CH row 3', stl('CH', 3), 'stl_viewtype'),
    case('SPProfile', 'HB row 5', stl('HB', 5), 'stl_viewtype'),
    case('SPProfile', 'HB row 5 L=300', stl('HB', 5), 'stl_viewtype', edits={'length': '300'}),
    case('SPProfile', 'IB row 3', stl('IB', 3), 'stl_viewtype'),
    case('SPProfile', 'SQ row 10', stl('SQ', 10), 'stl_viewtype'),
    # ---- SPPipe : pipe, sleeve and every fitting ----
    case('SPPipe', 'P 50A L1000', pipe('P', '50A'), 'pipe_viewtype'),
    case('SPPipe', 'P 50A L=300', pipe('P', '50A'), 'pipe_viewtype', edits={'length': '300'}),
    case('SPPipe', 'SL 50A (fixed L)', pipe('SL', '50A'), 'pipe_viewtype'),
    case('SPPipe', 'EL90L 50A', pipe('EL90L', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL90S 50A', pipe('EL90S', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL45L 50A', pipe('EL45L', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL45S 50A', pipe('EL45S', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL180L 50A', pipe('EL180L', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL180S 50A', pipe('EL180S', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'TE 50A', pipe('TE', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RT 100Ax50A', pipe('RT', '100A', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'CAP 50A', pipe('CAP', '50A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RED 100Ax80A', pipe('RED', '100A', '80A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'ERED 100Ax80A', pipe('ERED', '100A', '80A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'custom RED OD60.3xOD48.3', pipe_custom('RED', val1='60.3', val2='48.3'), 'pipe_viewtype_ft', kind='custom'),
    # ---- SPTap ----
    case('SPTap', 'MC M10 blind', tap('MC', 5), 'tap_viewtype'),
    case('SPTap', 'MC M10 through', tap('MC', 5, ('tap_hole', 'radio', 'THRU')), 'tap_viewtype'),
    case('SPTap', 'MF M10x1.25 blind', tap('MF', 1), 'tap_viewtype'),
    case('SPTap', 'G1/2 blind', tap('G', 3), 'tap_viewtype'),
    case('SPTap', 'Rc1/2 blind', tap('RC', 3), 'tap_viewtype'),
    # ---- SPGear / SPSprocket ----
    case('SPGear', 'm2 z20 b20', ger(), 'ger_view'),
    case('SPSprocket', 'No.40 Z20', spk(), 'spk_view'),
    # ---- SPBearing : ball + three unit types ----
    case('SPBearing', 'BALL 6205', brg_ball('62', '6205'), 'brg_view'),
    case('SPBearing', 'UCP205', brg_unit('UCP', 'UCP205'), 'brg_view_ucp'),
    case('SPBearing', 'UCF205', brg_unit('UCF', 'UCF205'), 'brg_view_ucp'),
    case('SPBearing', 'UCFL205', brg_unit('UCFL', 'UCFL205'), 'brg_view_ucp'),
    case('SPBearing', 'UCP206 (v3.5 J/A fix)', brg_unit('UCP', 'UCP206'), 'brg_view_ucp'),
    # ---- SPChain ----
    case('SPChain', 'No.40 L300', chn(), 'chn_view'),
    case('SPChain', 'No.40 L=150', chn(), 'chn_view', edits={'length': '150'}),

    # ================= round 2 : supervisor round-1 proposals (most pre-run in scratch by the supervisor) =================
    case('SPBolt', 'HB M10 L60 PT (real partial)', blt('HB'), 'blt_viewtype', edits={'length': '60'}),
    case('SPBolt', 'HB M10 L60 FT', blt('HB'), 'blt_viewtype', edits={'length': '60'}, pre=['FT']),
    case('SPBolt', 'HB M10 L60 PT->FT->PT', blt('HB'), 'blt_viewtype', edits={'length': '60'}, pre=['FT', 'PT']),
    case('SPBolt', 'WB M10 L60 PT', blt('WB'), 'blt_viewtype', edits={'length': '60'}),
    case('SPBolt', 'HB M3 L10', blt('HB', 'M3'), 'blt_viewtype', edits={'length': '10'}),
    case('SPBolt', 'HB M30 L200', blt('HB', 'M30'), 'blt_viewtype', edits={'length': '200'}),
    case('SPBolt', 'HB M30 L300 (b=2d+25)', blt('HB', 'M30'), 'blt_viewtype', edits={'length': '300'}),
    case('SPBolt', 'SW M3', blt('SW', 'M3'), 'blt_viewtype'),
    case('SPProfile', 'AN unequal row 43 (125x75x7)', stl('AN', 43), 'stl_viewtype', edits={'length': '500'}),
    case('SPProfile', 'SQ rect row 53 (50x20x1.6)', stl('SQ', 53), 'stl_viewtype', edits={'length': '200'}),
    case('SPProfile', 'HB row 42 (900x300) L=300', stl('HB', 42), 'stl_viewtype', edits={'length': '300'}),
    case('SPProfile', 'AN row 0 (25x25x3) L=6000', stl('AN', 0), 'stl_viewtype', edits={'length': '6000'}),
    case('SPPipe', 'P 15A L1000', pipe('P', '15A'), 'pipe_viewtype'),
    case('SPPipe', 'P 300A L1000', pipe('P', '300A'), 'pipe_viewtype'),
    case('SPPipe', 'P 50A L=6000', pipe('P', '50A'), 'pipe_viewtype', edits={'length': '6000'}),
    case('SPPipe', 'EL45L 300A', pipe('EL45L', '300A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'TE 15A', pipe('TE', '15A'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RT 300Ax125A', pipe('RT', '300A', '125A'), 'pipe_viewtype_ft'),
    case('SPTap', 'MC M10 blind HATCH', tap('MC', 5, ('tap_hole', 'edit', {'HATCH': '1'})), 'tap_viewtype'),
    case('SPTap', 'MC M10 blind no chamfer', tap('MC', 5, ('tap_hole', 'edit', {'CHAMF': '0'})), 'tap_viewtype'),
    case('SPTap', 'MC M10 through HATCH', tap('MC', 5, thru(HATCH='1')), 'tap_viewtype'),
    case('SPTap', 'MC M3 blind', tap('MC', 0), 'tap_viewtype'),
    case('SPTap', 'MC M36 blind', tap('MC', 15), 'tap_viewtype'),
    case('SPTap', 'MF M10x1.25 through', tap('MF', 1, thru()), 'tap_viewtype'),
    case('SPTap', 'G1/2 through', tap('G', 3, thru()), 'tap_viewtype'),
    case('SPTap', 'Rc1/2 through', tap('RC', 3, thru()), 'tap_viewtype'),
    case('SPTap', 'MC M10 depth typed 12', tap('MC', 5, ('tap_hole', 'edit', {'EAUTO': '0', 'ECUSTOM': '1', 'engage': '12'})), 'tap_viewtype'),
    case('SPGear', 'm2 z20 b20 bore 20', ger(bore='20'), 'ger_view'),
    case('SPGear', 'm0.5 z100 b5', ger('0.5', teeth='100', face='5'), 'ger_view'),
    case('SPGear', 'm20 z12 b200', ger('20', teeth='12', face='200'), 'ger_view'),
    case('SPSprocket', 'No.40 Z20 bore 20', spk(bore='20'), 'spk_view'),
    case('SPSprocket', 'No.140 Z60', spk('No.140', teeth='60'), 'spk_view'),
    case('SPSprocket', 'No.25 Z9', spk('No.25', teeth='9'), 'spk_view'),
    case('SPBearing', 'BALL 6000', brg_ball('60', '6000'), 'brg_view'),
    case('SPBearing', 'BALL 6310', brg_ball('63', '6310'), 'brg_view'),
    case('SPBearing', 'UCP218', brg_unit('UCP', 'UCP218'), 'brg_view_ucp'),
    case('SPBearing', 'UCF218', brg_unit('UCF', 'UCF218'), 'brg_view_ucp'),
    case('SPBearing', 'UCFL218', brg_unit('UCFL', 'UCFL218'), 'brg_view_ucp'),
    case('SPChain', 'No.40 L=12.7 (one pitch)', chn(), 'chn_view', edits={'length': '12.7'}),
    case('SPChain', 'No.40 L=100 (not a pitch multiple)', chn(), 'chn_view', edits={'length': '100'}),
    case('SPChain', 'No.40 L=2000', chn(), 'chn_view', edits={'length': '2000'}),
    case('SPChain', 'No.140 L=300', chn('No.140'), 'chn_view'),

    # ================= round 2 : typed dimensions (custom input) in every module =================
    case('SPBolt', 'custom HB d12 P1.75 s19 k8 L50', bltc('HB', val1='12', val2='1.75', val3='19', val4='8'), 'blt_viewtype', edits={'length': '50'}, kind='custom'),
    case('SPBolt', 'custom HN d12 P1.75 s18 m10.8', bltc('HN', val1='12', val2='1.75', val3='18', val4='10.8'), 'blt_viewtype', kind='custom'),
    case('SPBolt', 'custom WB d10 P1.5 dk16 k10 s8 t5 L40', bltc('WB', val1='10', val2='1.5', val3='16', val4='10', val5='8', val6='5'),
         'blt_viewtype', edits={'length': '40'}, kind='custom'),
    case('SPBolt', 'custom FW 10.5x20x2', bltc('FW', val1='10.5', val2='20', val3='2'), 'blt_viewtype', kind='custom'),
    case('SPBolt', 'custom SW 10.2x18.4x2.5', bltc('SW', val1='10.2', val2='18.4', val3='2.5'), 'blt_viewtype', kind='custom'),
    case('SPProfile', 'custom AN 50x50x6', stlc('AN', val1='50', val2='50', val3='6'), 'stl_viewtype', kind='custom'),
    case('SPProfile', 'custom CH 150x75x6.5x10', stlc('CH', val1='150', val2='75', val3='6.5', val4='10'), 'stl_viewtype', kind='custom'),
    case('SPProfile', 'custom HB 200x200x8x12', stlc('HB', val1='200', val2='200', val3='8', val4='12'), 'stl_viewtype', kind='custom'),
    case('SPProfile', 'custom IB 200x100x7x10', stlc('IB', val1='200', val2='100', val3='7', val4='10'), 'stl_viewtype', kind='custom'),
    case('SPProfile', 'custom SQ 100x50x3.2', stlc('SQ', val1='100', val2='50', val3='3.2'), 'stl_viewtype', kind='custom'),
    case('SPPipe', 'custom P OD60.5 t3.65 L500', [('pipe_cat1', 'radio', 'P'), ('pipe_inputmode', 'radio', 'D'), ('pipe_custom', 'edit', {'val1': '60.5', 'val2': '3.65'})],
         'pipe_viewtype', edits={'length': '500'}, kind='custom'),
    case('SPPipe', 'custom SL OD60.5 t3.65 L150', pipe_custom('SL', val1='60.5', val2='3.65', val3='150'), 'pipe_viewtype', kind='custom'),
    case('SPPipe', 'custom EL90L OD60.5 t3.65 C auto', pipe_custom('EL90L', val1='60.5', val2='3.65', val3='0'), 'pipe_viewtype_ft', kind='custom'),
    case('SPPipe', 'custom EL180L OD60.5 t3.65 R auto', pipe_custom('EL180L', val1='60.5', val2='3.65', val3='0'), 'pipe_viewtype_ft', kind='custom'),
    case('SPPipe', 'custom TE OD60.3 t3.9 C auto', pipe_custom('TE', val1='60.3', val2='3.9', val3='0'), 'pipe_viewtype_ft', kind='custom'),
    case('SPPipe', 'custom RT 114.3 t6 x 60.3', pipe_custom('RT', val1='114.3', val2='6.0', val3='60.3'), 'pipe_viewtype_ft', kind='custom'),
    case('SPPipe', 'custom CAP OD60.5 t3.65 E auto', pipe_custom('CAP', val1='60.5', val2='3.65', val3='0'), 'pipe_viewtype_ft', kind='custom'),
    case('SPPipe', 'custom ERED OD114.3xOD60.5', pipe_custom('ERED', val1='114.3', val2='60.5'), 'pipe_viewtype_ft', kind='custom'),
    case('SPTap', 'custom d10 p1.5 drill 8.5', [('tap_cat', 'radio', 'MC'), ('tap_inputmode', 'radio', 'D'),
                                                ('tap_custom', 'edit', {'val1': '10', 'val2': '1.5', 'val3': '8.5'}), ('tap_hole', 'edit', {})], 'tap_viewtype', kind='custom'),
    case('SPGear', 'custom m3 z20 b20', [('ger_inputmode', 'radio', 'D'), ('ger_dims', 'edit', {'modval': '3'})], 'ger_view', kind='custom'),
    case('SPSprocket', 'custom p15.875 dr10.16 Z20 (dialog defaults)', [('spk_inputmode', 'radio', 'D'), ('spk_dims', 'edit', {})], 'spk_view', kind='custom'),
    case('SPBearing', 'custom BALL 25x52x15', [('brg_cat', 'radio', 'BALL'), ('brg_series', 'radio', '62'), ('brg_inputmode', 'radio', 'D'),
                                              ('brg_custom', 'edit', {'val1': '25', 'val2': '52', 'val3': '15'})], 'brg_view', kind='custom'),
    case('SPBearing', 'custom UCP d25 L140 A38 N13 H36.5 B34.1', unitc('UCP', '25', '140', '38', '13', '36.5', '34.1'), 'brg_view_ucp', kind='custom'),
    case('SPBearing', 'custom UCF d25 L95 J70 N12 A27 A2 16', unitc('UCF', '25', '95', '70', '12', '27', '16'), 'brg_view_ucp', kind='custom'),
    case('SPBearing', 'custom UCFL d25 L130 H68 N16 J99 A27', unitc('UCFL', '25', '130', '68', '16', '99', '27'), 'brg_view_ucp', kind='custom'),
    case('SPChain', 'custom chain (dialog defaults, No.50 size)', [('chn_inputmode', 'radio', 'D'), ('chn_custom', 'edit', {})], 'chn_view', kind='custom'),

    # ================= round 2 : invalid length - the preview must be empty and OK must not close the dialog =================
    case('SPBolt', 'HB M10 length 0', blt('HB'), 'blt_viewtype', edits={'length': '0'}, kind='blocked', views=['F', 'S2']),
    case('SPProfile', 'HB row 5 length 0', stl('HB', 5), 'stl_viewtype', edits={'length': '0'}, kind='blocked', views=['F', 'T2']),
    case('SPPipe', 'P 50A length 0', pipe('P', '50A'), 'pipe_viewtype', edits={'length': '0'}, kind='blocked', views=['F', 'T2']),
    case('SPChain', 'No.40 length 0', chn(), 'chn_view', edits={'length': '0'}, kind='blocked', views=['T2']),

    # ================= round 3 : boundary inputs (supervisor round-2 proposal 5) =================
    case('SPBolt', 'HB M10 L=0.001', blt('HB'), 'blt_viewtype', edits={'length': '0.001'}),
    case('SPBolt', 'HB M10 L=1e6 (over 20 m: preview skipped)', blt('HB'), 'blt_viewtype', edits={'length': '1e6'}, kind='toolong', views=['F', 'S2']),
    case('SPBolt', 'HB M10 L=26 (b = L)', blt('HB'), 'blt_viewtype', edits={'length': '26'}),
    case('SPBolt', 'HB M10 length -5', blt('HB'), 'blt_viewtype', edits={'length': '-5'}, kind='blocked', views=['F']),
    case('SPBolt', 'HB M10 length abc', blt('HB'), 'blt_viewtype', edits={'length': 'abc'}, kind='blocked', views=['F']),
    case('SPBolt', 'HB M10 length blank', blt('HB'), 'blt_viewtype', edits={'length': ''}, kind='blocked', views=['S2']),
    case('SPPipe', 'P 50A L=1e6 (over 20 m: preview skipped)', pipe('P', '50A'), 'pipe_viewtype', edits={'length': '1e6'}, kind='toolong', views=['F', 'T2']),
    case('SPPipe', 'P 50A L=20000 (longest previewed)', pipe('P', '50A'), 'pipe_viewtype', edits={'length': '20000'}, views=['F']),
    case('SPChain', 'No.40 L=1e6 (over 20 m: preview skipped)', chn(), 'chn_view', edits={'length': '1e6'}, kind='toolong', views=['T2']),
    case('SPPipe', 'P 50A length abc', pipe('P', '50A'), 'pipe_viewtype', edits={'length': 'abc'}, kind='blocked', views=['F']),
    case('SPProfile', 'HB row 5 length -1', stl('HB', 5), 'stl_viewtype', edits={'length': '-1'}, kind='blocked', views=['T2']),
    case('SPChain', 'No.40 L=5 (shorter than one pitch)', chn(), 'chn_view', edits={'length': '5'}),
    case('SPChain', 'No.40 length blank', chn(), 'chn_view', edits={'length': ''}, kind='blocked', views=['T2']),
    case('SPPipe', 'custom RT branch = run 114.3', pipe_custom('RT', val1='114.3', val2='6.0', val3='114.3'), 'pipe_viewtype_ft', kind='custom'),
    case('SPGear', 'm2 z20 bore 34 (root circle 35)', ger(bore='34'), 'ger_view'),
    # tap depth : blind holes are drawn to the drill depth from the engagement, not to the through length box
    case('SPTap', 'MC M10 blind depth 1e6 (preview skipped)', tap('MC', 5, ('tap_hole', 'edit', {'EAUTO': '0', 'ECUSTOM': '1', 'engage': '1e6'})),
         'tap_viewtype', kind='toolong'),
    case('SPTap', 'MC M10 through L 30000 typed, then blind 15', tap('MC', 5, ('tap_hole', 'edit', {'BLIND': '1', 'THRU': '0', 'length': '30000',
                                                                                                'EAUTO': '0', 'ECUSTOM': '1', 'engage': '15'})), 'tap_viewtype'),

    # ================= SPPipe v3.5 : schedule after the size (wall thickness of the chosen schedule) =================
    case('SPPipe', 'P 50A SCH80 L1000', pipe('P', '50A', sch='SCH80'), 'pipe_viewtype'),
    case('SPPipe', 'P 15A SCH160 L300', pipe('P', '15A', sch='SCH160'), 'pipe_viewtype', edits={'length': '300'}),
    case('SPPipe', 'SL 100A SCH10S (fixed L)', pipe('SL', '100A', sch='SCH10S'), 'pipe_viewtype'),
    case('SPPipe', 'EL90L 50A SCH160', pipe('EL90L', '50A', sch='SCH160'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL45S 300A SCH5S', pipe('EL45S', '300A', sch='SCH5S'), 'pipe_viewtype_ft'),
    case('SPPipe', 'EL180L 200A SCH30', pipe('EL180L', '200A', sch='SCH30'), 'pipe_viewtype_ft'),
    case('SPPipe', 'TE 100A SCH120', pipe('TE', '100A', sch='SCH120'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RT 100Ax50A SCH40 (branch t 3.9)', pipe('RT', '100A', '50A', sch='SCH40'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RT 25Ax15A SCH160 (thick walls)', pipe('RT', '25A', '15A', sch='SCH160'), 'pipe_viewtype_ft'),
    case('SPPipe', 'CAP 15A SCH160 (thick wall, dome)', pipe('CAP', '15A', sch='SCH160'), 'pipe_viewtype_ft'),
    case('SPPipe', 'RED 300Ax250A SCH160', pipe('RED', '300A', '250A', sch='SCH160'), 'pipe_viewtype_ft'),
    case('SPPipe', 'ERED 100Ax80A SCH20S', pipe('ERED', '100A', '80A', sch='SCH20S'), 'pipe_viewtype_ft'),
]
