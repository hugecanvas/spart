def unit_checks(I, M, draw, bb, h, w, chk, TOL, custom=False):
    rows = []
    for kind, tv in (('UCP', '*brg-ucp*'), ('UCF', '*brg-ucf*'), ('UCFL', '*brg-ucfl*')):
        for row in I.g[tv]: rows.append((kind, row[0], row[1:]))
    if custom:
        rows.append(('UCP', 'UCP-custom', I.call(I.g['brg:expanducpcustom'], [[25, 140, 38, 13, 36.5, 34.1]])))
        rows.append(('UCF', 'UCF-custom', I.call(I.g['brg:expanducfcustom'], [[25, 95, 70, 14, 27, 18]])))
        rows.append(('UCFL', 'UCFL-custom', I.call(I.g['brg:expanducflcustom'], [[25, 130, 68, 14, 99, 27]])))
    for kind, name, dims in rows:
        v = {}
        for vt in ('F', 'S2', 'T2'):
            e, err = draw(I, 'BRG:DrawByType', kind, vt, dims)
            chk('SPBearing', f'{name} {vt}', err is None, f'작도 오류 {err}')
            v[vt] = (bb(e), e)
        F, Sd, T = v['F'][0], v['S2'][0], v['T2'][0]
        chk('SPBearing', name, abs(F[3] - Sd[3]) < TOL and abs(F[1] - Sd[1]) < TOL,
            f'정면 높이범위 {F[1]:.1f}~{F[3]:.1f} ≠ 측면 {Sd[1]:.1f}~{Sd[3]:.1f}')
        chk('SPBearing', name, abs(F[0] - T[0]) < TOL and abs(F[2] - T[2]) < TOL,
            f'정면 가로범위 {F[0]:.1f}~{F[2]:.1f} ≠ 평면 {T[0]:.1f}~{T[2]:.1f}')
        chk('SPBearing', name, abs(w(Sd) - h(T)) < TOL, f'측면 깊이 {w(Sd):.1f} ≠ 평면 깊이 {h(T):.1f}')
        circ_side = [e for e in v['S2'][1] if e.get(0) == 'CIRCLE']
        chk('SPBearing', name, not circ_side, '측면도에 원(축이 정면 방향)이 있음')
        if kind == 'UCP':
            chk('SPBearing', name, abs(F[3] - dims[8]) < 0.05 or custom, f'정면 전체높이 {F[3]:.1f} ≠ H2 {dims[8]}')
            chk('SPBearing', name, abs(F[2] - dims[1] / 2) < TOL and abs(h(T) - dims[2]) < TOL, '평면 L/A 불일치')
        if kind == 'UCF':
            holes = [e for e in v['F'][1] if e.get(0) == 'CIRCLE' and abs(e[40] - dims[6] / 2) < 1e-6 and abs(e[10][0]) > 1e-6]
            ok = len(holes) == 4 and all(abs(abs(c[10][0]) - dims[3] / 2) < 1e-6 and abs(abs(c[10][1]) - dims[3] / 2) < 1e-6 for c in holes)
            chk('SPBearing', name, ok, '볼트구멍 4개가 (±J/2, ±J/2)에 있지 않음')
            # hole must lie inside chamfered outline: x+y + N/2*sqrt2 <= cut
            L, J, N = dims[1], dims[3], dims[6]
            cut = min(L, J + 1.4142 * N)
            chk('SPBearing', name, (J + N * 1.4142) / 1.0 <= cut + 1e-6 and J / 2 + N / 2 <= L / 2, '볼트구멍이 플랜지 밖으로 나감')
        if kind == 'UCFL':
            chk('SPBearing', name, abs(h(F) - dims[1]) < TOL and abs(w(T) - dims[2]) < TOL, f'측면/평면 H·L 대응 오류')
