import sys; from studio import *; import people as P, pose
clean()
kinds = ["line", "grenadier", "light", "reserve", "gunner", "officer", "signalman"]
for r, nat in enumerate((0, 1)):
    for i, k in enumerate(kinds):
        m = P.infantry(k, nat, 0)
        role = {"officer": 1, "gunner": 2, "signalman": 3}.get(k, 0)
        put(m, k, k, nat, ((i - 3) * 1.0, r * 2.3 - 1.0, r * .0), math.pi + (.22 if nat == 0 else .22), pose.pose_man(m, "idle", role))
stage((.0, -11.5, 2.3), (0, 0, 1.12), (1800, 900), 50, int(sys.argv[1]) if len(sys.argv) > 1 else 24)
shoot("/tmp/infantry.jpg")
