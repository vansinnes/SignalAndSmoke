class_name Terrain
## Height map shared by the simulation and the visible ground.

const N := 201
const STEP := 4.0
const HALF := 400.0
static var H := PackedFloat32Array()
static var noise: FastNoiseLite

static func raw(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 3.0
	h += 11.0 * exp(-(x * x + (z - 175.0) * (z - 175.0)) / 4200.0)
	h += 11.0 * exp(-((x - 15.0) * (x - 15.0) + (z + 180.0) * (z + 180.0)) / 4200.0)
	h += 8.0 * exp(-((x + 165.0) * (x + 165.0) + (z - 15.0) * (z - 15.0)) / 3800.0)
	h += 7.0 * exp(-((x - 185.0) * (x - 185.0) + (z + 25.0) * (z + 25.0)) / 3300.0)
	var far := maxf(absf(x), absf(z)) - 420.0
	if far > 0.0:
		h += minf(far * 0.05, 45.0) * (0.5 + noise.get_noise_2d(x * 0.25, z * 0.25) * 1.6)
	return h

static func build() -> void:
	noise = FastNoiseLite.new()
	noise.seed = 1805
	noise.frequency = 0.008
	noise.fractal_octaves = 2
	H.resize(N * N)
	for j in N:
		for i in N:
			H[j * N + i] = raw(-HALF + i * STEP, -HALF + j * STEP)

static func at(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / STEP, 0.0, N - 1.001)
	var fz := clampf((z + HALF) / STEP, 0.0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var k := j * N + i
	return lerpf(lerpf(H[k], H[k + 1], fx), lerpf(H[k + N], H[k + N + 1], fx), fz)

static func v3(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, at(p.x, p.y) + up, p.y)

## Where does a ray hit the ground? Returns Vector3.INF if it never does.
static func raycast(o: Vector3, d: Vector3, maxd := 600.0) -> Vector3:
	var t := 1.0
	while t < maxd:
		var p := o + d * t
		if p.y < at(p.x, p.z):
			return p
		t += maxf(0.5, (p.y - at(p.x, p.z)) * 0.5)
	return Vector3.INF

static func make_mesh() -> ArrayMesh:
	var ax := PackedFloat32Array([-1700, -1300, -1000, -800, -660, -560, -500, -450, -425])
	for i in N:
		ax.append(-HALF + i * STEP)
	for v: float in [425, 450, 500, 560, 660, 800, 1000, 1300, 1700]:
		ax.append(v)
	var m := ax.size()
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in m:
		for i in m:
			var x := ax[i]
			var z := ax[j]
			vs.append(Vector3(x, raw(x, z), z))
			ns.append(Vector3(raw(x - 2, z) - raw(x + 2, z), 4.0, raw(x, z - 2) - raw(x, z + 2)).normalized())
	for j in m - 1:
		for i in m - 1:
			var a := j * m + i
			ix.append_array(PackedInt32Array([a, a + 1, a + m, a + 1, a + m + 1, a + m]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
