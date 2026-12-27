"""python3 picture_nations.py foot gb at pr ...  or  horse gb at ...   one block of men per army, written to /tmp/nations_foot.jpg or _horse.jpg"""
import sys; from studio import *; import studio, nations as N, pose, horse as H
what = sys.argv[1]; nats = sys.argv[2:] or [n for n in N.SPEC if n != "xx"]
_old = studio.palette; studio.palette = lambda nat, kind="line": N.colours(nat, kind) if type(nat) is str else _old(nat, kind)
clean(); foot = what == "foot"; kinds = ["line", "grenadier", "light", "gunner"] if foot else ["hussar", "dragoon"]
gap = .95 if foot else 2.1; per = 2 if foot else 2; rows = (len(nats) + per - 1) // per; w = len(kinds) * gap + (.5 if foot else 1.0)
for j, nat in enumerate(nats):
    r, c = divmod(j, per)
    for i, k in enumerate(kinds):
        m = N.infantry(k, nat, 0) if foot else N.mounted(k, nat, 0)
        vs = pose.pose_man(m, "idle", 2 if k == "gunner" else 0) if foot else H.pose_mounted(m, "idle", .6, .1)
        ob = put(m, k, k, nat, ((c - (per - 1) / 2) * w + (i - (len(kinds) - 1) / 2) * gap, 0, (rows - 1 - r) * (2.35 if foot else 3.1)), math.pi + (.25 if foot else .9), vs)
h = rows * (2.35 if foot else 3.1); d = 16 if foot else 24
stage((0, -d * h / 5, h / 2), (0, 0, h / 2 - .1), (1500, int(1500 * h / (per * w + .3))), 85 if foot else 80, 16)
shoot("/tmp/nations_%s.jpg" % what)
