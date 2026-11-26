import sys, math, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# usage: render_spk.py <src dir> <out.png> <label>
src, out, label = sys.argv[1], sys.argv[2], sys.argv[3]
I = M.new(); I.run(open(f'{src}/SPSprocket.lsp', encoding='utf-8').read())
def g(vt, dims): I.ents = []; I.call(I.g['spk:drawbytype'], [vt, dims]); return list(I.ents)
p, dr, N = 12.7, 7.92, 20                  # No40, 20 teeth
dims = [p, dr, N, 10.0, 20.0]
d = p / math.sin(math.pi / N)
lo, hi = d + p * (1 - 1.6 / N) - dr, d + 1.25 * p - dr
D, Da, Df = I.call(I.g['spk:calc'], [dims])
fig, axs = plt.subplots(1, 2, figsize=(9, 4.6), gridspec_kw={'width_ratios': [3, 1.3]})
plot(axs[0], g('F', dims), f'{label}  No40 Z20 front: Da {Da:.2f} (ISO 606 {lo:.2f}~{hi:.2f}), D {D:.2f}, Df {Df:.2f}')
plot(axs[1], g('S2', dims), f'{label} side (b 10, bore 20)')
for ax in axs:
    ax.axhline(hi / 2, color='purple', lw=0.5, ls=':'); ax.axhline(-hi / 2, color='purple', lw=0.5, ls=':')
fig.text(0.01, 0.01, 'purple dotted = ISO 606 da,max', fontsize=7, color='purple')
fig.tight_layout(); fig.savefig(out, dpi=90); print('saved', out)
