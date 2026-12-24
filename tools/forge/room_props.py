"""Props for CIRCUITS' rooms, modelled in Blender: python room_props.py OUTDIR (pip install bpy). Metres, y up, standing on y = 0.
A surface's name is its paint: c_RRGGBB_rough_metal[_glow] (roughness and metal in percent, glow = emission energy), read by godot/look2/rooms.gd."""
import bpy, sys, math, random
from mathutils import Vector, Matrix
OUT = sys.argv[-1]; PARTS = []; MATS = {}
def reset():
    global PARTS, MATS; bpy.ops.wm.read_factory_settings(use_empty=True); PARTS = []; MATS = {}
def P(hexc, rough=50, metal=0, glow=None): return f'c_{hexc}_{rough}_{metal}' + (f'_{glow}' if glow else '')
def fin(o, mat, bev=0.0, seg=3):
    if mat not in MATS: MATS[mat] = bpy.data.materials.new(mat)
    o.data.materials.clear(); o.data.materials.append(MATS[mat])
    if bev: m = o.modifiers.new('b', 'BEVEL'); m.width = bev; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(40)
    PARTS.append(o); return o
V = lambda p: Vector((p[0], -p[2], p[1]))
def cyl(a, b, r, mat, r2=None, n=28, bev=0.0):
    a, b = V(a), V(b); d = b - a; bpy.ops.mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if r2 is None else r2, depth=d.length, location=(a + b) / 2); o = bpy.context.object; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y'); return fin(o, mat, bev)
def box(c, s, mat, bev=.0015, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=V(c)); o = bpy.context.object; o.scale = (s[0], s[2], s[1])
    if rot: o.rotation_euler = (rot[0], -rot[2], rot[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); return fin(o, mat, bev)
def ball(c, r, mat, s=(1, 1, 1), n=24): bpy.ops.mesh.primitive_uv_sphere_add(segments=n, ring_count=n // 2, radius=r, location=V(c)); o = bpy.context.object; o.scale = (s[0], s[2], s[1]); return fin(o, mat)
def tor(c, axis, R, r, mat, n=36, m=10): bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=n, minor_segments=m, location=V(c)); o = bpy.context.object; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = V(axis).to_track_quat('Z', 'Y'); return fin(o, mat)
def lathe(prof, c, axis, mat, n=40):
    vs, fs = [], []
    for r, h in prof:
        for k in range(n): a = k / n * math.tau; vs.append((r * math.cos(a), r * math.sin(a), h))
    for i in range(len(prof) - 1):
        for k in range(n): j = (k + 1) % n; fs.append((i * n + k, i * n + j, (i + 1) * n + j, (i + 1) * n + k))
    me = bpy.data.meshes.new('l'); me.from_pydata(vs, [], fs); o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o); o.location = V(c); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = V(axis).to_track_quat('Z', 'Y'); return fin(o, mat)
def tube(pts, r, mat, n=10):
    cu = bpy.data.curves.new('t', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = n // 4; cu.use_fill_caps = True; sp = cu.splines.new('NURBS'); sp.points.add(len(pts) - 1); sp.use_endpoint_u = True; sp.order_u = 3; sp.resolution_u = 6
    for q, p in zip(sp.points, pts): v = V(p); q.co = (v.x, v.y, v.z, 1)
    ob = bpy.data.objects.new('t', cu); bpy.context.collection.objects.link(ob); me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(ob); o = bpy.data.objects.new('t', me); bpy.context.collection.objects.link(o); return fin(o, mat)
def leaf(base, yaw, pitch, L, W, mat, droop=.8, n=6):
    vs, fs = [], []; h = Vector((math.cos(yaw), 0, math.sin(yaw))); sd = Vector((-h.z, 0, h.x)); p = Vector(base)
    for i in range(n + 1):
        t = i / n; a = pitch - droop * t; w = W * math.sin(min(1, t * 1.1 + .08) * math.pi) ** .8 * .5
        if i: p = p + (h * math.cos(a) + Vector((0, math.sin(a), 0))) * L / n
        up = Vector((0, math.cos(a), 0)) - h * math.sin(a); [vs.append(tuple(V(p + sd * q * w + up * abs(q) * w * .35))) for q in (-1, 0, 1)]
    for i in range(n): [fs.append((i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3)) for k in (0, 1)]
    me = bpy.data.meshes.new('f'); me.from_pydata(vs, [], fs); o = bpy.data.objects.new('f', me); bpy.context.collection.objects.link(o); m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .0006; return fin(o, mat)
def save(name, sharp=38):
    dg = bpy.context.evaluated_depsgraph_get(); bpy.ops.object.select_all(action='DESELECT')
    for o in PARTS:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); mw = o.matrix_world.copy(); o.modifiers.clear(); o.data = me; me.transform(mw); o.matrix_world = Matrix.Identity(4); o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]; bpy.ops.object.join(); o = bpy.context.object; o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); o.data.set_sharp_from_angle(angle=math.radians(sharp)); o.name = name
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb', export_format='GLB', use_selection=True, export_yup=True); print(name, sum(len(p.vertices) - 2 for p in o.data.polygons), 'tris')

W_, K_, S_, B_ = P('d8d8d2', 35), P('1c1e20', 45), P('b8babd', 28, 100), P('b08a3c', 30, 100)
# ---- field station
reset(); box((0, .018, .01), (.16, .036, .20), W_, .012); box((0, .16, -.065), (.05, .27, .045), W_, .016); box((0, .285, -.02), (.055, .045, .13), W_, .014); box((0, .125, .012), (.12, .012, .12), K_, .003); cyl((0, .036, .02), (0, .075, .02), .026, K_); cyl((0, .05, .02), (0, .056, .02), .02, P('ffe8b0', 30, 0, 3))
cyl((0, .262, .02), (0, .245, .02), .030, S_)
for k in range(4): a = k * math.pi / 2 + .4; x, z = math.sin(a) * .019, .02 + math.cos(a) * .019; cyl((x, .25, z), (x * 1.5, .19 + .012 * k, .02 + (z - .02) * 1.5), .0095, S_, r2=.006); tor((x * 1.2, .222, .02 + (z - .02) * 1.2), (0, 1, 0), .0085, .0012, P('c43a2a' if k % 2 else '2a6ac4', 40))
for s in (-1, 1): cyl((s * .018, .30, .01), (s * .030, .365, -.055), .0135, K_); cyl((s * .030, .365, -.055), (s * .033, .382, -.073), .0165, K_); cyl((s * .032, .10, -.065), (s * .052, .10, -.065), .024, K_, bev=.003); cyl((s * .052, .10, -.065), (s * .062, .10, -.065), .013, S_, bev=.002)
box((0, .134, .025), (.026, .0012, .075), P('dfeef4', 8), .0003); save('microscope')
reset()
for k, (x, r, h, c) in enumerate(((-.11, .036, .10, '3aa0a8'), (-.02, .030, .13, 'c89a3a'), (.06, .034, .085, '7a4aa0'))):
    lathe([(r * .96, .003), (r, .008), (r, h), (r * .82, h + .008)], (x, 0, 0), (0, 1, 0), P('e6f2f2', 6)); cyl((x, .004, 0), (x, h * .72, 0), r * .93, P(c, 20)); cyl((x, h + .006, 0), (x, h + .020, 0), r * .92, P('2c3034', 45), bev=.003); box((x, h * .42, r * .985), (r * 1.1, h * .26, .002), P('ece6d2', 80), .0004)
save('jars')
reset(); lathe([(.042, 0), (.055, .085), (.060, .086), (.060, .100), (.052, .100), (.050, .088), (0, .088)], (0, 0, 0), (0, 1, 0), P('b4623c', 75)); lathe([(.062, 0), (.066, .010), (.058, .010), (0, .006)], (0, 0, 0), (0, 1, 0), P('b4623c', 75)); r = random.Random(4)
for i in range(26): leaf((0, .088, 0), i * 2.399, 1.35 - .035 * i + r.uniform(-.1, .1), .13 + .10 * r.random(), .030 + .016 * r.random(), P(r.choice(['3c6e34', '4a8040', '2f5a2e']), 55), .9 + .04 * i)
save('plant')
reset()
for i, (c, h, d) in enumerate((('7a2a24', .20, .030), ('1f3f5c', .22, .026), ('c8a24a', .19, .020), ('2f5a44', .21, .034), ('3a3a42', .18, .024), ('a8482c', .20, .028))): x = -.075 + i * .030; box((x, h / 2, 0), (d * .9, h, .15), P(c, 65), .002, (0, 0, .06 if i == 5 else 0)); box((x, h / 2, .0765), (d * .5, h * .12, .001), P('d8c890', 50, 30), 0); box((x, h / 2 + .002, -.004), (d * .74, h - .010, .149), P('e8e0cc', 85), .0004)
save('books')
# ---- cabin
reset(); lathe([(0, 0), (.070, 0), (.080, .010), (.084, .045), (.074, .090), (.050, .115), (.040, .118)], (0, 0, 0), (0, 1, 0), P('9c2f26', 22)); lathe([(.043, .117), (.040, .126), (.012, .134), (0, .135)], (0, 0, 0), (0, 1, 0), P('9c2f26', 22)); ball((0, .143, 0), .010, K_); tube([(.066, .060, 0), (.100, .070, 0), (.120, .105, 0), (.132, .112, 0)], .011, P('9c2f26', 22)); tube([(-.058, .105, 0), (-.052, .185, 0), (.0, .205, 0), (.052, .185, 0), (.058, .105, 0)], .0035, S_); cyl((-.022, .203, 0), (.022, .203, 0), .008, P('6a4528', 60), bev=.002); tor((0, .012, 0), (0, 1, 0), .079, .0016, P('e8e0d0', 40)); save('kettle')
reset(); cyl((0, 0, 0), (0, .022, 0), .062, P('2f4a3c', 45, 40), r2=.052, bev=.003); lathe([(.030, .022), (.048, .050), (.050, .075), (.040, .115), (.034, .125)], (0, 0, 0), (0, 1, 0), P('f6ead0', 8)); cyl((0, .030, 0), (0, .046, 0), .012, B_); ball((0, .068, 0), .010, P('ffb040', 50, 0, 9), (.7, 1.9, .7)); lathe([(.038, .124), (.044, .130), (.044, .140), (.022, .160), (.022, .172), (.030, .176), (.0, .180)], (0, 0, 0), (0, 1, 0), P('2f4a3c', 45, 40))
for s in (-1, 1): tube([(s * .054, .012, 0), (s * .066, .060, 0), (s * .060, .125, 0), (s * .030, .165, 0)], .0032, P('2f4a3c', 45, 40))
tube([(-.046, .150, 0), (-.052, .215, 0), (0, .245, 0), (.052, .215, 0), (.046, .150, 0)], .0018, S_); save('lantern')
reset()
for i in range(3): 
    for j in range(5 - i): x = (j - (4 - i) / 2) * .092; cyl((x, .045 + i * .080, -.15), (x + .004, .045 + i * .080, .15), .044, P(('6a4a30', '7a5636', '5a3e28')[(i + j) % 3], 88), n=14); [cyl((x + .002 * q, .045 + i * .080, q * .150), (x + .002 * q, .045 + i * .080, q * .1512), .038, P('c89a62', 80), n=14) for q in (-1, 1)]
save('logs')
# ---- night market
reset(); lathe([(.028, 0), (.034, .003), (.034, .012), (.060, .034), (.078, .066), (.080, .070), (.075, .070), (.055, .036), (.0, .016)], (0, 0, 0), (0, 1, 0), P('b83a30', 18)); tor((0, .064, 0), (0, 1, 0), .0772, .0012, P('f0e6d0', 30)); cyl((0, .050, 0), (0, .055, 0), .066, P('a86a30', 12)); r = random.Random(3)
for i in range(16): a = r.uniform(0, 6.28); q = r.uniform(.012, .046); tube([(math.cos(a + k * .5) * q * (1 - .06 * k), .0565 + .002 * math.sin(k * 1.3 + i), math.sin(a + k * .5) * q) for k in range(7)], .0016, P('f0d088', 40))
ball((.026, .060, .012), .015, P('f4ead8', 30), (1, .55, 1)); ball((.026, .0665, .012), .0075, P('e89020', 25), (1, .5, 1)); [cyl((-.034 + .010 * k, .060, -.018 + .004 * k), (-.030 + .010 * k, .062, -.010 + .004 * k), .005, P('4a9a3a', 50), n=10) for k in range(4)]; [cyl((-.11, .076 + .002 * k, .030 + .010 * k), (.085, .076, -.024 + .006 * k), .0028, P('7a2018', 35), r2=.0016, n=8) for k in (0, 1)]; save('noodles')
reset(); C = P('3aa6b0', 35); D = P('e8b43a', 35); box((0, .062, 0), (.070, .062, .046), C, .007); box((0, .118, 0), (.056, .042, .042), C, .009); [(cyl((s * .014, .120, .021), (s * .014, .120, .025), .0095, K_), cyl((s * .014, .120, .0245), (s * .014, .120, .0262), .0068, P('ff5a3a', 30, 0, 5))) for s in (-1, 1)]; [box((-.010 + k * .010, .104, .0212), (.006, .004, .002), D, .0005) for k in range(3)]; cyl((0, .139, 0), (0, .158, 0), .0022, S_, n=10); ball((0, .162, 0), .0055, P('ff5a3a', 30, 0, 5))
for s in (-1, 1): cyl((s * .035, .080, 0), (s * .046, .080, 0), .010, S_, n=18); cyl((s * .046, .083, 0), (s * .050, .044, .012), .0085, D, n=16, bev=.002); tor((s * .050, .036, .015), (s, 0, .2), .0085, .0032, S_, 18, 8); cyl((s * .018, .032, 0), (s * .018, .012, 0), .010, S_, n=16); box((s * .018, .007, .006), (.026, .014, .040), D, .004)
box((0, .066, .0235), (.040, .026, .003), K_, .002); [cyl((-.012 + .012 * k, .066, .024), (-.012 + .012 * k, .066, .0268), .0038, P(('40ff80', 'ffc040', 'ff4060')[k], 30, 0, 4), n=14) for k in range(3)]; cyl((.030, .062, -.023), (.030, .062, -.034), .003, B_, n=10); box((.030, .062, -.038), (.004, .022, .008), B_, .002); save('robot')
# ---- station
reset(); cyl((-.20, .035, 0), (.20, .035, 0), .013, P('2f6ab0', 45), n=20); [(cyl((s * .185, 0, 0), (s * .185, .040, 0), .014, W_, n=18, bev=.002), box((s * .185, .003, 0), (.060, .006, .044), W_, .003), [cyl((s * .185 + q * .02, .005, 0), (s * .185 + q * .02, .010, 0), .004, S_, n=6) for q in (-1, 1)]) for s in (-1, 1)]; save('handrail')
reset(); box((0, .058, 0), (.15, .11, .075), P('e4e6e8', 40), .018); box((0, .062, .038), (.11, .070, .004), P('2f6ab0', 60), .003); [box((0, .030 + k * .055, .0385), (.152, .010, .003), P('3a3d42', 80), .001) for k in range(2)]; tube([(-.04, .112, 0), (-.03, .132, 0), (.03, .132, 0), (.04, .112, 0)], .004, P('3a3d42', 80)); save('stowbag')
