extends Node
# Bold look: muscle cars, broad characters, sunset light. All original designs.

var chrome := _mat(Color(0.75, 0.76, 0.8), 0.9, 0.25)
var glass := _mat(Color(0.07, 0.1, 0.14), 0.6, 0.12)
var dark := _mat(Color(0.05, 0.05, 0.06))
var head_light := _glow(Color(1.0, 0.95, 0.75))
var tail_light := _glow(Color(0.95, 0.08, 0.05))
var hair := _mat(Color(0.08, 0.05, 0.03))

func _ready() -> void:
    get_tree().node_added.connect(func(n): _style.call_deferred(n))

func _style(n) -> void:
    if not is_instance_valid(n) or n.has_meta("styled"):
        return
    n.set_meta("styled", true)
    if n is WorldEnvironment:
        _sunset(n.environment)
    elif n is DirectionalLight3D:
        n.light_color = Color(1.0, 0.72, 0.45)
        n.light_energy = 1.5
    elif n is VehicleBody3D:
        if n.has_node("Body") and not n.has_node("Cargo"):
            for part in ["Body", "Cabin", "HeadlightL", "HeadlightR", "TaillightL", "TaillightR"]:
                n.get_node(part).hide()
            _muscle(n, n.body_color, 0.15, false)
        for w in n.get_children():
            if w is VehicleWheel3D:
                _rim(w.get_node("Mesh"))
    elif n is RigidBody3D and n.get("is_truck") != null:
        var wheels = []
        for c in n.get_children():
            if c is MeshInstance3D:
                if c.mesh is CylinderMesh:
                    wheels.append(c)
                elif not n.is_truck:
                    c.hide()
        for w in wheels:
            _rim(w)
        if not n.is_truck:
            _muscle(n, n.colour, 0.6, true)
    elif n.is_in_group("ped"):
        _ped(n)
    elif n.is_in_group("player"):
        _hero(n)

func _mat(c: Color, metal := 0.0, rough := 0.8) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.metallic = metal
    m.roughness = rough
    return m

func _glow(c: Color) -> StandardMaterial3D:
    var m := _mat(c)
    m.emission_enabled = true
    m.emission = c
    return m

func _add(parent: Node, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat
    m.position = pos
    parent.add_child(m)
    return m

func _box(p: Node, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
    var b := BoxMesh.new()
    b.size = size
    return _add(p, b, mat, pos)

func _capsule(p: Node, r: float, h: float, mat: Material, pos: Vector3) -> MeshInstance3D:
    var c := CapsuleMesh.new()
    c.radius = r
    c.height = h
    return _add(p, c, mat, pos)

func _ball(p: Node, r: float, mat: Material, pos: Vector3) -> MeshInstance3D:
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2.0
    s.radial_segments = 12
    s.rings = 6
    return _add(p, s, mat, pos)

# Box with a different top and bottom size (x = width, y = length)
func _taper(p: Node, bottom: Vector2, top: Vector2, h: float, mat: Material, pos: Vector3) -> void:
    var v: Array[Vector3] = []
    for level in [[bottom, -h / 2.0], [top, h / 2.0]]:
        var s: Vector2 = level[0] / 2.0
        for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
            v.append(Vector3(c.x * s.x, level[1], c.y * s.y))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for f in [[0,1,2,3], [4,5,6,7], [0,1,5,4], [1,2,6,5], [2,3,7,6], [3,0,4,7]]:
        var normal: Vector3 = (v[f[1]] - v[f[0]]).cross(v[f[2]] - v[f[0]]).normalized()
        if normal.dot(v[f[0]] + v[f[2]]) < 0.0:
            normal = -normal
        for i in [0, 1, 2, 0, 2, 3]:
            st.set_normal(normal)
            st.add_vertex(v[f[i]])
    var both: StandardMaterial3D = mat.duplicate()
    both.cull_mode = BaseMaterial3D.CULL_DISABLED
    _add(p, st.commit(), both, pos)

func _muscle(car: Node3D, colour: Color, height: float, flip: bool) -> void:
    var r := Node3D.new()
    r.position.y = height
    if flip:
        r.rotation.y = PI
    car.add_child(r)
    var paint := _mat(colour, 0.5, 0.25)
    _taper(r, Vector2(2.05, 4.35), Vector2(1.9, 4.2), 0.48, paint, Vector3.ZERO)
    _taper(r, Vector2(1.72, 2.1), Vector2(1.36, 1.15), 0.5, glass, Vector3(0, 0.48, 0.35))
    _box(r, Vector3(1.4, 0.07, 1.18), paint, Vector3(0, 0.76, 0.35))
    _taper(r, Vector2(1.3, 1.5), Vector2(1.0, 1.2), 0.12, paint, Vector3(0, 0.29, -1.25))
    _box(r, Vector3(0.5, 0.13, 0.55), dark, Vector3(0, 0.4, -1.2))
    _box(r, Vector3(1.75, 0.1, 0.35), paint, Vector3(0, 0.36, 2.0))
    _box(r, Vector3(1.0, 0.2, 0.06), dark, Vector3(0, 0.02, -2.18))
    for z in [-2.2, 2.2]:
        _box(r, Vector3(2.1, 0.17, 0.16), chrome, Vector3(0, -0.18, z))
    for x in [-1.0, 1.0]:
        for z in [-1.4, 1.4]:
            _taper(r, Vector2(0.28, 1.1), Vector2(0.2, 0.7), 0.3, paint, Vector3(x * 0.98, 0.12, z))
        _box(r, Vector3(0.1, 0.14, 1.7), dark, Vector3(x, -0.2, 0))
        _box(r, Vector3(0.42, 0.14, 0.06), head_light, Vector3(x * 0.68, 0.07, -2.17))
        _box(r, Vector3(0.5, 0.12, 0.06), tail_light, Vector3(x * 0.65, 0.07, 2.17))

func _rim(wheel: MeshInstance3D) -> void:
    wheel.scale = Vector3(1.08, 1.4, 1.08)
    var c := CylinderMesh.new()
    c.top_radius = wheel.mesh.top_radius * 0.55
    c.bottom_radius = c.top_radius
    c.height = wheel.mesh.height + 0.04
    c.radial_segments = 8
    _add(wheel, c, chrome, Vector3.ZERO)

func _ped(ped: Node3D) -> void:
    var v: Node3D = ped.get("_visual")
    for c in v.get_children():
        c.queue_free()
    var shirt := _mat(Color.from_hsv(randf(), 0.55, 0.75))
    var pants := _mat([Color(0.14, 0.2, 0.36), Color(0.35, 0.28, 0.18), Color(0.1, 0.1, 0.1)].pick_random())
    var skin := _mat(ped.skin)
    for x in [-1.0, 1.0]:
        _capsule(v, 0.13, 0.82, pants, Vector3(x * 0.14, 0.44, 0))
        _box(v, Vector3(0.2, 0.12, 0.34), chrome, Vector3(x * 0.15, 0.06, 0.06))
        _capsule(v, 0.09, 0.68, skin, Vector3(x * 0.43, 1.03, 0)).rotation.z = x * 0.14
        _ball(v, 0.14, shirt, Vector3(x * 0.36, 1.31, 0))
    _taper(v, Vector2(0.42, 0.28), Vector2(0.72, 0.36), 0.62, shirt, Vector3(0, 1.1, 0))
    _ball(v, 0.17, skin, Vector3(0, 1.6, 0))
    _ball(v, 0.175, hair, Vector3(0, 1.66, -0.04))

func _hero(player: Node) -> void:
    var skeleton = player.find_child("Skeleton3D", true, false)
    var body = player.find_child("Mannequin", true, false)
    if skeleton == null or body == null:
        return
    var skin := _mat(Color(0.55, 0.36, 0.24))
    for i in body.mesh.get_surface_count():
        body.set_surface_override_material(i, skin)
    var vest := _mat(Color(0.92, 0.92, 0.9))
    var jeans := _mat(Color(0.13, 0.22, 0.42))
    var shoe := _mat(Color(0.75, 0.1, 0.08))
    # bone: [radius, length, material]
    var parts := {
        "spine_02": [0.19, 0.5, vest], "pelvis": [0.17, 0.38, jeans],
        "thigh_l": [0.12, 0.55, jeans], "thigh_r": [0.12, 0.55, jeans],
        "calf_l": [0.1, 0.5, jeans], "calf_r": [0.1, 0.5, jeans],
        "upperarm_l": [0.085, 0.34, skin], "upperarm_r": [0.085, 0.34, skin],
        "lowerarm_l": [0.07, 0.3, skin], "lowerarm_r": [0.07, 0.3, skin],
        "foot_l": [0.085, 0.27, shoe], "foot_r": [0.085, 0.27, shoe],
        "Head": [0.0, 0.0, hair],
    }
    for bone in parts:
        var a := BoneAttachment3D.new()
        skeleton.add_child(a)
        a.bone_name = bone
        var p: Array = parts[bone]
        if bone == "Head":
            _ball(a, 0.125, p[2], Vector3(0, 0.14, -0.015))
            continue
        var m := _capsule(a, p[0], p[1], p[2], Vector3(0, p[1] * 0.35, 0))
        if bone == "spine_02":
            m.scale = Vector3(1.3, 1.0, 0.85)

func _sunset(env: Environment) -> void:
    env.fog_light_color = Color(0.95, 0.6, 0.42)
    env.ambient_light_energy = 1.05
    if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
        var sky: ProceduralSkyMaterial = env.sky.sky_material
        sky.sky_top_color = Color(0.22, 0.3, 0.55)
        sky.sky_horizon_color = Color(1.0, 0.62, 0.35)
        sky.ground_horizon_color = Color(0.8, 0.5, 0.35)
