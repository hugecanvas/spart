import sys, re
# Parse a CHM table of contents (.hhc sitemap) into (depth, name, local) rows. usage: hhc_tree.py <hhc> <out.tsv>
t = open(sys.argv[1], 'rb').read().decode('cp949', errors='replace')
rows = []; depth = 0
for m in re.finditer(r'<UL>|</UL>|<OBJECT type="text/sitemap">(.*?)</OBJECT>', t, re.S | re.I):
    tok = m.group(0)
    if tok.upper() == '<UL>': depth += 1
    elif tok.upper() == '</UL>': depth -= 1
    else:
        body = m.group(1)
        name = re.search(r'name="Name"\s+value="([^"]*)"', body, re.I)
        loc = re.search(r'name="Local"\s+value="([^"]*)"', body, re.I)
        rows.append((depth, name.group(1) if name else '', loc.group(1) if loc else ''))
with open(sys.argv[2], 'w', encoding='utf-8') as f:
    for d, n, l in rows: f.write(f'{d}\t{n}\t{l}\n')
print('entries', len(rows), 'max depth', max(r[0] for r in rows))
for d, n, l in rows:
    if d <= 2: print('  ' * (d - 1) + n, '   ', l)
