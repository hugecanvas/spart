import sys, math, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
src, out = sys.argv[1], sys.argv[2]
I = M.new(); I.run(open(f'{src}/SPBearing.lsp', encoding='utf-8').read())
def g(kind, vt, dims): I.ents = []; I.call(I.g['brg:drawbytype'], [kind, vt, dims]); return list(I.ents)
names = [('UCP', '*brg-ucp*', 'UCP205'), ('UCF', '*brg-ucf*', 'UCF205'), ('UCFL', '*brg-ucfl*', 'UCFL205')]
fig, axs = plt.subplots(2, 6, figsize=(20, 7), gridspec_kw={'height_ratios': [1, 1]})
for k, (kind, tv, nm) in enumerate(names):
    dims = [r for r in I.g[tv] if r[0] == nm][0][1:]
    c = 2 * k
    plot(axs[0][c], g(kind, 'T2', dims), f'{nm} Top'); axs[0][c + 1].axis('off')
    plot(axs[1][c], g(kind, 'F', dims), f'{nm} Front'); plot(axs[1][c + 1], g(kind, 'S2', dims), f'{nm} Side')
    axs[0][c].sharex(axs[1][c]); axs[1][c + 1].sharey(axs[1][c])
fig.tight_layout(); fig.savefig(out, dpi=75); print('saved')
