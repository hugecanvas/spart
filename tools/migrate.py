import json, subprocess, sys
MAIN = r'C:\Users\이지평\project'; NEW = r'C:\Users\이지평\project\spart'; MS = 'spart-pnii'
def moai(d, *a):
    r = subprocess.run(['moai', '-C', d, *a], capture_output=True, text=True, encoding='utf-8')
    if r.returncode: sys.exit(f'FAIL {a[:3]}: {r.stderr}')
    return r.stdout
def show(i): return json.loads(moai(MAIN, 'show', i, '--json'))
ep = show('project-2f01')
members = json.loads(moai(MAIN, 'show', '-e', 'project-2f01', '--json'))
def notes(row): return [(j['ts'], j.get('text') or j.get('note') or j.get('body')) for j in row.get('journal', []) if j.get('kind') == 'note']
out = moai(NEW, 'add', '--type', 'epic', ep['title'], '-t', ','.join(ep['tags']), f'--body={ep["body"]}', '--milestone', MS, '--json')
new_ep = json.loads(out)['id']; mapping = {ep['id']: new_ep}
for m in sorted(members, key=lambda r: r['created_at']):
    full = show(m['id'])
    a = ['add', full['title'], '-e', new_ep, '-p', str(full['priority']), f'--body={full.get("body","")}', '--json']
    if full.get('tags'): a += ['-t', ','.join(full['tags'])]
    nid = json.loads(moai(NEW, *a))['id']; mapping[m['id']] = nid
    moai(NEW, 'note', nid, f'{m["id"]} 에서 옮겨 옴 (2026-11-13 사용자 지시: LISP 수정건을 새 프로젝트 spart 로 분리)')
    for ts, txt in notes(full):
        if txt: moai(NEW, 'note', nid, f'[{ts[:16]} 원본 메모] {txt}')
    if full['status'] == 'review':
        moai(NEW, 'mv', nid, 'in_progress'); moai(NEW, 'mv', nid, 'review')
    elif full['status'] != 'todo':
        moai(NEW, 'mv', nid, full['status'])
print(json.dumps(mapping, ensure_ascii=False))
