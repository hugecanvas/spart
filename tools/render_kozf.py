import sys, minilisp as M
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from render_lib import plot
# before/after of the unit-bearing table fix (spart-kozf): usage render_kozf.py <old src dir> <new src dir> <out.png>
old, new, out = sys.argv[1:4]
def load(d):
    I = M.new(); I.run(open(f'{d}/SPBearing.lsp', encoding='utf-8').read()); return I
def g(I, kind, vt, dims): I.ents = []; I.call(I.g['brg:drawbytype'], [kind, vt, dims]); return list(I.ents)
def row(I, tv, nm): return [r for r in I.g[tv] if r[0] == nm][0][1:]
cases = [('UCP', '*brg-ucp*', 'UCP206', 'F', 'Front  J, slot'), ('UCP', '*brg-ucp*', 'UCP206', 'S2', 'Side  A'),
         ('UCF', '*brg-ucf*', 'UCF209', 'F', 'Front  N'), ('UCFL', '*brg-ucfl*', 'UCFL217', 'F', 'Front  N')]
fig, axs = plt.subplots(2, 4, figsize=(18, 8))
for r, (lab, d) in enumerate([('v3.4', old), ('v3.5', new)]):
    I = load(d)
    for c, (kind, tv, nm, vt, what) in enumerate(cases):
        dims = row(I, tv, nm)
        plot(axs[r][c], g(I, kind, vt, dims), f'{lab} {nm} {what}\n{dims}')
for c in range(4): axs[1][c].sharex(axs[0][c]); axs[1][c].sharey(axs[0][c])
fig.tight_layout(); fig.savefig(out, dpi=72); print('saved', out)
