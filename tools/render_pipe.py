import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# usage: render_pipe.py <src dir> <out.png> <label>
# EL180L 50A front + side, CAP 15A / 300A side - each version drawn with its own table values
src, out, label = sys.argv[1], sys.argv[2], sys.argv[3]
I = M.new(); I.run(open(f'{src}/SPPipe.lsp', encoding='utf-8').read())
def g(pt, vt, dims): I.ents = []; I.call(I.g['pipe:drawbytype'], [pt, vt, dims, 0.0]); return list(I.ents)
def row(tv, nm): return next(r for r in I.g[tv] if r[0] == nm)
e50 = row('*pipe-elbow-90lr*', '50A')[1:]
c15 = row('*pipe-cap*', '15A')[1:]
c300 = row('*pipe-cap*', '300A')[1:]
fig, axs = plt.subplots(1, 4, figsize=(13, 4.2), gridspec_kw={'width_ratios': [2.2, 2.2, 1.2, 1.6]})
plot(axs[0], g('EL180L', 'F', e50), f'{label} EL180L 50A front (R {e50[2]})')
plot(axs[1], g('EL180L', 'S2', e50), f'{label} EL180L 50A side')
plot(axs[2], g('CAP', 'S2', c15), f'{label} CAP 15A side E {c15[2]}')
plot(axs[3], g('CAP', 'S2', c300), f'{label} CAP 300A side E {c300[2]}')
fig.text(0.01, 0.01, 'black = outline, yellow = hidden, red = centre line', fontsize=7)
fig.tight_layout(); fig.savefig(out, dpi=90); print('saved', out)
