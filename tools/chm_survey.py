import sys, os, re, collections, io
# Survey an extracted CHM: per page title, tables, images, scripts, broken local links; TOC targets.
# usage: chm_survey.py <extracted dir> <toc.tsv> <out report>
root, toc, outp = sys.argv[1], sys.argv[2], sys.argv[3]
out = io.open(outp, 'w', encoding='utf-8')
BS = chr(92)


def rd(p):
    b = open(p, 'rb').read()
    for enc in ('utf-8', 'cp949'):
        try: return b.decode(enc), enc
        except UnicodeDecodeError: pass
    return b.decode('cp949', errors='replace'), 'cp949?'


pages = []; encs = collections.Counter(); per = collections.defaultdict(collections.Counter)
broken = []; scripts = []; external = collections.Counter(); objects = []
for dp, dn, fn in os.walk(root):
    for f in fn:
        p = os.path.join(dp, f); rel = os.path.relpath(p, root).replace(BS, '/')
        top = rel.split('/')[0]
        per[top]['files'] += 1; per[top][os.path.splitext(f)[1].lower()] += 1
        if not f.lower().endswith(('.htm', '.html')): continue
        t, enc = rd(p); encs[enc] += 1
        title = re.search(r'<title>(.*?)</title>', t, re.S | re.I)
        ntab = len(re.findall(r'<table', t, re.I)); nimg = len(re.findall(r'<img', t, re.I))
        text = re.sub(r'<[^>]+>', ' ', re.sub(r'<(script|style)[^>]*>.*?</\1>', ' ', t, flags=re.S | re.I))
        text = re.sub(r'&nbsp;|\s+', ' ', text)
        nums = len(re.findall(r'\d+(?:\.\d+)?', text))
        per[top]['tables'] += ntab; per[top]['imgs_in_pages'] += nimg; per[top]['numbers'] += nums
        for s in re.findall(r'<script[^>]*>(.*?)</script>', t, re.S | re.I):
            if s.strip(): scripts.append((rel, s.strip()[:160]))
        for s in re.findall(r'<script[^>]*src\s*=\s*"([^"]+)"', t, re.I): scripts.append((rel, 'src=' + s))
        for o in re.findall(r'<object[^>]*>', t, re.I): objects.append((rel, o[:150]))
        for a in re.findall(r'(?:href|src)\s*=\s*"([^"]+)"', t, re.I):
            if re.match(r'(https?|mailto|ms-its|mk:@|javascript|file):', a, re.I):
                external[a.split('/')[2] if '://' in a else a[:40]] += 1; continue
            if a.startswith('#'): continue
            tgt = os.path.normpath(os.path.join(dp, a.split('#')[0].replace('%20', ' ')))
            if a.split('#')[0] and not os.path.exists(tgt): broken.append((rel, a))
        pages.append((rel, title.group(1).strip() if title else '', ntab, nimg, nums, len(text)))
out.write(f'pages {len(pages)} encodings {dict(encs)}\n\n== per top folder\n')
for top, c in sorted(per.items()):
    out.write(f'{top:10s} files {c["files"]:4d} htm {c[".htm"]:4d} jpg {c[".jpg"]:4d} gif {c[".gif"]:2d} '
              f'tables {c["tables"]:4d} img-tags {c["imgs_in_pages"]:4d} numbers {c["numbers"]:6d}\n')
out.write(f'\n== broken local links {len(broken)}\n')
for r, a in broken[:80]: out.write(f'  {r} -> {a}\n')
out.write(f'\n== external links {dict(external.most_common(20))}\n')
out.write(f'\n== scripts {len(scripts)} (first 15)\n')
for r, s in scripts[:15]: out.write(f'  {r}: {s!r}\n')
out.write(f'\n== objects {len(objects)} (first 10)\n')
for r, s in objects[:10]: out.write(f'  {r}: {s}\n')
miss = []; tocn = 0; inToc = set()
for line in io.open(toc, encoding='utf-8'):
    d, n, l = line.rstrip('\n').split('\t'); tocn += 1; inToc.add(l)
    if not l: miss.append((n, '(no target)')); continue
    if not os.path.exists(os.path.join(root, l)): miss.append((n, l))
out.write(f'\n== TOC entries {tocn}, missing targets {len(miss)}\n')
for n, l in miss: out.write(f'  {n} -> {l}\n')
orphan = [p for p in pages if p[0] not in inToc]
out.write(f'\n== pages not in the TOC {len(orphan)} (first 25)\n')
for p in orphan[:25]: out.write(f'  {p[0]}  "{p[1]}"\n')
imgonly = [p for p in pages if p[2] == 0 and p[3] > 0 and p[4] < 20]
out.write(f'\n== pages that are mostly images (no table, <20 numbers): {len(imgonly)}\n')
for p in imgonly[:25]: out.write(f'  {p[0]}  "{p[1]}" img {p[3]}\n')
tablepages = [p for p in pages if p[2] > 0 and p[4] >= 50]
out.write(f'\n== pages with text tables (>=50 numbers): {len(tablepages)}\n')
out.close(); print('report written')
