import sys; from studio import *; import horse as H
clean()
for r, nat in enumerate((0, 1)):
    for i, k in enumerate(["hussar", "dragoon", "general", "aide"]):
        m = H.mounted(k, nat, 0)
        if r == 0: print(k, sum(len(f) - 2 for f in m.f), sum(len(f) - 2 for f in H.mounted(k, nat, 1).f))
        st = ["melee", "idle", "charge", "idle"][i]
        put(m, k, k, nat, ((i - 1.5) * 2.5 + r * .9, r * 3.6 - 1.4, 0), math.pi + .85, H.pose_mounted(m, st, .6 + i, .32))
stage((.5, -15.5, 3.4), (.5, 0, 1.25), (1800, 900), 52, int(sys.argv[1]) if len(sys.argv) > 1 else 24)
shoot("/tmp/cavalry.jpg")
