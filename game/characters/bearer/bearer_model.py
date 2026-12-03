"""T2275 bearer balances (A+B): blender -b -P char.py -- <1|2|3> <outdir> [samples] [still] / -- <n> <file.glb> export"""
import bpy, bmesh, math, sys
import numpy as np
from mathutils import Vector, Matrix, noise

argv = sys.argv[sys.argv.index("--") + 1:]
D, OUT = argv[0], argv[1]
SAMPLES = int(argv[2]) if len(argv) > 2 else 128
STILL_ONLY = len(argv) > 3
PI = math.pi

bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
COL = S.collection


def mat(name, color, rough=0.8, metal=0.0, emit=None, strength=0.0, bump=0.0, bscale=40.0):
    """A principled material with optional emission and noise bump."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if emit:
        p.inputs["Emission Color"].default_value = (*emit, 1)
        p.inputs["Emission Strength"].default_value = strength
    if bump:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = bscale
        n.inputs["Detail"].default_value = 8
        b = nt.nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = bump
        nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
        nt.links.new(n.outputs["Fac"], b.inputs["Height"])
        nt.links.new(b.outputs["Normal"], p.inputs["Normal"])
    return m


def stone_mat(name, base=(0.19, 0.2, 0.22)):
    """Cold grey stone: mottled colour, cracks and grain as bump."""
    m = mat(name, base, rough=0.86, bump=0.45, bscale=6.0)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = 2.2
    n.inputs["Detail"].default_value = 10
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].position = 0.3
    r.color_ramp.elements[0].color = (base[0] * 0.45, base[1] * 0.45, base[2] * 0.5, 1)
    r.color_ramp.elements[1].position = 0.75
    r.color_ramp.elements[1].color = (base[0] * 1.5, base[1] * 1.45, base[2] * 1.4, 1)
    nt.links.new(tc.outputs["Object"], n.inputs["Vector"])
    nt.links.new(n.outputs["Fac"], r.inputs["Fac"])
    nt.links.new(r.outputs["Color"], p.inputs["Base Color"])
    return m


def new_obj(name, bm, material, smooth=True, parent=None):
    """Mesh object from a bmesh."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        for poly in me.polygons:
            poly.use_smooth = True
    o = bpy.data.objects.new(name, me)
    for mm in (material if isinstance(material, (list, tuple)) else [material]):
        me.materials.append(mm)
    COL.objects.link(o)
    if parent:
        o.parent = parent
    return o


def lathe_bm(profile, nth=120, ns=70, fold=0.0, k=9, seed=0.0, th0=0.0, th1=2 * PI, jag=0.0, caps=False,
             fold_from=0.0):
    """Revolved surface from rows (z, rx, ry, yoff), with cloth folds and a torn hem."""
    prof = np.array(profile, float)
    idx = np.arange(len(prof))
    closed = abs((th1 - th0) - 2 * PI) < 1e-6
    bm = bmesh.new()
    rows = []
    for i in range(ns + 1):
        s = i / ns
        z, rx, ry, yo = (np.interp(s * (len(prof) - 1), idx, prof[:, c]) for c in range(4))
        row = []
        n_th = nth if closed else nth + 1
        for j in range(n_th):
            th = th0 + (th1 - th0) * j / nth
            c, sn = math.cos(th), math.sin(th)
            g = max(0.0, (s - fold_from) / (1 - fold_from + 1e-9))
            amp = fold * (0.12 + 0.88 * g ** 1.4)
            w = math.sin(k * th + 2.2 * noise.noise(Vector((c * 1.5, sn * 1.5, s * 1.2 + seed))))
            w = math.copysign(abs(w) ** 0.55, w)
            f = amp * (0.75 * w + 0.5 * noise.noise(Vector((c * 4, sn * 4, s * 2 + seed))))
            zz = z
            if jag and s > 0.9:
                zz += jag * abs(noise.noise(Vector((c * 7, sn * 7, seed + 5)))) * (s - 0.9) / 0.1
            row.append(bm.verts.new((rx * c * (1 + f), yo + ry * sn * (1 + f), zz)))
        rows.append(row)
    for i in range(ns):
        a, b = rows[i], rows[i + 1]
        n = len(a)
        for j in range(n if closed else n - 1):
            j2 = (j + 1) % n
            bm.faces.new((a[j], a[j2], b[j2], b[j]))
    if caps:
        for row in (rows[0], rows[-1]):
            ctr = sum((v.co for v in row), Vector()) / len(row)
            cv = bm.verts.new(ctr)
            for j in range(len(row)):
                bm.faces.new((row[j], row[(j + 1) % len(row)], cv))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cone_bm(p0, p1, r0, r1, seg=24, bm=None):
    """Tapered closed cylinder between two points."""
    bm = bm or bmesh.new()
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    m = Matrix.Translation((p0 + p1) / 2) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r0, radius2=r1,
                          depth=d.length, matrix=m)
    return bm


def sphere_bm(center, scale, seg=32, bm=None):
    """Scaled UV sphere."""
    bm = bm or bmesh.new()
    m = Matrix.Translation(center) @ Matrix.Diagonal((*scale, 1))
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1.0, matrix=m)
    return bm


def box_bm(center, size, bm=None, rot=0.0):
    """Box, optionally turned about z."""
    bm = bm or bmesh.new()
    m = Matrix.Translation(center) @ Matrix.Rotation(rot, 4, "Z") @ Matrix.Diagonal((*size, 1))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    return bm


def tube(name, pts, radius, material, parent=None):
    """Bevelled bezier curve through points."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = radius
    cu.bevel_resolution = 4
    sp = cu.splines.new("BEZIER")
    sp.bezier_points.add(len(pts) - 1)
    for bp, p in zip(sp.bezier_points, pts):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = "AUTO"
    o = bpy.data.objects.new(name, cu)
    cu.materials.append(material)
    COL.objects.link(o)
    if parent:
        o.parent = parent
    return o


def point_light(name, loc, color, watts, parent=None, size=0.03):
    """Point light."""
    l = bpy.data.lights.new(name, "POINT")
    l.color, l.energy, l.shadow_soft_size = color, watts, size
    o = bpy.data.objects.new(name, l)
    o.location = loc
    COL.objects.link(o)
    if parent:
        o.parent = parent
    return o


def area_light(name, loc, target, color, watts, size, parent=None):
    """Area light aimed at a point."""
    l = bpy.data.lights.new(name, "AREA")
    l.color, l.energy, l.size = color, watts, size
    o = bpy.data.objects.new(name, l)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    COL.objects.link(o)
    if parent:
        o.parent = parent
    return o


CH = bpy.data.objects.new("CH", None)
COL.objects.link(CH)
VOID = bpy.data.materials.new("void")
VOID.use_nodes = True
_p = VOID.node_tree.nodes["Principled BSDF"]
VOID.node_tree.nodes.remove(_p)
_e = VOID.node_tree.nodes.new("ShaderNodeEmission")
_e.inputs["Strength"].default_value = 0
VOID.node_tree.links.new(_e.outputs[0], VOID.node_tree.nodes["Material Output"].inputs["Surface"])


def rim_mat(name, color, strength):
    """Transparent shell that glows only at grazing angles: a photon ring from any side."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.remove(nt.nodes["Principled BSDF"])
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].position = 0.6
    r.color_ramp.elements[1].position = 0.97
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1)
    em.inputs["Strength"].default_value = strength
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(lw.outputs["Facing"], r.inputs["Fac"])
    nt.links.new(r.outputs["Color"], mx.inputs["Fac"])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], nt.nodes["Material Output"].inputs["Surface"])
    return m


def hood(center, scale, material, peak=0.3, phi0=0.95):
    """Hood shell with a clean rim open to the front (-y) and a black void inside."""
    bm = bmesh.new()
    NA, NU = 64, 28
    rows = []
    for i in range(NU + 1):
        phi = phi0 + (PI - phi0) * i / NU
        row = []
        for j in range(NA):
            a = 2 * PI * j / NA
            x, y, z = math.sin(phi) * math.cos(a), -math.cos(phi), math.sin(phi) * math.sin(a)
            y -= 0.28 * max(0, z) * (1 - i / NU) ** 2
            z -= 0.25 * (1 - i / NU) ** 2 * (z < 0)
            if y > 0:
                y += peak * y * (0.5 + z)
                z += peak * 0.4 * y
            row.append(bm.verts.new((center[0] + x * scale[0], center[1] + y * scale[1], center[2] + z * scale[2])))
        rows.append(row)
    for i in range(NU):
        for j in range(NA):
            j2 = (j + 1) % NA
            bm.faces.new((rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = new_obj("hood", bm, material, parent=CH)
    o.modifiers.new("s", "SOLIDIFY").thickness = 0.016
    new_obj("hoodvoid", sphere_bm(center, [v * 0.8 for v in scale]), VOID, parent=CH)
    return o


def slab_cut(src, n, d0, d1, shift, rot, fill=True):
    """The part of a closed mesh between two parallel planes, cut faces as material 1."""
    bm = src.copy()
    for d, inner in ((d0, True), (d1, False)):
        r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-6, plane_co=n * d,
                                   plane_no=n, clear_inner=inner, clear_outer=not inner)
        edges = [g for g in r["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
        if edges and fill:
            f = bmesh.ops.triangle_fill(bm, use_beauty=True, edges=edges)
            for g in f["geom"]:
                if isinstance(g, bmesh.types.BMFace):
                    g.material_index = 1
                    g.smooth = False
    if not bm.faces:
        bm.free()
        return None
    c = n * ((d0 + d1) / 2)
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(shift) @ Matrix.Translation(c)
                        @ Matrix.Rotation(rot, 4, n) @ Matrix.Translation(-c))
    return bm


EXPORT = OUT.endswith(".glb")
Q = 0.5 if EXPORT else 1.0
N = Vector((0.12, -0.05, 1)).normalized()
GAP = 0.014


def chip(bm, n, d0, d1, seed):
    """Nicks in a slab's cut rims and a rough outer face."""
    bm.normal_update()
    col = bm.loops.layers.color.new("Col")
    for v in bm.verts:
        h = v.co.dot(n)
        rim = abs(h - d0) < 1e-4 or abs(h - d1) < 1e-4
        # a piece with no row between its cuts (an arm) glows less
        k = 0.0 if not rim else (0.3 if all(min(abs(e.other_vert(v).co.dot(n) - d0), abs(e.other_vert(v).co.dot(n) - d1)) < 1e-4
                                            for e in v.link_edges) else 1.0)
        for l in v.link_loops:
            l[col] = (k, k, k, 1)
        c = noise.noise(v.co * 11 + Vector((seed, 0, 0)))
        if abs(h - d0) < 1e-4 or abs(h - d1) < 1e-4:
            c2 = noise.noise(v.co * 3.1 + Vector((0, seed, 0)))
            side = v.normal - n * v.normal.dot(n)
            v.co -= side * (max(0.0, c - 0.05) * 0.16 + max(0.0, c2 - 0.15) * 0.22)
        else:
            v.co += v.normal * c * 0.005


def slabs(src, big=True, top=9.0):
    """The body as chipped slabs out of step; yields (i, mid, bmesh)."""
    d, i = -0.1, 0
    while d < 2.05:
        th = 0.07 + 0.11 * abs(math.sin(i * 1.7)) ** 1.5
        sx, sy = 0.012 * math.sin(i * 0.9), 0.009 * math.cos(i * 1.3)
        if big and d < top:
            sx, sy = {2: (0.075, 0.01), 4: (-0.06, 0.035), 7: (0.05, -0.02), 10: (-0.035, 0.01)}.get(i, (sx, sy))
        bm = slab_cut(src, N, d, d + th, Vector((0, 0, 0)), 0)
        if bm:
            chip(bm, N, d, d + th, i * 3.7)
            c = N * (d + th / 2)
            bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation((sx, sy, 0)) @ Matrix.Translation(c)
                                @ Matrix.Rotation(math.radians(3) * math.sin(i * 0.7), 4, N) @ Matrix.Translation(-c))
            yield i, d + th / 2, bm
        d += th + GAP
        i += 1


def bands(profile, material, cuts, name, **kw):
    """A cloth shell cut where the body is cut: bands out of step."""
    src = lathe_bm(profile, nth=int(120 * Q), **kw)
    for i, (d0, d1, sx, sy) in enumerate(cuts):
        bm = slab_cut(src, N, d0, d1, Vector((sx, sy, 0)), 0, fill=False)
        if bm:
            o = new_obj(f"{name}{i}", bm, material, parent=CH)
            o.modifiers.new("s", "SOLIDIFY").thickness = 0.014
    src.free()


def bearer(cloth, lantern, lit=True):
    """The bearer: a carved stone pilgrim in slabs, cloth over part of him, his light in the cuts."""
    stone = stone_mat("bstone", (0.06, 0.062, 0.072))
    nt = stone.node_tree
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    edge = nt.nodes.new("ShaderNodeValToRGB")
    edge.color_ramp.elements[0].position = 0.52
    edge.color_ramp.elements[1].position = 0.62
    mix = nt.nodes.new("ShaderNodeMixRGB")
    mix.inputs[2].default_value = (0.3, 0.3, 0.32, 1)
    p = nt.nodes["Principled BSDF"]
    base = p.inputs["Base Color"].links[0].from_socket
    nt.links.new(geo.outputs["Pointiness"], edge.inputs["Fac"])
    nt.links.new(edge.outputs["Color"], mix.inputs["Fac"])
    nt.links.new(base, mix.inputs[1])
    nt.links.new(mix.outputs[0], p.inputs["Base Color"])
    cut = mat("cut", (0.5, 0.6, 0.7), emit=(0.5, 0.7, 1.0), strength=0.9)
    echo = mat("echo", (0.1, 0.1, 0.2), emit=(0.45, 0.42, 0.9), strength=0.12)
    soot = mat("soot", (0.03, 0.028, 0.03), rough=0.97, bump=0.22, bscale=55)
    wool = mat("wool", (0.07, 0.066, 0.062), rough=0.95, bump=0.22, bscale=55)
    wood = mat("wood", (0.07, 0.045, 0.028), rough=0.7, bump=0.6, bscale=25)
    iron = mat("iron", (0.03, 0.03, 0.032), rough=0.45, metal=1.0)
    flame = mat("flame", (1, 0.55, 0.15), emit=(1.0, 0.5, 0.12), strength=60 if lit else 0)

    if cloth == "none":
        head = [(1.95, .001, .001, .06), (1.92, .05, .07, .055), (1.83, .125, .15, .03), (1.71, .145, .17, .01),
                (1.61, .12, .13, 0), (1.55, .13, .115, 0)]
    else:
        head = [(1.6, .001, .001, 0), (1.585, .09, .09, 0), (1.55, .11, .1, 0)]
    body = head + [(1.47, .225, .13, 0), (1.38, .245, .15, .005), (1.05, .21, .16, .01), (.6, .26, .22, .03),
                   (.02, .35, .33, .07), (.0, .001, .001, .07)]
    src = lathe_bm(body, fold=0.09, k=8, seed=7, fold_from=0.55, ns=int(110 * Q), nth=int(120 * Q))
    seg = int(24 * Q)
    cone_bm((-0.25, 0, 1.4), (-0.34, -0.03, 1.08), 0.06, 0.05, bm=src, seg=seg)
    cone_bm((-0.34, -0.03, 1.08), (-0.35, -0.1, 0.78), 0.05, 0.035, bm=src, seg=seg)
    hand = Vector((0.36, -0.235, 1.2))
    cone_bm((0.25, 0, 1.4), (0.34, -0.07, 1.14), 0.06, 0.05, bm=src, seg=seg)
    cone_bm((0.34, -0.07, 1.14), hand + Vector((0, 0.01, 0.0)), 0.05, 0.036, bm=src, seg=seg)
    mids = []
    for i, mid, bm in slabs(src, top=9.0 if cloth != "mantle" else 1.12):
        new_obj(f"slab{i}", bm, [stone, cut], False, CH)
        mids.append(mid)
    if not EXPORT:
        for mid in mids:
            for k in (0.0,):
                bm = slab_cut(src, N, mid + k, mid + k + 0.004, Vector((0.34, 0.16, 0)), 0, fill=False)
                if bm:
                    new_obj("echo", bm, [echo, echo], False, CH)
    src.free()

    if cloth != "none":
        hood((0, 0.015, 1.71), (0.135, 0.16, 0.165), soot, peak=0.5)
        new_obj("cowl", sphere_bm((0, 0.02, 1.565), (0.19, 0.16, 0.05)), soot, parent=CH)
    if cloth == "mantle":
        mantle = [(1.6, .085, .09, 0), (1.52, .215, .135, 0), (1.43, .29, .175, .01), (1.25, .33, .21, .02),
                  (1.08, .35, .235, .03)]
        bands(mantle, soot, [(1.0, 1.36, 0.035, 0.012), (1.376, 1.7, 0, 0)], "mantle", fold=0.1, k=8, seed=4, jag=0.3,
              ns=int(40 * Q))
    if cloth == "cloak":
        cloak = [(1.6, .085, .09, 0), (1.52, .215, .135, 0), (1.43, .29, .175, .01), (1.1, .33, .22, .02),
                 (.6, .36, .29, .04), (.04, .44, .41, .09)]
        cuts, d, i = [], -0.2, 0
        while d < 1.7:
            th = 0.24 + 0.1 * math.sin(i * 2.1)
            cuts.append((d, d + th, 0.055 * math.sin(i * 1.9 + 1), 0.03 * math.cos(i * 1.3)))
            d += th + 0.03
            i += 1
        bands(cloak, wool, cuts, "cloak", fold=0.15, k=10, seed=1, jag=0.14, ns=int(70 * Q))

    if lantern:
        tube("staff", [(0.37, -0.2, 0.0), (0.355, -0.24, 1.0), (0.36, -0.235, 1.6), (0.35, -0.25, 2.06),
                       (0.35, -0.32, 2.2), (0.35, -0.44, 2.21), (0.35, -0.51, 2.12), (0.35, -0.5, 2.04)], 0.017, wood,
             parent=CH)
        lx, ly, lz = 0.35, -0.5, 1.8
        tube("chain", [(lx, ly, 2.05), (lx, ly, lz + 0.13)], 0.004, iron, parent=CH)
        new_obj("cap", cone_bm((lx, ly, lz + 0.075), (lx, ly, lz + 0.135), 0.068, 0.012, seg=6), iron, False, CH)
        new_obj("base", cone_bm((lx, ly, lz - 0.085), (lx, ly, lz - 0.07), 0.058, 0.058, seg=6), iron, False, CH)
        cage = new_obj("cage", cone_bm((lx, ly, lz - 0.07), (lx, ly, lz + 0.075), 0.052, 0.052, seg=6), iron, False, CH)
        cage.modifiers.new("w", "WIREFRAME").thickness = 0.008
        new_obj("flame", sphere_bm((lx, ly, lz - 0.01), (0.016, 0.016, 0.04), seg=16), flame, parent=CH)
        if lit and not EXPORT:
            point_light("lamp", (lx, ly, lz), (1.0, 0.56, 0.2), 130, CH, size=0.02)


def join(names, out):
    """Objects whose name starts with one of names, modifiers applied, as one object."""
    objs = [o for o in CH.children if o.name.startswith(names)]
    if not objs:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = out
    me = bpy.context.view_layer.objects.active.data
    for c in [c for c in me.color_attributes if c.name != "Col"]:
        me.color_attributes.remove(c)
    if me.color_attributes:
        me.color_attributes.active_color = me.color_attributes[0]
        me.color_attributes.render_color_index = 0


{"1": lambda: bearer("none", False), "2": lambda: bearer("mantle", True), "3": lambda: bearer("cloak", True)}[D]()
if EXPORT:
    bpy.context.window.scene = S
    join(("slab",), "stone")
    join(("hood", "cowl", "mantle", "cloak"), "cloth")
    join(("staff", "chain", "cap", "base", "cage"), "prop")
    join(("flame",), "flame")
    bpy.ops.export_scene.gltf(filepath=OUT, export_apply=True, export_yup=True, export_vertex_color="ACTIVE")
    sys.exit(0)


# --- render setup
S.render.engine = "CYCLES"
S.cycles.device = "CPU"
S.cycles.samples = SAMPLES
S.cycles.use_denoising = True
S.cycles.sample_clamp_indirect = 3.0
S.render.image_settings.file_format = "PNG"
S.world = bpy.data.worlds.new("w")
S.world.use_nodes = True
wn = S.world.node_tree
bg = wn.nodes["Background"]
bg.inputs["Color"].default_value = (0.012, 0.013, 0.016, 1)

cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
COL.objects.link(cam)
S.camera = cam
rig = bpy.data.objects.new("rig", None)
COL.objects.link(rig)
cam.parent = rig
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.5
cam.location = (0, -9, 1.02)
cam.rotation_euler = (PI / 2, 0, 0)
studio = [area_light("key", (-4.2, -2.6, 3.3), (0, 0, 1.1), (1, 0.93, 0.85), 260, 2, rig),
          area_light("fill", (3, -3, 0.8), (0, 0, 1.0), (0.6, 0.7, 1), 45, 3, rig),
          area_light("rim", (1.8, 4, 3.2), (0, 0, 1.2), (0.8, 0.85, 1), 520, 2, rig)]
S.render.film_transparent = True
S.render.resolution_x, S.render.resolution_y = 800, 1200
for name, ang in (() if STILL_ONLY else (("front", 0), ("side", 90), ("back", 180))):
    rig.rotation_euler = (0, 0, math.radians(ang))
    S.render.filepath = f"{OUT}/{D}-{name}.png"
    bpy.ops.render.render(write_still=True)

# --- in-world still: a ruined arcade open to the cosmos
for l in studio:
    l.hide_render = True
stone = stone_mat("stone")
stone2 = stone_mat("stone2", (0.16, 0.165, 0.185))
bm = bmesh.new()
for ix in range(-6, 7):
    for iy in range(-6, 6):
        h = 0.02 * noise.noise(Vector((ix * 3.1, iy * 2.7, 0)))
        box_bm((ix * 1.0, iy * 1.0, -0.2 + h), (0.975, 0.975, 0.4), bm=bm, rot=0.01 * noise.noise(Vector((ix, iy, 3))))
new_obj("floor", bm, stone2, False)
bm = bmesh.new()
WY, PH, AR = 3.6, 2.7, 0.95
piers = [-4.25, -1.25, 1.25, 4.25]
for px in piers:
    z, i = 0.0, 0
    while z < PH:
        h = 0.34 + 0.1 * noise.noise(Vector((px, i * 1.3, 1)))
        w = 0.62 + 0.03 * noise.noise(Vector((px, i * 2.1, 5)))
        box_bm((px + 0.01 * math.sin(i * 2.3), WY, z + h / 2), (w, w + 0.1, h - 0.012), bm=bm,
               rot=0.02 * math.sin(i * 1.9))
        z += h
        i += 1
    box_bm((px, WY, PH + 0.06), (0.78, 0.86, 0.12), bm=bm)
for a, b in zip(piers[:-1], piers[1:]):
    cx, R = (a + b) / 2, (b - a) / 2 - 0.3
    N = 13
    for i in range(N):
        t0, t1 = PI * i / N, PI * (i + 1) / N
        vs = []
        for y in (WY - 0.36, WY + 0.36):
            for t, rr in ((t0 + 0.006, R), (t1 - 0.006, R), (t1 - 0.006, R + 0.36), (t0 + 0.006, R + 0.36)):
                vs.append(bm.verts.new((cx + rr * math.cos(t), y, PH + 0.12 + rr * math.sin(t))))
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            bm.faces.new([vs[k] for k in f])
box_bm((-2.6, WY, PH + 0.12 + 1.75), (4.0, 0.7, 0.5), bm=bm)
box_bm((2.2, WY, PH + 0.12 + 1.7), (2.6, 0.7, 0.5), bm=bm, rot=0.03)
for i in range(9):
    box_bm((5.0, WY - 0.6 * i, 1.2 + 0.2 * math.sin(i)), (0.7, 0.58, 2.4 + 2.2 * abs(math.sin(i * 1.7))), bm=bm)
for i, (x, y, s) in enumerate(((-2.3, 1.9, .34), (-2.9, 2.5, .22), (2.6, 0.6, .28), (-0.9, 2.9, .18), (3.2, 2.4, .4))):
    box_bm((x, y, s * 0.4), (s * 1.6, s, s), bm=bm, rot=i * 0.9)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
new_obj("arcade", bm, stone, False)
# drifting fortress fragments beyond the arches
bm = bmesh.new()
for i in range(14):
    v = Vector((noise.noise(Vector((i, 0, 0))) * 60, 45 + 25 * noise.noise(Vector((0, i, 0))),
                6 + noise.noise(Vector((0, 0, i))) * 30))
    s = 2 + 3 * abs(noise.noise(Vector((i, i, 0))))
    box_bm(v, (s * 2, s, s * 1.3), bm=bm, rot=i)
    box_bm(v + Vector((s, 0, s)), (s, s * 0.7, s * 2), bm=bm, rot=i * 0.5)
new_obj("far", bm, stone, False)

wtc = wn.nodes.new("ShaderNodeTexCoord")
vor = wn.nodes.new("ShaderNodeTexVoronoi")
vor.inputs["Scale"].default_value = 170
star = wn.nodes.new("ShaderNodeMath")
star.operation = "LESS_THAN"
star.inputs[1].default_value = 0.024
neb = wn.nodes.new("ShaderNodeTexNoise")
neb.inputs["Scale"].default_value = 1.6
neb.inputs["Detail"].default_value = 9
nr = wn.nodes.new("ShaderNodeValToRGB")
ce = nr.color_ramp.elements
ce[0].position, ce[0].color = 0.35, (0.004, 0.005, 0.02, 1)
ce[1].position, ce[1].color = 0.8, (0.2, 0.06, 0.22, 1)
mid = nr.color_ramp.elements.new(0.58)
mid.color = (0.035, 0.03, 0.14, 1)
add = wn.nodes.new("ShaderNodeMixRGB")
add.blend_type = "ADD"
add.inputs["Fac"].default_value = 1
mul = wn.nodes.new("ShaderNodeMath")
mul.operation = "MULTIPLY"
mul.inputs[1].default_value = 6
wn.links.new(wtc.outputs["Generated"], vor.inputs["Vector"])
wn.links.new(wtc.outputs["Generated"], neb.inputs["Vector"])
wn.links.new(vor.outputs["Distance"], star.inputs[0])
wn.links.new(star.outputs[0], mul.inputs[0])
wn.links.new(neb.outputs["Fac"], nr.inputs["Fac"])
wn.links.new(nr.outputs["Color"], add.inputs[1])
wn.links.new(mul.outputs[0], add.inputs[2])
wn.links.new(add.outputs[0], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.4

sun = bpy.data.lights.new("sun", "SUN")
sun.color, sun.energy, sun.angle = (1.0, 0.66, 0.4), 0.55, math.radians(2)
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = (Vector((0.35, -1, -0.62))).to_track_quat("-Z", "Y").to_euler()
COL.objects.link(so)

CH.location = (0.35, 1.3, 0)
CH.rotation_euler = (0, 0, math.radians(205))
rig.rotation_euler = (0, 0, 0)
cam.data.type = "PERSP"
cam.data.lens = 40
cam.location = (-1.5, -3.0, 1.45)
cam.rotation_euler = (Vector((0.4, 2.2, 1.25)) - cam.location).to_track_quat("-Z", "Y").to_euler()
area_light("skyfill", (-3.5, -4, 3.6), (0.35, 1.3, 1.1), (0.55, 0.65, 1.0), 110, 4)
S.render.film_transparent = False
S.render.resolution_x, S.render.resolution_y = 1600, 900
S.render.filepath = f"{OUT}/{D}-still.png"
bpy.ops.render.render(write_still=True)
