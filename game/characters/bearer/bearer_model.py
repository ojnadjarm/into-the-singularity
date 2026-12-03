"""T2280 the Mantled Bearer, modelled: blender -b -P bearer_model.py -- <body|cloth|build|phase|glb|turn> <cache dir> [out] [views]"""
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
STAGE, CACHE = argv[0], argv[1]
OUT = argv[2] if len(argv) > 2 else ""
PI = math.pi
V = Vector

# the pose: he faces -y, leans on a crook planted ahead of his right foot, both hands on it
STAFF0, STAFF1 = V((0.13, -0.46, 0.0)), V((0.2, -0.27, 2.12))
HIP, KNEE, ANKLE = {}, {}, {}
HIP[1], KNEE[1], ANKLE[1] = V((0.095, 0.02, 0.95)), V((0.115, -0.15, 0.52)), V((0.12, -0.17, 0.09))
HIP[-1], KNEE[-1], ANKLE[-1] = V((-0.095, 0.02, 0.95)), V((-0.11, 0.035, 0.5)), V((-0.125, 0.11, 0.09))
SHOULDER = {1: V((0.19, -0.02, 1.46)), -1: V((-0.19, -0.02, 1.46))}
ELBOW = {1: V((0.3, -0.1, 1.2)), -1: V((-0.21, -0.17, 1.19))}
GRIP = {1: 1.29, -1: 1.09}
HEAD = V((0, -0.1, 1.67))


def staff_at(z):
    """The staff's axis at a height."""
    return STAFF0.lerp(STAFF1, z / STAFF1.z)


def scene():
    """The open file's scene and its collection."""
    return bpy.context.scene, bpy.context.scene.collection


def new_obj(name, bm, smooth=True):
    """Mesh object from a bmesh."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, me)
    scene()[1].objects.link(o)
    return o


def baked(o, name=None):
    """An object's mesh with its modifiers applied, as a new object (the old one removed)."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
    n = bpy.data.objects.new(name or o.name, me)
    n.matrix_world = o.matrix_world
    scene()[1].objects.link(n)
    nm = name or o.name
    bpy.data.objects.remove(o)
    n.name = nm
    return n


def ball(bm, c, s, seg=24):
    """Ellipsoid."""
    s = (s, s, s) if isinstance(s, (int, float)) else s
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1.0,
                              matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))


def limb(bm, p0, p1, r0, r1, seg=20):
    """Round-ended tapered limb between two points."""
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    m = Matrix.Translation((p0 + p1) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=d.length, matrix=m)
    ball(bm, p0, r0, seg)
    ball(bm, p1, r1, seg)


def chain(bm, pts, r0, r1):
    """Limbs through points, tapering."""
    n = len(pts) - 1
    for i in range(n):
        limb(bm, pts[i], pts[i + 1], r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, 12)


def hand(bm, side):
    """A fist closed about the staff, the wrist toward the elbow."""
    c = staff_at(GRIP[side])
    a = (STAFF1 - STAFF0).normalized()
    w = ELBOW[side] - c
    w = (w - a * w.dot(a)).normalized()
    s = a.cross(w) * side
    at = lambda phi, h, rr=0.031: c + a * h + (w * math.cos(phi) + s * math.sin(phi)) * rr
    ball(bm, c + w * 0.04, 0.001)
    limb(bm, at(0, -0.03, 0.036), at(0, 0.03, 0.036), 0.027, 0.029)
    limb(bm, at(0, -0.02, 0.05), ELBOW[side].lerp(at(0, 0, 0.05), 0.82), 0.03, 0.036)
    for i in range(4):
        h = (i - 1.5) * 0.0215
        r = 0.0112 - 0.0012 * abs(i - 1.2)
        chain(bm, [at(math.radians(d), h + 0.004 * math.sin(d)) for d in (35, 85, 135, 185, 235, 275)], r, r * 0.8)
        ball(bm, at(math.radians(60), h, 0.034), r * 1.15, 10)
    chain(bm, [at(math.radians(-d), 0.035 + d * 0.00022) for d in (20, 70, 120, 160)], 0.0125, 0.01)
    return c + w * 0.05


def body():
    """The pilgrim under the cloth: (statue parts bmesh, legs-and-hips collider bmesh)."""
    bm, low = bmesh.new(), bmesh.new()
    for b in (bm, low):
        ball(b, (0, 0.025, 0.97), (0.165, 0.12, 0.13))
        ball(b, (0, 0.0, 1.12), (0.15, 0.108, 0.15))
        for s in (1, -1):
            limb(b, HIP[s], KNEE[s], 0.088, 0.062)
            limb(b, KNEE[s], ANKLE[s], 0.058, 0.043)
            ball(b, ANKLE[s] + V((0.012 * s, -0.075, -0.035)), (0.052, 0.125, 0.05))
            ball(b, ANKLE[s] + V((0.012 * s, -0.15, -0.045)), (0.05, 0.06, 0.04))
    ball(bm, (0, -0.015, 1.32), (0.172, 0.118, 0.17))
    ball(bm, (0, 0.045, 1.4), (0.15, 0.085, 0.13))
    for s in (1, -1):
        limb(bm, (0, 0.0, 1.5), SHOULDER[s] + V((-0.03 * s, 0, 0)), 0.06, 0.066)
        limb(bm, (0, 0.03, 1.36), SHOULDER[s] + V((-0.04 * s, 0.01, -0.05)), 0.09, 0.07)
    limb(bm, (0, -0.01, 1.47), (0, -0.07, 1.6), 0.052, 0.048)
    for s in (1, -1):
        ball(bm, SHOULDER[s], 0.068)
        limb(bm, SHOULDER[s], ELBOW[s], 0.064, 0.058)
        wrist = hand(bm, s)
        # the sleeve: a bell that widens to the wrist and hangs under it
        cuff = ELBOW[s].lerp(wrist, 0.8)
        limb(bm, ELBOW[s], cuff, 0.062, 0.07)
        ball(bm, cuff + V((0, 0.01, -0.045)), (0.05, 0.062, 0.075))
        ball(bm, ELBOW[s] + V((0, 0.02, -0.03)), (0.06, 0.07, 0.07))
    return bm, low


def skirt_bm(nth=200, ns=72):
    """The robe below the belt before it falls: a gathered cone; row 0 is the belt."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rows = []
    for i in range(ns + 1):
        s = i / ns
        z = 1.09 - 1.045 * s
        rx, ry, cy = 0.178 + 0.25 * s, 0.135 + 0.27 * s, 0.01 - 0.075 * s
        row = []
        for j in range(nth):
            th = 2 * PI * j / nth
            c, sn = math.cos(th), math.sin(th)
            g = 0.03 * math.sin(26 * th) * (1 - s) ** 3
            g += (0.02 + 0.07 * s) * math.sin(9 * th + 2.5 * noise.noise(V((c * 1.3, sn * 1.3, 4.0)))) * s ** 0.7
            row.append(bm.verts.new((rx * c * (1 + g), cy + ry * sn * (1 + g), z)))
        rows.append(row)
    for i in range(ns):
        for j in range(nth):
            j2 = (j + 1) % nth
            f = bm.faces.new((rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]))
            for l, (a, b) in zip(f.loops, ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1))):
                l[uv].uv = (a / nth, b / ns)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, rows


def drape(cloth, pins, colliders, frames, bend=1.0, mass=0.3, selfc=True, stiff=18.0):
    """Let a cloth fall on colliders and keep the shape it comes to rest in."""
    S = scene()[0]
    for c in colliders:
        m = c.modifiers.new("col", "COLLISION")
        c.collision.thickness_outer = 0.012
        c.collision.cloth_friction = 12
    g = cloth.vertex_groups.new(name="pin")
    for idx, w in pins.items():
        g.add([idx], w, "REPLACE")
    m = cloth.modifiers.new("cloth", "CLOTH")
    st = m.settings
    st.quality, st.mass = 10, mass
    st.tension_stiffness = st.compression_stiffness = stiff
    st.shear_stiffness, st.bending_stiffness = stiff * 0.4, bend
    st.tension_damping = st.compression_damping = st.shear_damping = 8
    st.air_damping = 2.0
    st.vertex_group_mass = "pin"
    cs = m.collision_settings
    cs.use_collision, cs.distance_min, cs.collision_quality = True, 0.006, 4
    cs.use_self_collision, cs.self_distance_min = selfc, 0.004
    m.point_cache.frame_start, m.point_cache.frame_end = 1, frames
    S.frame_start, S.frame_end = 1, frames
    for f in range(1, frames + 1):
        S.frame_set(f)
        if f % 10 == 0:
            print("DRAPE", cloth.name, f, flush=True)
    out = baked(cloth)
    for c in colliders:
        c.modifiers.remove(c.modifiers["col"])
    S.frame_set(1)
    return out


def remesh(o, size, smooth=0):
    """Voxel remesh in place: one watertight skin."""
    m = o.modifiers.new("r", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", size, True
    if smooth:
        s = o.modifiers.new("s", "SMOOTH")
        s.factor, s.iterations = 0.5, smooth
    return baked(o)


def stage_body():
    """body.blend: the statue (pilgrim and his fallen robe, one stone skin), the hood's former, the legs."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bm, low = body()
    legs = remesh(new_obj("legs", low), 0.012, 2)
    sk, rows = skirt_bm()
    pins = {v.index: 1.0 for r in rows[:2] for v in r}
    skirt = drape(new_obj("skirt", sk), pins, [legs], 70, bend=1.6, mass=0.35)
    # closed: belt and hem capped, so the robe is solid stone
    sb = bmesh.new()
    sb.from_mesh(skirt.data)
    sb.verts.ensure_lookup_table()
    nth = len(rows[0])
    for ring, z in ((sb.verts[:nth], None), (sb.verts[-nth:], 0.03)):
        ctr = sum((v.co for v in ring), V()) / nth
        cv = sb.verts.new(ctr)
        for j in range(nth):
            sb.faces.new((ring[j], ring[(j + 1) % nth], cv))
    bmesh.ops.recalc_face_normals(sb, faces=sb.faces)
    sb.to_mesh(skirt.data)
    sb.free()
    # the rope at his waist, its knot and two ends
    for j in range(64):
        t0, t1 = 2 * PI * j / 64, 2 * PI * (j + 1) / 64
        p = lambda t, k: V(((0.185 + 0.008 * math.cos(9 * t + k)) * math.cos(t), 0.01 + (0.142 + 0.008 * math.cos(9 * t + k)) * math.sin(t),
                            1.085 + 0.008 * math.sin(9 * t + k) - 0.02 * math.cos(t - 1.2)))
        for k in (0, PI):
            limb(bm, p(t0, k), p(t1, k), 0.011, 0.011, 8)
    kn = V((0.1, -0.135, 1.07))
    ball(bm, kn, (0.03, 0.024, 0.028))
    chain(bm, [kn, kn + V((0.02, -0.03, -0.1)), kn + V((0.03, -0.045, -0.25)), kn + V((0.025, -0.05, -0.36))], 0.012, 0.011)
    chain(bm, [kn, kn + V((-0.02, -0.025, -0.09)), kn + V((-0.03, -0.045, -0.2)), kn + V((-0.035, -0.05, -0.27))], 0.012, 0.011)
    for e in (kn + V((0.025, -0.05, -0.37)), kn + V((-0.035, -0.05, -0.28))):
        ball(bm, e, (0.016, 0.016, 0.022), 10)
    st = new_obj("statue", bm)
    bm2 = bmesh.new()
    bm2.from_mesh(st.data)
    bm2.from_mesh(skirt.data)
    bm2.to_mesh(st.data)
    bm2.free()
    bpy.data.objects.remove(skirt)
    st = remesh(st, 0.005, 3)
    fm = bmesh.new()
    ball(fm, HEAD, (0.088, 0.108, 0.118))
    ball(fm, HEAD + V((0, 0.03, 0.035)), (0.1, 0.11, 0.105))
    limb(fm, (0, -0.01, 1.47), (0, -0.07, 1.6), 0.052, 0.048)
    new_obj("former", fm)
    print("STATUE tris", sum(len(p.vertices) - 2 for p in st.data.polygons))
    bpy.ops.wm.save_as_mainfile(filepath=f"{CACHE}/body.blend")


def clay_turn(names, out, res=(520, 780), views=(("front", 0), ("side", 90), ("back", 180), ("tq", 215)), samples=24):
    """Quick grey turnaround of the named objects, one strip."""
    S, col = scene()
    S.render.engine, S.cycles.device, S.cycles.samples, S.cycles.use_denoising = "CYCLES", "CPU", samples, True
    S.world = bpy.data.worlds.new("w")
    S.world.use_nodes = True
    S.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.05, 0.05, 0.06, 1)
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.hide_render = o.name not in names
            if not o.data.materials:
                m = bpy.data.materials.new("clay")
                m.diffuse_color = (0.5, 0.5, 0.5, 1)
                o.data.materials.append(m)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    col.objects.link(cam)
    S.camera = cam
    rig = bpy.data.objects.new("rig", None)
    col.objects.link(rig)
    cam.parent = rig
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.3
    cam.location, cam.rotation_euler = (0, -9, 1.1), (PI / 2, 0, 0)
    for nm, loc, e, sz in (("key", (-4, -3, 3.5), 300, 2), ("fill", (3, -3, 0.8), 50, 3), ("rim", (1.8, 4, 3.2), 400, 2)):
        l = bpy.data.lights.new(nm, "AREA")
        l.energy, l.size = e, sz
        lo = bpy.data.objects.new(nm, l)
        lo.location = loc
        lo.rotation_euler = (V((0, 0, 1.1)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
        col.objects.link(lo)
        lo.parent = rig
    S.render.resolution_x, S.render.resolution_y = res
    files = []
    for nm, ang in views:
        rig.rotation_euler = (0, 0, math.radians(ang))
        S.render.filepath = f"{out}-{nm}.png"
        bpy.ops.render.render(write_still=True)
        files.append(S.render.filepath)
    from PIL import Image
    ims = [Image.open(f) for f in files]
    strip = Image.new("RGB", (res[0] * len(ims), res[1]))
    for i, im in enumerate(ims):
        strip.paste(im.convert("RGB"), (i * res[0], 0))
    strip.save(f"{out}.jpg", quality=85)
    for f in files:
        os.remove(f)


# the hood and mantle, one cloth: rings from the face's rim over the head, down the neck, out over the shoulders
# (s, the ring's back/top point (y, z), its front/bottom point (y, z), half width, the sides' lift)
RINGS = [(0.00, (-0.262, 1.79), (-0.235, 1.515), 0.112, 0.0),
         (0.07, (-0.19, 1.838), (-0.225, 1.505), 0.126, 0.0),
         (0.16, (-0.09, 1.855), (-0.215, 1.495), 0.134, 0.0),
         (0.25, (0.05, 1.82), (-0.21, 1.49), 0.137, 0.0),
         (0.33, (0.125, 1.725), (-0.205, 1.485), 0.137, 0.01),
         (0.41, (0.115, 1.62), (-0.2, 1.48), 0.14, 0.02),
         (0.47, (0.11, 1.565), (-0.2, 1.475), 0.165, 0.035),
         (0.53, (0.14, 1.52), (-0.215, 1.46), 0.24, 0.045),
         (0.60, (0.18, 1.45), (-0.25, 1.43), 0.32, 0.035),
         (0.75, (0.26, 1.25), (-0.34, 1.32), 0.42, 0.0),
         (1.00, (0.37, 0.93), (-0.46, 1.10), 0.52, 0.0)]
NECK = 0.47


def ring_at(s):
    """The ring's numbers at s, Catmull-Rom through RINGS."""
    k = np.array([[r[0], *r[1], *r[2], r[3], r[4]] for r in RINGS])
    i = int(np.clip(np.searchsorted(k[:, 0], s) - 1, 0, len(k) - 2))
    t = (s - k[i, 0]) / (k[i + 1, 0] - k[i, 0])
    p0, p1, p2, p3 = k[max(i - 1, 0)], k[i], k[i + 1], k[min(i + 2, len(k) - 1)]
    return 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)


def mantle_bm(nth=168, ns=84):
    """The hood and mantle before they fall; returns (bmesh, rows, pins)."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rows, pins = [], {}
    tear = [0.14 * (0.5 + 0.5 * noise.noise(V((math.cos(a) * 1.2, math.sin(a) * 1.2, 9.0))))
            + 0.2 * abs(noise.noise(V((math.cos(a) * 9, math.sin(a) * 9, 2.0)))) ** 1.3
            for a in (2 * PI * j / nth for j in range(nth))]
    for i in range(ns + 1):
        s0 = i / ns
        row = []
        for j in range(nth):
            a = 2 * PI * j / nth
            s = s0 if s0 < 0.62 else 0.62 + (s0 - 0.62) * (1 - tear[j])
            _, by, bz, fy, fz, w, lift = ring_at(s)
            c = V((0, (by + fy) / 2, (bz + fz) / 2))
            u = V((0, (by - fy) / 2, (bz - fz) / 2))
            ca, sa = math.cos(a), math.sin(a)
            cape = max(0.0, (s - 0.5) / 0.5)
            g = 1 + 0.07 * cape * math.sin(11 * a + 2.0 * noise.noise(V((ca * 1.5, sa * 1.5, 1.0))))
            # the rim: an arch, narrow at the brow
            arch = 1 - 0.22 * max(0.0, ca) ** 2 * max(0.0, 1 - s / 0.1)
            v = bm.verts.new(c + u * ca * g + V((w * sa * g * arch, 0, lift * sa * sa)))
            row.append(v)
            chin = max(0.0, -ca - 0.75) / 0.25 if s < NECK + 0.02 else 0.0
            pin = max(1.0 if i < 3 else 0.0, 0.5 if i == 3 else 0.0, chin)
            if pin > 0:
                pins[v] = min(1.0, pin)
        rows.append(row)
    for i in range(ns):
        s = (i + 0.5) / ns
        open_ = math.radians(26) * max(0.0, (s - NECK) / (1 - NECK)) ** 0.7
        for j in range(nth):
            a = 2 * PI * (j + 0.5) / nth
            if s > NECK and abs(a - PI) < open_ + 0.02:
                continue
            # tears run up from the hem
            if any(j == round(deg / 360 * nth) and s > s0 for deg, s0 in ((40, 0.86), (97, 0.8), (205, 0.9), (252, 0.84), (305, 0.9))):
                continue
            j2 = (j + 1) % nth
            f = bm.faces.new((rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]))
            for l, (x, y) in zip(f.loops, ((j, i), (j + 1, i), (j + 1, i + 1), (j, i + 1))):
                l[uv].uv = (x / nth * 3.0, y / ns * 1.4)
    loose = [v for v in bm.verts if not v.link_faces]
    for v in loose:
        pins.pop(v, None)
        bm.verts.remove(v)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.verts.index_update()
    return bm, {v.index: w for v, w in pins.items()}


def clear_of(o, colliders, gap, keep=()):
    """Push a mesh's vertices out of the colliders to a gap."""
    bm = bmesh.new()
    for c in colliders:
        bm.from_mesh(c.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bvh = BVHTree.FromBMesh(bm)
    moved = 0
    for _ in range(3):
        for v in o.data.vertices:
            if v.index in keep:
                continue
            loc, n, _, d = bvh.find_nearest(v.co)
            inside = (v.co - loc).dot(n) < 0
            if inside or d < gap:
                v.co = loc + n * gap
                moved += 1
    bm.free()
    return moved


def low_copy(o, ratio, name):
    """A decimated copy."""
    c = o.copy()
    c.data = o.data.copy()
    scene()[1].objects.link(c)
    c.modifiers.new("d", "DECIMATE").ratio = ratio
    return baked(c, name)


def staff_rod():
    """The staff's shaft as a plain rod, for the cloth to fall about."""
    bm = bmesh.new()
    limb(bm, STAFF0, STAFF1, 0.024, 0.024, 12)
    return new_obj("rod", bm)


def stage_cloth():
    """cloth.blend: body.blend and the hood and mantle fallen on it."""
    bpy.ops.wm.open_mainfile(filepath=f"{CACHE}/body.blend")
    st, former = bpy.data.objects["statue"], bpy.data.objects["former"]
    for n in ("legs", "low", "rod", "mantle"):
        if n in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[n])
    low = low_copy(st, 0.08, "low")
    rod = staff_rod()
    bm, pins = mantle_bm()
    m = new_obj("mantle", bm)
    print("LOW", len(low.data.polygons), flush=True)
    print("CLEAR moved", clear_of(m, [low, former], 0.02, {i for i, w in pins.items() if w >= 1}))
    m = drape(m, pins, [low, former, rod], int(os.environ.get("FRAMES", 70)), bend=0.6, mass=0.3, stiff=15)
    bpy.data.objects.remove(rod)
    bpy.ops.wm.save_as_mainfile(filepath=f"{CACHE}/cloth.blend")


# --- build: the slabs, the light in their cuts, the cloth's finish, the crook and its lantern
N = V((0.1, -0.04, 1)).normalized()
GAP = 0.016
# from the ground up: a slab's thickness, its slip aside (x, y) and its turn in degrees
SLABS = [(0.44, 0, 0, 0), (0.2, 0.024, 0.008, 1.5), (0.11, -0.012, -0.006, -1.0), (0.22, -0.022, 0.012, -1.8),
         (0.13, 0.01, 0.0, 1.0), (0.17, 0.02, -0.01, 1.5), (0.1, -0.008, 0.006, -1.0), (0.15, 0.005, 0, 0.5),
         (0.13, -0.004, 0.003, -0.4), (0.19, 0.003, -0.002, 0.3), (0.4, 0, 0, 0)]
RNG = np.random.default_rng(7)


def slip(i, d):
    """A slab's move out of step, about its own middle."""
    _, sx, sy, deg = SLABS[i]
    c = N * d
    return Matrix.Translation((sx, sy, 0)) @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(deg), 4, N) @ Matrix.Translation(-c)


BVH = None


def section(bm, d, inner, steps=((0.005, 0), (0.018, 1)), chamfer=0.004):
    """Cut a bmesh at a plane across N and close it: rings stepped in from the rim (m in, material), then a fill of the last material; returns the rim's points."""
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=N * d, plane_no=N,
                               clear_inner=inner, clear_outer=not inner)
    bmesh.ops.remove_doubles(bm, verts=[g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMVert)], dist=0.013)
    edges = [e for e in bm.edges if e.is_boundary]
    if not edges:
        return []
    bm.normal_update()
    way = {}
    for v in {v for e in edges for v in e.verts}:
        n = v.normal - N * v.normal.dot(N)
        w = -n.normalized() if n.length > 1e-6 else V()
        # thin stone (a finger, a fold's lip): step in less
        t = BVH.ray_cast(v.co + w * 0.002, w)[3] if w.length else 0.0
        way[v] = w * min(1.0, 0.4 * (t or 0.0) / steps[-1][0])
    cur = [(e.verts[0], e.verts[1], e.verts[0], e.verts[1]) for e in edges]
    for depth, mat in steps:
        nxt = {v: bm.verts.new(v.co + way[v] * depth) for v in way}
        ne = []
        for a, b, a0, b0 in cur:
            f = bm.faces.new((a, b, nxt[b0], nxt[a0]))
            f.material_index, f.smooth = mat, False
            ne.append((nxt[a0], nxt[b0], a0, b0))
        cur = ne
    cur = [bm.edges.get((a, b)) for a, b, _, _ in cur]
    for v in way:
        v.co += N * (chamfer if inner else -chamfer)
    for g in bmesh.ops.triangle_fill(bm, use_beauty=True, edges=cur)["geom"]:
        if isinstance(g, bmesh.types.BMFace):
            g.material_index, g.smooth = steps[-1][1], False
    return [v.co.copy() for v in way]


def slab(src, i, d0, d1):
    """One slab: sawn faces with a worn arris, chips knocked off its edges."""
    bm = src.copy()
    spots = []
    for d, inner in ((d0, True), (d1, False)):
        spots += section(bm, d, inner)
    if not bm.faces:
        bm.free()
        return None
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = new_obj(f"slab{i}", bm, True)
    if spots:
        cb = bmesh.new()
        for k in RNG.choice(len(spots), size=max(2, len(spots) // 26), replace=False):
            big = RNG.random() < 0.25
            r = RNG.uniform(0.03, 0.055) if big else RNG.uniform(0.01, 0.024)
            m = (Matrix.Translation(spots[k] + V(RNG.normal(0, r * 0.35, 3)))
                 @ Matrix.Rotation(RNG.uniform(0, PI), 4, V(RNG.normal(0, 1, 3)).normalized())
                 @ Matrix.Diagonal((1, RNG.uniform(0.5, 0.9), RNG.uniform(0.35, 0.7), 1)))
            bmesh.ops.create_icosphere(cb, subdivisions=1, radius=r, matrix=m)
        cutter = new_obj("cutter", cb, False)
        b = o.modifiers.new("b", "BOOLEAN")
        b.operation, b.object, b.solver, b.use_self = "DIFFERENCE", cutter, "EXACT", True
        o = baked(o)
        bpy.data.objects.remove(cutter)
    for p in o.data.polygons:
        p.use_smooth = p.material_index == 0
    o.data.set_sharp_from_angle(angle=math.radians(38))
    o.data.transform(slip(i, (d0 + d1) / 2))
    print("SLAB", i, sum(len(p.vertices) - 2 for p in o.data.polygons), flush=True)
    return o


def ember(d, inset, step=0.03):
    """The light inside a cut: the section between two slabs as a grid, drawn in from their faces, dim at its edge."""
    bm = bmesh.new()
    col = bm.loops.layers.float_color.new("Col")
    ex = V((1, 0, 0))
    ex = (ex - N * ex.dot(N)).normalized()
    ey = N.cross(ex)
    pts = {}
    for i in range(-22, 23):
        for j in range(-22, 23):
            p = N * d + ex * i * step + ey * j * step
            loc, n, _, dist = BVH.find_nearest(p)
            if (p - loc).dot(n) < 0 and dist > inset:
                pts[i, j] = (bm.verts.new(p), min(1.0, (dist - inset) / 0.05))
    for (i, j) in list(pts):
        q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        if all(k in pts for k in q):
            f = bm.faces.new([pts[k][0] for k in q])
            for l, k in zip(f.loops, q):
                l[col] = (pts[k][1],) * 3 + (1,)
    return bm


def tube_bm(bm, pts, radii, seg=10, twist=0.0, cap=True):
    """A tube through points with a radius at each."""
    rings, up = [], V((0, 1, 0))
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        x = t.cross(up).normalized()
        up = x.cross(t).normalized()
        y = up
        rings.append([bm.verts.new(p + (x * math.cos(a) + y * math.sin(a)) * radii[i])
                      for a in (2 * PI * k / seg + twist * i for k in range(seg))])
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    if cap:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    return rings


def spline(keys, n):
    """Catmull-Rom points through keys."""
    out = []
    for i in range(len(keys) - 1):
        p0, p1, p2, p3 = keys[max(i - 1, 0)], keys[i], keys[i + 1], keys[min(i + 2, len(keys) - 1)]
        for k in range(n):
            t = k / n
            out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(keys[-1])
    return out


def torus(bm, c, axis, R, r, seg=12, sec=6, sx=1.0):
    """A ring about an axis, stretched along its own x by sx (a chain link)."""
    q = V(axis).normalized().to_track_quat("Z", "Y").to_matrix()
    pts = [V(c) + q @ V((R * sx * math.cos(a), R * math.sin(a), 0)) for a in (2 * PI * k / seg for k in range(seg + 1))]
    tube_bm(bm, pts[:-1] + [pts[0]], [r] * (seg + 1), sec, cap=False)


HOOK = V((0.215, -0.52, 2.0))
LAMP = HOOK + V((0, 0, -0.27))


def props():
    """The crook (wood, cord, iron) and the lantern hung from it; returns {material: bmesh}."""
    wood, cord, iron, glass, flame = (bmesh.new() for _ in range(5))
    # the crook: a gnarled shaft that turns over forward into a hook
    keys = [STAFF0.lerp(STAFF1, t) + V((0.008 * math.sin(t * 9), 0.008 * math.cos(t * 7), 0)) for t in np.linspace(0, 1, 9)]
    top = STAFF1
    keys += [top + V((0.005, -0.07, 0.1)), top + V((0.01, -0.17, 0.13)), top + V((0.014, -0.25, 0.07)), HOOK + V((0, 0.0, 0.012)),
             HOOK + V((0, 0.04, -0.03)), HOOK + V((0, 0.075, 0.0))]
    pts = spline(keys, 5)
    n = len(pts)
    rad = []
    for i, p in enumerate(pts):
        t = i / (n - 1)
        r = 0.0215 - 0.007 * t + 0.0035 * noise.noise(p * 9) + 0.006 * max(0, noise.noise(p * 3.1 + V((5, 0, 0))) - 0.35)
        rad.append(r * (0.55 if i == n - 1 else 1))
    tube_bm(wood, pts, rad, 9, twist=0.07)
    # cord under each hand and where the lantern hangs, an iron shoe on the foot
    def wrap(z0, z1, r, turns):
        ps = [staff_at(z0 + (z1 - z0) * k / (turns * 8)) + V((math.cos(k * PI / 4), math.sin(k * PI / 4), 0)) * r for k in range(turns * 8 + 1)]
        tube_bm(cord, ps, [0.0042] * len(ps), 5)
    wrap(GRIP[1] - 0.09, GRIP[1] + 0.085, 0.0235, 13)
    wrap(GRIP[-1] - 0.07, GRIP[-1] + 0.07, 0.025, 10)
    tube_bm(iron, [staff_at(z) for z in (-0.02, 0.0, 0.09, 0.1)], [0.006, 0.02, 0.026, 0.024], 8)
    torus(iron, staff_at(0.1), STAFF1 - STAFF0, 0.026, 0.005, 10, 5)
    torus(iron, HOOK + V((0, 0.0, 0.005)), (1, 0, 0), 0.03, 0.006, 10, 5)
    # chain: links turned a quarter each
    z = HOOK.z - 0.03
    for k in range(4):
        torus(iron, (HOOK.x, HOOK.y, z), (1, 0, 0) if k % 2 else (0, 1, 0), 0.0105, 0.0032, 8, 4, 1.0)
        z -= 0.019
    # the lantern: six posts, a roof with an eave and a finial, a foot; horn panes, a candle
    L, R, H = LAMP, 0.052, 0.15
    hexa = lambda r, z, off=0.0: [L + V((r * math.cos(a + off), r * math.sin(a + off), z)) for a in (PI / 3 * k for k in range(6))]
    def loft(b, rings, cap=True):
        vs = [[b.verts.new(p) for p in ring] for ring in rings]
        for a, c in zip(vs[:-1], vs[1:]):
            for k in range(6):
                b.faces.new((a[k], a[(k + 1) % 6], c[(k + 1) % 6], c[k]))
        if cap:
            b.faces.new(vs[0][::-1])
            b.faces.new(vs[-1])
    top = H + 0.035
    torus(iron, L + V((0, 0, top + 0.105)), (0, 1, 0), 0.016, 0.004, 10, 5)
    loft(iron, [hexa(0.004, top + 0.09), hexa(0.011, top + 0.078), hexa(0.006, top + 0.066), hexa(0.02, top + 0.05), hexa(0.048, top + 0.012),
                hexa(R + 0.02, top - 0.004), hexa(R + 0.02, top - 0.012), hexa(R + 0.004, top - 0.016)])
    loft(iron, [hexa(R + 0.004, 0.035), hexa(R + 0.012, 0.027), hexa(R + 0.012, 0.018), hexa(R - 0.004, 0.008), hexa(0.02, -0.004), hexa(0.008, -0.022)])
    for k in range(6):
        a = PI / 3 * k
        o = V((R * math.cos(a), R * math.sin(a), 0))
        tube_bm(iron, [L + o + V((0, 0, 0.03)), L + o + V((0, 0, top - 0.012))], [0.0048, 0.0048], 4)
        a2 = a + PI / 3
        o2 = V((R * math.cos(a2), R * math.sin(a2), 0))
        for zz in (0.075, 0.13):
            tube_bm(iron, [L + o + V((0, 0, zz)), L + o2 + V((0, 0, zz))], [0.003, 0.003], 4)
        m = (o + o2) / 2
        tube_bm(iron, [L + m + V((0, 0, 0.03)), L + m + V((0, 0, 0.075))], [0.0026, 0.0026], 4)
        i0, i1 = o * 0.94, o2 * 0.94
        glass.faces.new([glass.verts.new(L + q) for q in (i0 + V((0, 0, 0.035)), i1 + V((0, 0, 0.035)), i1 + V((0, 0, top - 0.014)), i0 + V((0, 0, top - 0.014)))])
    tube_bm(cord, [L + V((0, 0, 0.03)), L + V((0, 0, 0.085)), L + V((0, 0, 0.088))], [0.012, 0.0115, 0.004], 8)
    tube_bm(flame, [L + V((0, 0, z)) for z in (0.088, 0.095, 0.106, 0.12, 0.134, 0.146)], [0.002, 0.0085, 0.0105, 0.008, 0.004, 0.0006], 8)
    return {"wood": wood, "cord": cord, "iron": iron, "glass": glass, "flame": flame}


def join(objs, name):
    """Objects joined into one."""
    override = {"active_object": objs[0], "selected_editable_objects": objs, "selected_objects": objs}
    with bpy.context.temp_override(**override):
        bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def shade(objs, others=()):
    """Vertex colour Col on each object: r kept, g how open the sky is above the point, b how proud an edge it is."""
    bm = bmesh.new()
    for o in list(objs) + list(others):
        bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bvh = BVHTree.FromBMesh(bm)
    bm.free()
    dirs = []
    for k in range(20):
        zc = 1 - (k + 0.5) / 20
        rr, a = math.sqrt(1 - zc * zc), k * 2.39996
        dirs.append(V((rr * math.cos(a), rr * math.sin(a), zc)))
    for o in objs:
        me = o.data
        b = bmesh.new()
        b.from_mesh(me)
        b.normal_update()
        col = b.loops.layers.float_color.get("Col") or b.loops.layers.float_color.new("Col")
        had = "Col" in me.color_attributes
        for v in b.verts:
            n = v.normal
            if n.length < 0.5:
                continue
            q = V((0, 0, 1)).rotation_difference(n)
            open_ = 0.0
            for d in dirs:
                w = q @ d
                hit = bvh.ray_cast(v.co + n * 0.004, w, 0.35)
                open_ += 1.0 if hit[0] is None else (hit[3] / 0.35) ** 2 * 0.6
            ao = open_ / len(dirs)
            cv = sum(((e.other_vert(v).co - v.co).normalized().dot(n) for e in v.link_edges), 0.0) / max(1, len(v.link_edges))
            wear = min(1.0, max(0.0, -cv * 2.2))
            for l in v.link_loops:
                r = l[col][0] if had else 0.0
                l[col] = (r, ao, wear, 1)
        b.to_mesh(me)
        b.free()


def skin_only(o):
    """Drop the faces no ray leaves from: what the remesh kept inside him."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bvh = BVHTree.FromBMesh(bm)
    dirs = [V((math.sqrt(1 - z * z) * math.cos(k * 2.39996), math.sqrt(1 - z * z) * math.sin(k * 2.39996), z))
            for k, z in ((k, 1 - 2 * (k + 0.5) / 40) for k in range(40))]
    inside = []
    for f in bm.faces:
        c = f.calc_center_median() + f.normal * 0.002
        if all(bvh.ray_cast(c, w)[0] is not None for w in dirs if w.dot(f.normal) > 0.05):
            inside.append(f)
    print("INSIDE", len(inside), "of", len(bm.faces), flush=True)
    bmesh.ops.delete(bm, geom=inside, context="FACES")
    bm.to_mesh(o.data)
    bm.free()
    return o


def stage_build():
    """Assemble him from cloth.blend: stone, ember, cloth, prop, glass, flame, echo."""
    bpy.ops.wm.open_mainfile(filepath=f"{CACHE}/cloth.blend")
    S, col = scene()
    st, mantle = bpy.data.objects["statue"], bpy.data.objects["mantle"]
    for n in ("former", "low", "legs"):
        if n in bpy.data.objects:
            bpy.data.objects.remove(bpy.data.objects[n])
    mats = {n: bpy.data.materials.new(n) for n in ("bstone", "cut", "ember", "soot", "void", "wood", "cord", "iron", "glass", "flame", "echo")}
    st.modifiers.new("d", "DECIMATE").ratio = 0.16
    st = skin_only(baked(st))
    for k, m in enumerate(mats.values()):
        m.diffuse_color = (k / 12, 0.5, 0.5, 1)
    tris = sum(len(p.vertices) - 2 for p in st.data.polygons)
    st.modifiers.new("d", "DECIMATE").ratio = 12500 / tris
    st = baked(st)
    # his ghost one slice over: the whole of him, coarse
    e = st.copy()
    e.data = st.data.copy()
    col.objects.link(e)
    e2 = mantle.copy()
    e2.data = mantle.data.copy()
    col.objects.link(e2)
    e2.modifiers.new("s", "SOLIDIFY").thickness = 0.03
    e2 = baked(e2)
    e = join([e, e2], "echo")
    e = remesh(e, 0.03, 12)
    e.modifiers.new("d", "DECIMATE").ratio = 3200 / sum(len(p.vertices) - 2 for p in e.data.polygons)
    e = baked(e)
    e.data.materials.clear()
    e.data.materials.append(mats["echo"])
    for p in e.data.polygons:
        p.use_smooth = True
    # stone: nothing above the collar (the hood is empty), then the slabs
    src = bmesh.new()
    src.from_mesh(st.data)
    bmesh.ops.bisect_plane(src, geom=src.verts[:] + src.edges[:] + src.faces[:], dist=1e-6, plane_co=(0, 0, 1.535), plane_no=(0, 0, 1), clear_outer=True)
    holes = [e_ for e_ in src.edges if len(e_.link_faces) == 1]
    bmesh.ops.triangle_fill(src, use_beauty=True, edges=holes)
    bmesh.ops.recalc_face_normals(src, faces=src.faces)
    bpy.data.objects.remove(st)
    global BVH
    BVH = BVHTree.FromBMesh(src)
    slabs, embers, d = [], bmesh.new(), -0.3
    embers.loops.layers.float_color.new("Col")
    for i, (th, sx, sy, deg) in enumerate(SLABS):
        o = slab(src, i, d, d + th)
        if o:
            o.data.materials.append(mats["bstone"])
            o.data.materials.append(mats["cut"])
            slabs.append(o)
        if i + 1 < len(SLABS):
            a, b = V(SLABS[i][1:3]), V(SLABS[i + 1][1:3])
            eb = ember(d + th + GAP / 2, 0.03 + (a - b).length)
            if eb.faces:
                bmesh.ops.transform(eb, verts=eb.verts, matrix=Matrix.Translation(((a.x + b.x) / 2, (a.y + b.y) / 2, 0)))
                tmp = bpy.data.meshes.new("t")
                eb.to_mesh(tmp)
                eb.free()
                embers.from_mesh(tmp)
                bpy.data.meshes.remove(tmp)
        d += th + GAP
    src.free()
    stone = join(slabs, "stone")
    em = new_obj("ember", embers, False)
    em.data.materials.append(mats["ember"])
    # cloth: coarser, a turned hem about the face, the dark inside the hood
    mtris = sum(len(p.vertices) - 2 for p in mantle.data.polygons)
    mantle.modifiers.new("d", "DECIMATE").ratio = 12000 / mtris
    mantle = baked(mantle, "cloth")
    b = bmesh.new()
    b.from_mesh(mantle.data)
    uv = b.loops.layers.uv.active
    sv = {v: v.link_loops[0][uv].uv.y / 1.4 for v in b.verts if v.link_loops}
    # the pinned rim's crimps smoothed out
    near = [v for v in b.verts if sv.get(v, 1) < 0.1 and not v.is_boundary]
    for _ in range(6):
        bmesh.ops.smooth_vert(b, verts=near, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    b.normal_update()
    rim = [e_ for e_ in b.edges if len(e_.link_faces) == 1 and all(sv[v] < 0.02 for v in e_.verts)]
    ctr = sum((v.co for e_ in rim for v in e_.verts), V()) / (2 * len(rim))
    r = bmesh.ops.extrude_edge_only(b, edges=rim)
    for v in (g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)):
        v.co += (ctr - v.co).normalized() * 0.014 + V((0, 0.028, 0))
        sv[v] = 0.0
    hoodf = [f for f in b.faces if all(0.035 < sv.get(v, 0) < NECK + 0.02 for v in f.verts)]
    dup = bmesh.ops.duplicate(b, geom=hoodf)
    lf = [g for g in dup["geom"] if isinstance(g, bmesh.types.BMFace)]
    for v in {v for f in lf for v in f.verts}:
        v.co -= v.normal * 0.009
    for f in lf:
        f.material_index = 1
    lfs = set(lf)
    neck = [e_ for e_ in b.edges if len(e_.link_faces) == 1 and e_.link_faces[0] in lfs and max(v.co.y for v in e_.verts) > -0.19
            and (e_.verts[0].co.z + e_.verts[1].co.z) / 2 < 1.62]
    if neck:
        cz = sum((v.co for e_ in neck for v in e_.verts), V()) / (2 * len(neck))
        cv = b.verts.new(cz)
        for e_ in neck:
            b.faces.new((e_.verts[0], e_.verts[1], cv)).material_index = 1
    bmesh.ops.reverse_faces(b, faces=[f for f in b.faces if f.material_index == 1])
    b.to_mesh(mantle.data)
    b.free()
    mantle.data.materials.append(mats["soot"])
    mantle.data.materials.append(mats["void"])
    for p in mantle.data.polygons:
        p.use_smooth = True
    parts = [stone, mantle]
    for name, bm in props().items():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        o = new_obj(name, bm, name in ("wood", "cord", "flame"))
        o.data.materials.append(mats[name])
        if name == "iron":
            o.data.set_sharp_from_angle(angle=math.radians(30))
        parts.append(o)
    shade([stone, mantle] + [o for o in parts if o.name in ("wood", "cord", "iron")])
    prop = join([o for o in parts if o.name in ("wood", "cord", "iron")], "prop")
    # a cut's own face: lit from inside, more the deeper in
    b = bmesh.new()
    b.from_mesh(stone.data)
    colr = b.loops.layers.float_color["Col"]
    sides = bmesh.new()
    sides.from_mesh(stone.data)
    bmesh.ops.delete(sides, geom=[f for f in sides.faces if f.material_index == 1], context="FACES")
    bmesh.ops.triangulate(sides, faces=sides.faces)
    bvh = BVHTree.FromBMesh(sides)
    for f in b.faces:
        for l in f.loops:
            k = min(1.0, bvh.find_nearest(l.vert.co)[3] / 0.018) if f.material_index == 1 else 0.0
            l[colr] = (k, l[colr][1], l[colr][2], 1)
    b.to_mesh(stone.data)
    b.free()
    sides.free()
    for o in (stone, mantle, prop, em, e, bpy.data.objects["glass"], bpy.data.objects["flame"]):
        print("TRIS", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.wm.save_as_mainfile(filepath=f"{CACHE}/build.blend")


def banded(o, cuts, caps=False):
    """Cut an object across N at each height, no face left astride; UV layer band: a face's band, its middle and half its thickness along N. caps: each band closed by its sawn faces (material 1, lit: Col.r)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    whole = bm.copy()
    if not bm.loops.layers.uv:
        bm.loops.layers.uv.new("UVMap")
    for d in cuts[1:-1]:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=N * d, plane_no=N)
    uv = bm.loops.layers.uv.new("band")
    for f in bm.faces:
        d = f.calc_center_median().dot(N)
        k = min(len(cuts) - 2, max(0, int(np.searchsorted(cuts, d)) - 1))
        for l in f.loops:
            l[uv].uv = ((cuts[k] + cuts[k + 1]) / 2, (cuts[k + 1] - cuts[k]) / 2)
    col = bm.loops.layers.float_color.get("Col")
    for k in range(1, len(cuts) - 1 if caps else 0):
        sec = whole.copy()
        bmesh.ops.bisect_plane(sec, geom=sec.verts[:] + sec.edges[:] + sec.faces[:], dist=1e-5, plane_co=N * cuts[k], plane_no=N, clear_inner=True, clear_outer=True)
        bmesh.ops.remove_doubles(sec, verts=sec.verts, dist=0.002)
        bmesh.ops.triangle_fill(sec, use_beauty=True, edges=sec.edges[:])
        for f in sec.faces:
            up = f.normal.dot(N) > 0
            # the band below's top, the band above's underside
            for b, top in ((k - 1, True), (k, False)):
                vs = [bm.verts.new(v.co) for v in (f.verts if up == top else reversed(f.verts))]
                nf = bm.faces.new(vs)
                nf.material_index, nf.smooth = 1, False
                for l in nf.loops:
                    l[uv].uv = ((cuts[b] + cuts[b + 1]) / 2, (cuts[b + 1] - cuts[b]) / 2)
                    l[col] = (0.9, 1, 0, 1)
        sec.free()
    whole.free()
    bm.to_mesh(o.data)
    bm.free()


def chunked(st, cloth, n=44):
    """T2288: him cut in solid chunks (Voronoi cells): his own skin and cloth a cell, closed by sawn faces (material 1, Col.r deeper in) of his solid; UV band: a chunk's middle x y, Col.a its z / 2.4."""
    S, col = scene()
    parts = []
    for o, thick in ((st, 0), (cloth, 0.03)):
        c = o.copy()
        c.data = o.data.copy()
        col.objects.link(c)
        if thick:
            c.modifiers.new("s", "SOLIDIFY").thickness = thick
            c = baked(c)
        parts.append(c)
    solid = remesh(join(parts, "solid"), 0.016, 4)
    solid.modifiers.new("d", "DECIMATE").ratio = 14000 / sum(len(p.vertices) - 2 for p in solid.data.polygons)
    solid = baked(solid)
    core = bmesh.new()
    core.from_mesh(solid.data)
    core.normal_update()
    for v in core.verts:
        v.co -= v.normal * 0.013
    bpy.data.objects.remove(solid)
    skin = bmesh.new()
    skin.from_mesh(st.data)
    n0 = len(skin.faces)
    skin.from_mesh(cloth.data)
    skin.faces.ensure_lookup_table()
    for f in skin.faces[n0:]:
        f.material_index += 2
    tri = skin.copy()
    bmesh.ops.triangulate(tri, faces=tri.faces)
    bvh = BVHTree.FromBMesh(tri)
    rng = np.random.default_rng(7)
    core.verts.ensure_lookup_table()
    seeds = []
    while len(seeds) < n:
        v = core.verts[int(rng.integers(len(core.verts)))]
        s = v.co - v.normal * rng.uniform(0.0, 0.07) + V(rng.uniform(-0.02, 0.02, 3))
        if all((s - q).length > 0.105 for q in seeds):
            seeds.append(s)
    out = bmesh.new()
    for i, s in enumerate(seeds):
        near = sorted((q for q in seeds if q is not s), key=lambda q: (q - s).length)
        pieces = []
        for src, fill in ((skin, False), (core, True)):
            bm = src.copy()
            for q in near:
                if not bm.verts or (q - s).length / 2 > max((v.co - s).length for v in bm.verts):
                    break
                pn = (q - s).normalized()
                r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=(q + s) / 2, plane_no=pn, clear_outer=True)
                edges = [g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
                if fill and edges:
                    for f in bmesh.ops.triangle_fill(bm, use_beauty=True, edges=edges)["geom"]:
                        if isinstance(f, bmesh.types.BMFace):
                            f.material_index, f.smooth = 9, False
                            if f.normal.dot(pn) < 0:
                                f.normal_flip()
            if fill:
                bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != 9], context="FACES")
                cl = bm.loops.layers.float_color.get("Col") or bm.loops.layers.float_color.new("Col")
                for f in bm.faces:
                    f.material_index = 1
                    for l in f.loops:
                        l[cl] = (min(1.0, bvh.find_nearest(l.vert.co)[3] / 0.05), 1, 0, 1)
            pieces.append(bm)
        allv = [v.co for bm in pieces for v in bm.verts]
        if not allv:
            continue
        mid = sum(allv, V()) / len(allv)
        for bm in pieces:
            uv = bm.loops.layers.uv.get("band") or bm.loops.layers.uv.new("band")
            cl = bm.loops.layers.float_color.get("Col") or bm.loops.layers.float_color.new("Col")
            for f in bm.faces:
                for l in f.loops:
                    l[uv].uv = (mid.x, mid.y)
                    l[cl] = (*l[cl][:3], mid.z / 2.4)
            tmp = bpy.data.meshes.new("t")
            bm.to_mesh(tmp)
            bm.free()
            out.from_mesh(tmp)
            bpy.data.meshes.remove(tmp)
        print("CHUNK", i, len(out.faces), flush=True)
    for b in (skin, core, tri):
        b.free()
    o = new_obj("chunks", out, False)
    for name in ("bstone", "cut", "soot", "void"):
        o.data.materials.append(bpy.data.materials[name])
    for p in o.data.polygons:
        p.use_smooth = p.material_index != 1
    return o


def stage_phase():
    """T2283, build.blend to phase.blend: body, the stone whole (never sawn), and it and the cloth in thin bands across N."""
    bpy.ops.wm.open_mainfile(filepath=f"{CACHE}/build.blend")
    S, col = scene()
    with bpy.data.libraries.load(f"{CACHE}/cloth.blend") as (src, dst):
        dst.objects = ["statue"]
    st = dst.objects[0]
    col.objects.link(st)
    st.modifiers.new("d", "DECIMATE").ratio = 0.16
    st = skin_only(baked(st))
    st.modifiers.new("d", "DECIMATE").ratio = 12500 / sum(len(p.vertices) - 2 for p in st.data.polygons)
    st = baked(st, "body")
    bm = bmesh.new()
    bm.from_mesh(st.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=(0, 0, 1.535), plane_no=(0, 0, 1), clear_outer=True)
    bm.to_mesh(st.data)
    bm.free()
    st.data.materials.clear()
    st.data.materials.append(bpy.data.materials["bstone"])
    st.data.materials.append(bpy.data.materials["cut"])
    for p in st.data.polygons:
        p.use_smooth = True
    cloth = bpy.data.objects["cloth"]
    shade([st], [cloth, bpy.data.objects["prop"]])
    whole = st.copy()
    whole.data = st.data.copy()
    whole.name = "whole"
    col.objects.link(whole)
    ch = chunked(st, cloth)
    print("TRIS", ch.name, sum(len(p.vertices) - 2 for p in ch.data.polygons))
    cuts, rng = [-0.3], np.random.default_rng(11)
    while cuts[-1] < 2.4:
        cuts.append(cuts[-1] + rng.uniform(0.022, 0.075))
    for o in (st, cloth):
        banded(o, cuts, o == st)
        print("TRIS", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons))
    bpy.ops.wm.save_as_mainfile(filepath=f"{CACHE}/phase.blend")


def nodes(m):
    """A material's node tree, its Principled and a link maker."""
    m.use_nodes = True
    nt = m.node_tree
    return nt, nt.nodes["Principled BSDF"], lambda a, b: nt.links.new(a, b)


def looks(lit=True):
    """Cycles materials for the turnaround, by name, close to the game's."""
    M = bpy.data.materials
    AMBER = (1.0, 0.5, 0.17, 1)

    def col_attr(nt):
        a = nt.nodes.new("ShaderNodeAttribute")
        a.attribute_name = "Col"
        sp = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(a.outputs["Color"], sp.inputs[0])
        return sp.outputs

    def noise_bump(nt, p, scale, strength, detail=10.0, vec="Object"):
        tc = nt.nodes.new("ShaderNodeTexCoord")
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = scale, detail
        b = nt.nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = strength
        b.inputs["Distance"].default_value = 0.01
        nt.links.new(tc.outputs[vec], n.inputs["Vector"])
        nt.links.new(n.outputs["Fac"], b.inputs["Height"])
        nt.links.new(b.outputs["Normal"], p.inputs["Normal"])
        return n

    def shaded(nt, p, base, ao_floor=0.3, wear=0.9, tone=None):
        r, g, b = col_attr(nt)
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["To Min"].default_value = ao_floor
        nt.links.new(g, mr.inputs["Value"])
        ad = nt.nodes.new("ShaderNodeMath")
        ad.operation = "MULTIPLY_ADD"
        ad.inputs[1].default_value, ad.inputs[2].default_value = wear, 1.0
        nt.links.new(b, ad.inputs[0])
        mu = nt.nodes.new("ShaderNodeMath")
        mu.operation = "MULTIPLY"
        nt.links.new(mr.outputs[0], mu.inputs[0])
        nt.links.new(ad.outputs[0], mu.inputs[1])
        mx = nt.nodes.new("ShaderNodeMixRGB")
        mx.blend_type = "MULTIPLY"
        mx.inputs["Fac"].default_value = 1
        if tone:
            nt.links.new(tone, mx.inputs[1])
        else:
            mx.inputs[1].default_value = (*base, 1)
        nt.links.new(mu.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], p.inputs["Base Color"])
        return r

    for name in ("bstone", "cut"):
        nt, p, L = nodes(M[name])
        p.inputs["Roughness"].default_value = 0.82
        n = noise_bump(nt, p, 14.0, 0.5)
        ramp = nt.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[0].color = 0.3, (0.05, 0.052, 0.058, 1)
        ramp.color_ramp.elements[1].position, ramp.color_ramp.elements[1].color = 0.75, (0.15, 0.153, 0.165, 1)
        L(n.outputs["Fac"], ramp.inputs["Fac"])
        r = shaded(nt, p, None, tone=ramp.outputs["Color"])
        sq = nt.nodes.new("ShaderNodeMath")
        sq.operation = "POWER"
        sq.inputs[1].default_value = 2.0
        L(r, sq.inputs[0])
        k = nt.nodes.new("ShaderNodeMath")
        k.operation = "MULTIPLY"
        k.inputs[1].default_value = 0.5
        L(sq.outputs[0], k.inputs[0])
        p.inputs["Emission Color"].default_value = AMBER
        L(k.outputs[0], p.inputs["Emission Strength"])
    nt, p, L = nodes(M["ember"])
    r = col_attr(nt)[0]
    k = nt.nodes.new("ShaderNodeMath")
    k.operation = "MULTIPLY_ADD"
    k.inputs[1].default_value, k.inputs[2].default_value = 1.6, 0.15
    L(r, k.inputs[0])
    p.inputs["Base Color"].default_value = (0, 0, 0, 1)
    p.inputs["Emission Color"].default_value = AMBER
    L(k.outputs[0], p.inputs["Emission Strength"])
    nt, p, L = nodes(M["soot"])
    p.inputs["Roughness"].default_value = 0.95
    p.inputs["Sheen Weight"].default_value = 0.4
    shaded(nt, p, (0.05, 0.045, 0.04), ao_floor=0.25, wear=0.5)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    hs = []
    for ax in ("X", "Y"):
        wv = nt.nodes.new("ShaderNodeTexWave")
        wv.bands_direction = ax
        wv.inputs["Scale"].default_value = 130
        wv.inputs["Distortion"].default_value = 1.5
        L(tc.outputs["UV"], wv.inputs["Vector"])
        hs.append(wv.outputs["Fac"])
    ad = nt.nodes.new("ShaderNodeMath")
    L(hs[0], ad.inputs[0])
    L(hs[1], ad.inputs[1])
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = 0.6, 0.002
    L(ad.outputs[0], bp.inputs["Height"])
    L(bp.outputs["Normal"], p.inputs["Normal"])
    nt, p, L = nodes(M["void"])
    p.inputs["Base Color"].default_value = (0, 0, 0, 1)
    p.inputs["Roughness"].default_value = 1
    p.inputs["Specular IOR Level"].default_value = 0
    for name, c, rough, metal, bs in (("wood", (0.075, 0.048, 0.03), 0.7, 0, 40), ("cord", (0.19, 0.16, 0.11), 0.9, 0, 300), ("iron", (0.05, 0.047, 0.045), 0.42, 1, 60)):
        nt, p, L = nodes(M[name])
        p.inputs["Roughness"].default_value, p.inputs["Metallic"].default_value = rough, metal
        shaded(nt, p, c, ao_floor=0.4, wear=1.5)
        noise_bump(nt, p, bs, 0.35, 6.0)
    nt, p, L = nodes(M["glass"])
    p.inputs["Base Color"].default_value = (0.3, 0.17, 0.07, 1)
    p.inputs["Roughness"].default_value = 0.35
    p.inputs["Alpha"].default_value = 0.6
    p.inputs["Emission Color"].default_value = AMBER
    p.inputs["Emission Strength"].default_value = 1.5 if lit else 0
    nt, p, L = nodes(M["flame"])
    p.inputs["Emission Color"].default_value = (1, 0.55, 0.16, 1)
    p.inputs["Emission Strength"].default_value = 60 if lit else 0
    # the echo: only his outline, pale
    m = M["echo"]
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.remove(nt.nodes["Principled BSDF"])
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.35
    rp = nt.nodes.new("ShaderNodeValToRGB")
    rp.color_ramp.elements[0].position = 0.8
    rp.color_ramp.elements[1].position = 1.0
    rp.color_ramp.elements[1].color = (0.16, 0.16, 0.16, 1)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0.62, 0.6, 0.75, 1)
    em.inputs["Strength"].default_value = 0.5
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lw.outputs["Facing"], rp.inputs["Fac"])
    nt.links.new(rp.outputs["Color"], mx.inputs["Fac"])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], nt.nodes["Material Output"].inputs["Surface"])


PARTS = ("stone", "cloth", "ember", "prop", "glass", "flame", "echo", "body", "whole", "chunks")


def stage_glb():
    """The game's model from phase.blend."""
    bpy.ops.wm.open_mainfile(filepath=f"{CACHE}/phase.blend")
    for o in list(bpy.data.objects):
        if o.name not in PARTS:
            bpy.data.objects.remove(o)
        elif "Col" in o.data.color_attributes:
            o.data.color_attributes.active_color = o.data.color_attributes["Col"]
            o.data.color_attributes.render_color_index = 0
    bpy.ops.export_scene.gltf(filepath=OUT, export_apply=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False)


def stage_turn():
    """Turnaround stills from build.blend: OUT/<view>.png, T2275's studio."""
    bpy.ops.wm.open_mainfile(filepath=f"{CACHE}/build.blend")
    S, col = scene()
    looks()
    bpy.data.objects["echo"].location = (0.3, 0.14, 0)
    bpy.data.objects["echo"].visible_shadow = False
    S.render.engine, S.cycles.device, S.cycles.samples, S.cycles.use_denoising = "CYCLES", "CPU", int(os.environ.get("SAMPLES", 96)), True
    S.cycles.sample_clamp_indirect = 3.0
    S.render.image_settings.file_format = "PNG"
    S.world = bpy.data.worlds.new("w")
    S.world.use_nodes = True
    S.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.012, 0.013, 0.016, 1)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    col.objects.link(cam)
    S.camera = cam
    rig = bpy.data.objects.new("rig", None)
    col.objects.link(rig)
    cam.parent = rig
    cam.data.type, cam.data.ortho_scale = "ORTHO", 2.5
    cam.location, cam.rotation_euler = (0, -9, 1.12), (PI / 2, 0, 0)
    for nm, loc, tgt, c, e, sz in (("key", (-4.2, -2.6, 3.3), (0, 0, 1.1), (1, 0.93, 0.85), 260, 2), ("fill", (3, -3, 0.8), (0, 0, 1.0), (0.6, 0.7, 1), 45, 3),
                                   ("rim", (1.8, 4, 3.2), (0, 0, 1.2), (0.8, 0.85, 1), 520, 2)):
        l = bpy.data.lights.new(nm, "AREA")
        l.color, l.energy, l.size = c, e, sz
        lo = bpy.data.objects.new(nm, l)
        lo.location = loc
        lo.rotation_euler = (V(tgt) - V(loc)).to_track_quat("-Z", "Y").to_euler()
        col.objects.link(lo)
        lo.parent = rig
    lp = bpy.data.lights.new("lamp", "POINT")
    lp.color, lp.energy, lp.shadow_soft_size = (1.0, 0.56, 0.2), 14, 0.01
    lo = bpy.data.objects.new("lamp", lp)
    lo.location = LAMP + V((0, 0, 0.11))
    col.objects.link(lo)
    S.render.film_transparent = True
    scale = float(os.environ.get("SCALE", 1))
    S.render.resolution_x, S.render.resolution_y = int(800 * scale), int(1200 * scale)
    views = {"front": 0, "side": 90, "back": 180, "tq": 215, "tqf": 35}
    for nm in (argv[3].split(",") if len(argv) > 3 else views):
        rig.rotation_euler = (0, 0, math.radians(views[nm]))
        S.render.filepath = f"{OUT}/{nm}.png"
        bpy.ops.render.render(write_still=True)


if STAGE == "body":
    stage_body()
    clay_turn(["statue"], f"{CACHE}/body")
if STAGE == "cloth":
    stage_cloth()
    staff_rod()
    clay_turn(["statue", "mantle", "rod"], f"{CACHE}/cloth")
if STAGE == "build":
    stage_build()
    bpy.data.objects["echo"].hide_render = True
    clay_turn(["stone", "cloth", "prop", "glass", "flame", "ember"], f"{CACHE}/build")
if STAGE == "phase":
    stage_phase()
if STAGE == "glb":
    stage_glb()
if STAGE == "turn":
    stage_turn()
