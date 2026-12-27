import sys; from studio import *; import props as A, people as P, pose
clean()
c = A.cannon(0); print("cannon", sum(len(f) - 2 for f in c.f), sum(len(f) - 2 for f in A.cannon(1).f)); put(c, "cannon", "gunner", 0, (-3.1, -1.2, 0), math.pi + .75)
put(A.ball_pile(0), "balls", "gunner", 0, (-1.55, -2.0, 0), .4)
for nat, x, y, st, t in ((0, -4.35, -.2, "idle", .5), (0, -2.0, .3, "reload", 0)):
    m = P.infantry("gunner", nat, 0); put(m, "gunner", "gunner", nat, (x, y, 0), math.pi + t, pose.pose_man(m, st, 2))
t = A.tower(0); print("tower", sum(len(f) - 2 for f in t.f)); put(t, "tower", "signalman", 0, (1.5, 2.2, 0), math.pi + .35)
m = P.infantry("signalman", 0, 0); put(m, "sig", "signalman", 0, (1.5, 2.2, 3.0), math.pi + .2, pose.pose_man(m, "idle", 3))
for k, x, y in ((0, 6.6, 7.5), (1, -5.5, 9), (2, 9.4, 6.0)):
    q = A.tree(k, 0); print("tree", sum(len(f) - 2 for f in q.f), sum(len(f) - 2 for f in A.tree(k, 1).f)); put(q, "tree", "tree", 0, (x, y, 0), k)
def flag(x, y, z, pole, w, h, cols, nat, lean=0):
    m = Model(0); m.tube(0, WOOD, [(0, 0, 0), (0, pole, 0)], .024, n=10, sub=1); f = A.finial(0, nat); R = np.eye(3)
    m.v += [v + V(0, pole, 0) for v in f.v]; o = len(m.v) - len(f.v); m.f += [[i + o for i in g] for g in f.f]; m.pal += f.pal; m.part += f.part
    ob = put(m, "pole", "general", nat, (x, y, z)); G = A.flagcloth(w, h)
    for i in range(len(G) - 1):
        q = Model(0); q.sheet(0, WHITE, [G[i], G[i + 1]], .006); q.v = [v + V(0, pole - h - .03, 0) for v in q.v]
        for j in range(len(q.f)):
            pass
        q.pal = [cols(i / (len(G) - 1))] * len(q.f); put(q, "cloth", "general", nat, (x, y, z))
flag(4.6, -.6, 0, 3.0, 1.5, 1.1, lambda u: [None, COAT, WHITE, PLUME][1 + int(u * 2.99)], 0)
flag(1.46, 1.93, 3.0, 4.2, 1.9, 1.4, lambda u: PLUME if u < .5 else BRASS, 1)
m = P.infantry("grenadier", 0, 0); put(m, "gren", "grenadier", 0, (4.45, -.75, 0), math.pi + .2, pose.pose_man(m, "idle", 3))
stage((1.0, -16.5, 4.0), (1.6, 0, 2.35), (1800, 1000), 44, int(sys.argv[1]) if len(sys.argv) > 1 else 24); shoot("/tmp/props.jpg")
