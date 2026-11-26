import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# usage: render_gear.py <src dir> <out.png> <label>
src, out, label = sys.argv[1], sys.argv[2], sys.argv[3]
I = M.new(); I.run(open(f'{src}/SPGear.lsp', encoding='utf-8').read())
def g(vt, dims): I.ents = []; I.call(I.g['ger:drawbytype'], [vt, dims]); return list(I.ents)
m, z, b, bore = 2.0, 20, 20.0, 15.0
dims = [m, z, b, bore]
fig, axs = plt.subplots(1, 2, figsize=(9, 4.6), gridspec_kw={'width_ratios': [3, 1.6]})
plot(axs[0], g('F', dims), f'{label}  m2 z20 front: da {m*(z+2):.0f}, d {m*z:.0f} (red), df {m*z-2.5*m:.0f}')
plot(axs[1], g('S2', dims), f'{label} side (b 20, bore 15)')
fig.text(0.01, 0.01, 'black = thick, green = thin continuous, red = chain (pitch/centre), yellow = hidden', fontsize=7)
fig.tight_layout(); fig.savefig(out, dpi=90); print('saved', out)
