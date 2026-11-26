import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
src, out = sys.argv[1], sys.argv[2]
I = M.new(); I.run(open(f'{src}/SPTap.lsp', encoding='utf-8').read())
def g(*a): I.ents = []; I.call(I.g['tap:drawbytype'], list(a)); return list(I.ents)
rc = [r for r in I.g['*tap-rc*'] if r[0] == 'Rc1/2'][0]
rcd = [rc[2], 25.4 / rc[1], rc[3]]
eng_rc = I.call(I.g['tap:autoengage'], [rc[2], rc[4]]) if 'tap:autoengage' in I.g else 1.5 * rc[2]
cases = [('M10 blind 15, chamfer+hatch', g('S2', [10, 1.5, 8.5], 30.0, True, 15.0, True, True)),
         ('M10 thru 30, chamfer+hatch', g('S2', [10, 1.5, 8.5], 30.0, None, 15.0, True, True)),
         ('M10 end view', g('T2', [10, 1.5, 8.5], 30.0, True, 15.0, True, None)),
         (f'Rc1/2 blind auto depth {eng_rc:.1f}', g('S2', rcd, 30.0, True, eng_rc, True, True))]
fig, axs = plt.subplots(1, 4, figsize=(18, 4.2))
for ax, (t, e) in zip(axs, cases): plot(ax, e, t)
fig.tight_layout(); fig.savefig(out, dpi=80); print('saved')
