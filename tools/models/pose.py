"""The same posing maths as soldier.gdshader, so Blender pictures match the game."""
from kit import *
def align(d):
    """rotation taking straight-down (0,-1,0) onto d"""
    a = V(0, -1, 0); v = np.cross(a, d); c = a.dot(d)
    if c < -.9999: return np.diag([1., -1., -1.])
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)
def ik(sh, t, pole, l1=.28, l2=.285):
    d = t - sh; L = min(np.linalg.norm(d), l1 + l2 - .004); d = unit(d)
    c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); c = max(-1, min(1, c))
    p = unit(pole - d * pole.dot(d))
    e = sh + d * l1 * c + p * l1 * math.sqrt(1 - c * c)
    return align(unit(e - sh)), align(unit(sh + d * L - e)), e
# state -> weapon angle, weapon offset, right-hand target, left-hand target (role 0 = musket)
def weapon(state, role=0, th=0.0, ram=0.5):
    at = lambda a, o, y, z=0: rotx(a) @ V(0, y, z) + o
    if role == 0:
        if state == "aim":    a, o = -1.55, V(.135, 1.425, .06);  return a, o, at(a, o, .35), at(a, o, .60, -.03)
        if state == "reload": a, o = -.10, V(.02, .03, -.27);     return a, o, V(.05, 1.50 + .22 * ram, -.33), at(a, o, 1.02)
        if state == "melee":  a, o = -1.38, V(.17, .98, .30 - .3 * th); return a, o, at(a, o, .36), at(a, o, .74, -.02)
        a, o = .10, V(-.215, .835, -.085); return a, o, V(.245, .86, -.03), o + V(.0, -.012, -.01)
    if role == 1:
        if state == "melee": a = -1.0 + .9 * th; o = V(.26, 1.25 + .3 * th, -.42)
        else: a = .16; o = V(.27, 1.06, -.20)
        return a, o, o, V(-.255, .87, .02)
    if role == 2:
        if state == "reload": a, o = -1.5, V(.10, 1.08, .55 - .5 * ram); return a, o, at(a, o, .42), at(a, o, .85)
        a, o = -.04, V(.33, .02, -.16); return a, o, at(a, o, 1.10), V(-.25, .86, -.02)
    # role 3: both hands on a flag pole
    return 0, V(0, 0, 0), V(.04, 1.32, -.30), V(-.02, 1.08, -.30)
def pose_man(m, state="idle", role=0, step=0.0, th=0.0, ram=.5):
    a, o, rt, lt = weapon(state, role, th, ram)
    R1, R2, Re = ik(V(.215, 1.40, 0), rt, V(.35, -1, .5)); L1, L2, Le = ik(V(-.215, 1.40, 0), lt, V(-.35, -1, .45))
    out = []
    A = rotx(a)
    done = {}
    for f, p in zip(m.f, m.part):
        for i in f: done[i] = p
    for i, v in enumerate(m.v):
        p = done.get(i, 0)
        if p in (1, 6, 2, 7):
            s = step if p in (1, 6) else -step; x = -.095 if p in (1, 6) else .095
            if p in (6, 7): k = V(x, .48, 0); v = rotx(max(0, -s) * 1.1 + .05 * abs(s)) @ (v - k) + k
            k = V(x, .90, 0); v = rotx(s) @ (v - k) + k
        elif p == 3: v = A @ v + o
        elif p == 4: k = V(.215, 1.40, 0); v = R1 @ (v - k) + k
        elif p == 5: k = V(-.215, 1.40, 0); v = L1 @ (v - k) + k
        elif p == 8: v = R2 @ (v - V(.215, 1.12, 0)) + Re
        elif p == 9: v = L2 @ (v - V(-.215, 1.12, 0)) + Le
        out.append(v)
    return out
