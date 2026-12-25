#!/usr/bin/env python3
"""Tessera FEA: FreeCAD (B-rep) -> Gmsh (C3D10 tets) -> CalculiX -> summary + viewer JSON.

Usage: python3 fea/run.py [case ...]      (no case = all)
Tools: FREECADCMD, GMSH, CCX env vars (commands, may contain spaces).
Material is linear-elastic PETG; results are estimates, not certification.
"""
import json, math, os, re, shlex, subprocess, sys, time
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FEA = os.path.join(ROOT, 'fea')
G = 9.81

# PETG, as printed. E is lower than the datasheet bulk value on purpose.
E_MPA, NU = 2100.0, 0.38
STRENGTH_MPA = 30.0   # conservative strength between layers

# U = 10 mm grid; geometry constants mirrored from tessera.scad
U, GAP, R_OUT = 10, 0.4, 3.5
RING_FW = R_OUT + (2.4 - 0.1 + 0.25) + 1.2   # ring flange width = support band under a box on a ring

CASES = {
    'fundo_20x20x10_anel': dict(
        title='Caixa 20×20×10 sobre anel, 5 kg dentro',
        part=(20, 20, 10), quarter=True, floor=1.6, load='floor', kg=5, support='ring', h=3.0),
    'fundo_20x20x10_anel_f24': dict(
        title='Mesma caixa, fundo de 2,4 mm',
        part=(20, 20, 10), quarter=True, floor=2.4, load='floor', kg=5, support='ring', h=3.0),
    'fundo_5x5x5_anel': dict(
        title='Caixa 5×5×5 sobre anel, 2 kg dentro',
        part=(5, 5, 5), quarter=True, floor=1.6, load='floor', kg=2, support='ring', h=1.6),
    'fundo_20x20x10_anel_n3': dict(
        title='Fundo 1,6 mm + nervuras de 3 mm a cada 50 mm',
        part=(20, 20, 10), quarter=True, floor=1.6, load='floor', kg=5, support='ring', h=3.0,
        rib_h=3, rib_t=1.2, rib_s=50),
    'fundo_20x20x10_anel_n5': dict(
        title='Fundo 1,6 mm + nervuras de 5 mm a cada 50 mm',
        part=(20, 20, 10), quarter=True, floor=1.6, load='floor', kg=5, support='ring', h=3.0,
        rib_h=5, rib_t=1.2, rib_s=50),
    'fundo_20x20x10_anel_n3_s100': dict(
        title='Fundo 1,6 mm + nervuras de 3 mm em cruz (a cada 100 mm)',
        part=(20, 20, 10), quarter=True, floor=1.6, load='floor', kg=5, support='ring', h=3.0,
        rib_h=3, rib_t=1.2, rib_s=100),
    'pilha_5x5x5': dict(
        title='Caixa 5×5×5 na base de uma pilha, 10 kg em cima',
        part=(5, 5, 5), quarter=False, floor=1.6, load='rim', kg=10, support='table', h=2.0, buckle=True),
}


def cmd(env, default):
    return shlex.split(os.environ.get(env, default))


def run(args, cwd, log):
    t = time.time()
    with open(os.path.join(cwd, log), 'w') as f:
        r = subprocess.run(args, cwd=cwd, stdout=f, stderr=subprocess.STDOUT)
    if r.returncode:
        sys.exit(f'{args[0]} failed (see {os.path.join(cwd, log)})')
    return time.time() - t


# ---------------------------------------------------------------- geometry
def geometry(c, work):
    """Structural B-rep of the box built in FreeCAD (see geom_fc.py) -> part.step."""
    nx, ny, nz = c['part']
    env = dict(NX=nx, NY=ny, NZ=nz, FLOOR=c['floor'], QUARTER=int(c['quarter']), OUT=os.path.join(work, 'part.step'))
    for k in ('rib_h', 'rib_t', 'rib_s'):
        if k in c:
            env[k.upper()] = c[k]
    args = cmd('FREECADCMD', 'FreeCADCmd')
    if args[0] == 'flatpak':   # flatpak does not pass the host environment through
        args[2:2] = [f'--env={k}={v}' for k, v in env.items()]
    else:
        os.environ.update({k: str(v) for k, v in env.items()})
    t = run(args + [os.path.join(FEA, 'geom_fc.py')], work, 'freecad.log')
    if 'valid True' not in open(os.path.join(work, 'freecad.log')).read():
        sys.exit(f'invalid geometry (see {work}/freecad.log)')
    return t


def mesh(c, work):
    with open(os.path.join(work, 'mesh.geo'), 'w') as f:
        f.write(f'''Merge "part.step";
Physical Volume("SOLID") = {{Volume{{:}}}};
Mesh.MeshSizeMax = {c['h']};
Mesh.MeshSizeMin = 0.4;
Mesh.MeshSizeFromCurvature = 12;
Mesh.ElementOrder = 2;
Mesh.Optimize = 1;
Mesh.SaveAll = 0;
General.Verbosity = 2;
''')
    return run(cmd('GMSH', 'gmsh') + ['-3', 'mesh.geo', '-format', 'inp', '-o', 'mesh.inp'], work, 'gmsh.log')


# ---------------------------------------------------------------- inp model
def read_mesh(path):
    nodes, elems, elset, mode = {}, [], None, None
    buf = []
    for line in open(path):
        s = line.strip()
        if not s or s.startswith('**'):
            continue
        if s.startswith('*'):
            k = s.upper()
            if k.startswith('*NODE'):
                mode = 'n'
            elif k.startswith('*ELEMENT') and 'C3D10' in k:
                mode = 'e'
                m = re.search(r'ELSET\s*=\s*([^,\s]+)', s, re.I)
                elset = m.group(1) if m else 'EALL'
            else:
                mode = None
            continue
        if mode == 'n':
            p = s.split(',')
            nodes[int(p[0])] = tuple(float(v) for v in p[1:4])
        elif mode == 'e':
            buf += [int(v) for v in s.rstrip(',').split(',') if v.strip()]
            if len(buf) >= 11:
                elems.append(buf[:11]); buf = buf[11:]
    return nodes, elems, elset


# C3D10 faces by corner nodes (0-based), CalculiX labels P1..P4
FACES = [(0, 1, 2), (0, 3, 1), (1, 3, 2), (2, 3, 0)]
# midside node of each corner pair, C3D10 ordering
MID = {(0, 1): 4, (1, 2): 5, (0, 2): 6, (0, 3): 7, (1, 3): 8, (2, 3): 9}


def boundary_faces(elems):
    count = Counter()
    for e in elems:
        n = e[1:]
        for f in FACES:
            count[tuple(sorted(n[i] for i in f))] += 1
    out = []
    for e in elems:
        n = e[1:]
        for k, f in enumerate(FACES):
            if count[tuple(sorted(n[i] for i in f))] == 1:
                mids = [n[MID[tuple(sorted(p))]] for p in ((f[0], f[1]), (f[1], f[2]), (f[0], f[2]))]
                out.append((e[0], k + 1, [n[i] for i in f], mids))
    return out


def area(nodes, tri):
    a, b, c = (nodes[i] for i in tri)
    u = [b[i] - a[i] for i in range(3)]; v = [c[i] - a[i] for i in range(3)]
    x = (u[1]*v[2] - u[2]*v[1], u[2]*v[0] - u[0]*v[2], u[0]*v[1] - u[1]*v[0])
    return 0.5 * math.sqrt(sum(t*t for t in x))


def on_plane(nodes, tri, z, tol=1e-3):
    return all(abs(nodes[i][2] - z) < tol for i in tri)


def write_job(c, work, nodes, elems, elset, bfaces):
    nx, ny, nz = c['part']
    L, W, H = nx*U - GAP, ny*U - GAP, nz*U
    zload = c['floor'] if c['load'] == 'floor' else H
    lf = [f for f in bfaces if on_plane(nodes, f[2], zload)]
    if c['load'] == 'floor':   # cavity floor only, not the walls' footprint
        lf = [f for f in lf if all(min(nodes[i][0], nodes[i][1]) > 1.6 for i in f[2])]
    A = sum(area(nodes, f[2]) for f in lf)
    F = c['kg'] * G / (4 if c['quarter'] else 1)
    p = F / A

    fixz, fixall = set(), set()
    for f in bfaces:
        if not on_plane(nodes, f[2], 0.0):
            continue
        ids = f[2] + f[3]
        if c['support'] == 'ring':
            if all(min(nodes[i][0], nodes[i][1], L - nodes[i][0], W - nodes[i][1]) <= RING_FW for i in f[2]):
                fixz.update(ids)
        else:
            fixall.update(ids)
    symx = {i for i, x in nodes.items() if c['quarter'] and abs(x[0] - L/2) < 1e-3}
    symy = {i for i, x in nodes.items() if c['quarter'] and abs(x[1] - W/2) < 1e-3}

    def nset(name, ids):
        ids = sorted(ids)
        rows = [', '.join(map(str, ids[k:k+12])) for k in range(0, len(ids), 12)]
        return f'*NSET, NSET={name}\n' + '\n'.join(rows) + '\n'

    load = '*DLOAD\n' + ''.join(f'{e}, P{k}, {p:.6g}\n' for e, k, _, _ in lf)
    out = ['*INCLUDE, INPUT=mesh.inp\n',
           f'*MATERIAL, NAME=PETG\n*ELASTIC\n{E_MPA}, {NU}\n',
           f'*SOLID SECTION, ELSET={elset}, MATERIAL=PETG\n']
    bc = '*BOUNDARY\n'
    if fixz:   out.append(nset('FIXZ', fixz));  bc += 'FIXZ, 3, 3\n'
    if fixall: out.append(nset('FIXA', fixall)); bc += 'FIXA, 1, 3\n'
    if symx:   out.append(nset('SYMX', symx));  bc += 'SYMX, 1, 1\n'
    if symy:   out.append(nset('SYMY', symy));  bc += 'SYMY, 2, 2\n'
    out.append(bc)
    out.append('*STEP\n*STATIC\n' + load + '*NODE FILE\nU\n*EL FILE\nS\n*END STEP\n')
    if c.get('buckle'):
        out.append('*STEP\n*BUCKLE\n3\n' + load + '*END STEP\n')
    with open(os.path.join(work, 'job.inp'), 'w') as f:
        f.writelines(out)
    return dict(pressure_mpa=p, load_area_mm2=A, faces=len(lf),
                fixed_nodes=len(fixz | fixall), force_n=c['kg'] * G)


# ---------------------------------------------------------------- results
def read_frd(path):
    """First DISP and STRESS blocks -> {node: tuple}."""
    out, block = {}, None
    for line in open(path):
        if line.startswith(' -4'):
            name = line.split()[1]
            block = name if name in ('DISP', 'STRESS') and name not in out else None
            if block: out[block] = {}
            continue
        if block and line.startswith(' -1'):
            n = int(line[3:13]); v = line[13:]
            out[block][n] = tuple(float(v[i:i+12]) for i in range(0, len(v.rstrip('\n')), 12) if v[i:i+12].strip())
        elif line.startswith(' -3'):
            block = None
    return out.get('DISP', {}), out.get('STRESS', {})


def von_mises(s):
    xx, yy, zz, xy, yz, zx = s[:6]
    return math.sqrt(0.5*((xx-yy)**2 + (yy-zz)**2 + (zz-xx)**2) + 3*(xy*xy + yz*yz + zx*zx))


def buckling_factors(path):
    txt = open(path).read()
    m = re.search(r'B U C K L I N G\s+F A C T O R.*?\n(.*?)(?:\n\s*\n\s*\n|\Z)', txt, re.S)
    if not m:
        return []
    return [float(r.split()[1]) for r in m.group(1).strip().splitlines() if re.match(r'\s*\d+\s+[-\d.]', r)][:3]


def main(names):
    os.makedirs(os.path.join(FEA, 'results'), exist_ok=True)
    index_path = os.path.join(FEA, 'results', 'index.json')
    index = json.load(open(index_path)) if os.path.exists(index_path) else {}
    for name in names:
        c = CASES[name]
        work = os.path.join(FEA, 'work', name)
        os.makedirs(work, exist_ok=True)
        print(f'== {name}: {c["title"]}', flush=True)
        t = {'freecad': geometry(c, work)}
        t['gmsh'] = mesh(c, work)
        nodes, elems, elset = read_mesh(os.path.join(work, 'mesh.inp'))
        bfaces = boundary_faces(elems)
        info = write_job(c, work, nodes, elems, elset, bfaces)
        print(f'   {len(elems)} elements, {len(nodes)} nodes, load {info["force_n"]:.0f} N on {info["load_area_mm2"]:.0f} mm²', flush=True)
        t['ccx'] = run(cmd('CCX', 'ccx') + ['-i', 'job'], work, 'ccx.log')
        disp, stress = read_frd(os.path.join(work, 'job.frd'))
        umag = {n: math.sqrt(sum(x*x for x in v[:3])) for n, v in disp.items()}
        vm = {n: von_mises(v) for n, v in stress.items()}
        umax = max(umag.values()); vmax = max(vm.values())
        # 99th percentile ignores single-node peaks at support edges
        vm99 = sorted(vm.values())[int(0.99 * (len(vm) - 1))]
        bf = buckling_factors(os.path.join(work, 'job.dat')) if c.get('buckle') else []
        m = re.search(r'volume_cm3 ([\d.]+)', open(os.path.join(work, 'freecad.log')).read())
        vol = float(m.group(1)) * (4 if c['quarter'] else 1)
        r = dict(title=c['title'], case=name, part=c['part'], floor=c['floor'], kg=c['kg'],
                 volume_cm3=round(vol, 2), ribs=dict(h=c['rib_h'], t=c.get('rib_t', 1.2), s=c.get('rib_s', 50)) if c.get('rib_h') else None,
                 quarter=c['quarter'], elements=len(elems), nodes=len(nodes),
                 max_disp_mm=round(umax, 3), max_vm_mpa=round(vmax, 2), p99_vm_mpa=round(vm99, 2),
                 safety=round(STRENGTH_MPA / vm99, 1),
                 buckling_factor=round(bf[0], 1) if bf else None,
                 buckling_load_kg=round(bf[0] * c['kg'], 0) if bf else None,
                 seconds={k: round(v, 1) for k, v in t.items()}, **info)
        print('   ' + json.dumps({k: r[k] for k in ('max_disp_mm', 'max_vm_mpa', 'p99_vm_mpa', 'safety', 'buckling_load_kg')}), flush=True)
        # surface for the viewer: boundary triangles (corner nodes), per-node results
        used = sorted({i for f in bfaces for i in f[2]})
        idx = {n: k for k, n in enumerate(used)}
        surf = dict(meta=r,
                    pos=[round(v, 3) for n in used for v in nodes[n]],
                    disp=[round(v, 5) for n in used for v in disp.get(n, (0, 0, 0))[:3]],
                    vm=[round(vm.get(n, 0), 3) for n in used],
                    tri=[idx[i] for f in bfaces for i in f[2]])
        with open(os.path.join(FEA, 'results', name + '.json'), 'w') as f:
            json.dump(surf, f, separators=(',', ':'))
        index[name] = r
        with open(index_path, 'w') as f:
            json.dump(index, f, indent=1, ensure_ascii=False)


if __name__ == '__main__':
    names = sys.argv[1:] or list(CASES)
    bad = [n for n in names if n not in CASES]
    if bad:
        sys.exit(f'unknown case(s): {bad}; known: {list(CASES)}')
    main(names)
