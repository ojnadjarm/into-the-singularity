"""Render the shot in headless Blender: blender -b --factory-startup -P render.py -- OUT --frames 0,96 [--scale 0.5]."""
import argparse
import os
import sys
import time

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import figure
import geo as G
import shot
import slicer as S
import world

WARM = (1.0, 0.56, 0.2)
LAMP = float(os.environ.get("LAMP", 3.0))


def nodes(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    return m, t


class N:
    """Short hands over a node tree."""

    def __init__(self, tree):
        self.t = tree

    def new(self, kind, **props):
        n = self.t.nodes.new(kind)
        for k, v in props.items():
            setattr(n, k, v)
        return n

    def link(self, a, b):
        self.t.links.new(a, b)

    def attr(self, name):
        return self.new("ShaderNodeAttribute", attribute_name=name)

    def val(self, v):
        n = self.new("ShaderNodeValue")
        n.outputs[0].default_value = v
        return n.outputs[0]

    def set(self, sock, v):
        if hasattr(v, "bl_rna") or isinstance(v, bpy.types.NodeSocket):
            self.link(v, sock)
        elif isinstance(v, (tuple, list)):
            sock.default_value = tuple(v)[:len(sock.default_value)]
        else:
            sock.default_value = v

    def vmath(self, op, a, b=None):
        n = self.new("ShaderNodeVectorMath", operation=op)
        self.set(n.inputs[0], a)
        if b is not None:
            self.set(n.inputs[3] if op == "SCALE" else n.inputs[1], b)
        return n.outputs[0]

    def math(self, op, a, b=None, clamp=False):
        n = self.new("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.set(n.inputs[0], a)
        if b is not None:
            self.set(n.inputs[1], b)
        return n.outputs[0]

    def noise(self, vec, scale, stretch=(1, 1, 1), detail=3.0, rough=0.55):
        mp = self.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = stretch
        self.link(vec, mp.inputs["Vector"])
        n = self.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        self.link(mp.outputs[0], n.inputs["Vector"])
        return n.outputs["Fac"] if "Fac" in n.outputs else n.outputs[0]

    def mixc(self, f, a, b):
        n = self.new("ShaderNodeMix", data_type="RGBA")
        self.set(n.inputs[0], f)
        self.set(n.inputs[6], a)
        self.set(n.inputs[7], b)
        return n.outputs[2]

    def ramp(self, f, lo, hi):
        n = self.new("ShaderNodeMapRange")
        self.set(n.inputs[0], f)
        n.inputs[1].default_value, n.inputs[2].default_value = lo, hi
        return n.outputs[0]

    def out(self, base, rough=0.8, height=None, bump=0.5, emit=None, emit_k=0.0, alpha=None, metal=0.0, spec=0.5):
        b = self.new("ShaderNodeBsdfPrincipled")
        self.set(b.inputs["Base Color"], base)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        b.inputs["Specular IOR Level"].default_value = spec
        if height is not None:
            bp = self.new("ShaderNodeBump")
            bp.inputs["Strength"].default_value = bump
            bp.inputs["Distance"].default_value = 0.05
            self.link(height, bp.inputs["Height"])
            self.link(bp.outputs[0], b.inputs["Normal"])
        if emit is not None:
            self.set(b.inputs["Emission Color"], emit)
            self.set(b.inputs["Emission Strength"], emit_k)
        if alpha is not None:
            self.set(b.inputs["Alpha"], alpha)
        o = self.new("ShaderNodeOutputMaterial")
        self.link(b.outputs[0], o.inputs["Surface"])


def col(c):
    return (*c, 1.0)


def stone(name, c1, c2, mortar, bw, rh, bump=0.7):
    """Coursed blocks painted in the surface's own anchor: block tones, long brush drags, drips, warm and cool."""
    m, t = nodes(name)
    n = N(t)
    uv, tone = n.attr("uv").outputs["Vector"], n.attr("tone").outputs["Fac"]
    br = n.new("ShaderNodeTexBrick")
    n.link(uv, br.inputs["Vector"])
    for k, v in (("Color1", col(c1)), ("Color2", col(c2)), ("Mortar", col(mortar)), ("Scale", 1.0), ("Mortar Size", 0.014),
                 ("Mortar Smooth", 0.4), ("Bias", 0.0), ("Brick Width", bw), ("Row Height", rh)):
        br.inputs[k].default_value = v
    tint = n.mixc(n.ramp(n.noise(uv, 0.16, detail=2.0), 0.3, 0.7), col((0.72, 0.9, 1.2)), col((1.22, 1.0, 0.74)))
    brush = n.noise(uv, 1.0, (2.6, 13.0, 2.6), 2.0, 0.65)
    dab = n.noise(uv, 1.0, (7.0, 3.0, 7.0), 1.0, 0.5)
    drip = n.noise(uv, 1.0, (2.2, 0.2, 2.2), 1.0)
    k = n.math("MULTIPLY", n.math("MULTIPLY", n.ramp(brush, 0.25, 0.75), n.ramp(drip, 0.2, 0.8)), tone)
    k = n.math("MULTIPLY", n.math("ADD", n.math("MULTIPLY", k, 1.7), 0.32), n.math("ADD", n.math("MULTIPLY", dab, 0.5), 0.75))
    base = n.vmath("SCALE", n.vmath("MULTIPLY", br.outputs["Color"], tint), k)
    h = n.math("ADD", n.math("MULTIPLY", br.outputs["Fac"], -0.9), n.math("ADD", n.math("MULTIPLY", brush, 0.5), n.math("MULTIPLY", dab, 0.35)))
    n.out(base, 0.78, h, bump)
    return m


def plain(name, c, rough=0.7, stretch=(3, 3, 12), amp=0.6, metal=0.0, bump=0.3, emit=0.0):
    m, t = nodes(name)
    n = N(t)
    uv, tone = n.attr("uv").outputs["Vector"], n.attr("tone").outputs["Fac"]
    f = n.noise(uv, 1.0, stretch, 3.0)
    k = n.math("MULTIPLY", n.math("ADD", n.math("MULTIPLY", n.ramp(f, 0.25, 0.75), amp), 1 - amp / 2), tone)
    base = n.vmath("SCALE", col(c), k)
    n.out(base, rough, f, bump, emit=base if emit else None, emit_k=emit, metal=metal)
    return m


def flesh():
    """The presence: pale, wet, veined, faintly lit from inside."""
    m, t = nodes("flesh")
    n = N(t)
    uv = n.attr("uv").outputs["Vector"]
    tone = n.attr("tone").outputs["Fac"]
    vein = n.ramp(n.math("ABSOLUTE", n.math("SUBTRACT", n.noise(uv, 1.0, (0.9, 0.5, 0.9), 3.0, 0.5), 0.5)), 0.03, 0.0)
    wr = n.noise(uv, 1.0, (1.4, 3.0, 1.4), 3.0, 0.6)
    mot = n.ramp(n.noise(uv, 0.3, detail=3.0), 0.3, 0.75)
    base = n.mixc(mot, col((0.62, 0.46, 0.43)), col((0.9, 0.84, 0.77)))
    base = n.mixc(n.math("MULTIPLY", vein, 0.6), base, col((0.4, 0.1, 0.1)))
    lw = n.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.22
    base = n.mixc(lw.outputs["Facing"], base, col((0.5, 0.24, 0.22)))  # thin at the edges: the red shows
    base = n.vmath("SCALE", base, n.math("ADD", n.math("MULTIPLY", wr, 0.5), 0.72))
    h = n.math("ADD", n.math("MULTIPLY", wr, 1.0), n.math("MULTIPLY", vein, 0.6))
    n.out(base, 0.27, h, 0.6, emit=n.vmath("MULTIPLY", base, (1.0, 0.75, 0.62)), emit_k=0.16, spec=0.9)
    return m


def glow():
    m, t = nodes("glow")
    n = N(t)
    tone = n.attr("tone").outputs["Fac"]
    e = n.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = col(WARM)
    n.link(n.math("MULTIPLY", tone, 60.0), e.inputs["Strength"])
    n.link(e.outputs[0], n.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return m


def fall(name, c, k, speed, density):
    """Water or dust falling along its own v: streaks that run with time, thinning to nothing."""
    m, t = nodes(name)
    n = N(t)
    uv, tone = n.attr("uv").outputs["Vector"], n.attr("tone").outputs["Fac"]
    tv = n.new("ShaderNodeValue", name="T", label="T")
    sh = n.new("ShaderNodeCombineXYZ")
    n.link(n.math("MULTIPLY", tv.outputs[0], -speed), sh.inputs[1])
    f = n.noise(n.vmath("ADD", uv, sh.outputs[0]), 1.0, (9.0, 0.35, 1.0), 2.0)
    a = n.math("MULTIPLY", n.ramp(f, density, density + 0.25), tone, clamp=True)
    e = n.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = col(c)
    e.inputs["Strength"].default_value = k
    tr = n.new("ShaderNodeBsdfTransparent")
    mx = n.new("ShaderNodeMixShader")
    n.link(a, mx.inputs[0]); n.link(tr.outputs[0], mx.inputs[1]); n.link(e.outputs[0], mx.inputs[2])
    n.link(mx.outputs[0], n.new("ShaderNodeOutputMaterial").inputs["Surface"])
    m.surface_render_method = "BLENDED"
    m.use_transparency_overlap = True
    return m


def shaft():
    """The light through the breach: faint where the cone turns edge-on, streaked along its fall."""
    m, t = nodes("shaft")
    n = N(t)
    uv, tone = n.attr("uv").outputs["Vector"], n.attr("tone").outputs["Fac"]
    lw = n.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.5
    face = n.math("POWER", n.math("SUBTRACT", 1.0, lw.outputs["Facing"]), 3.5)
    streak = n.math("ADD", n.math("MULTIPLY", n.noise(uv, 1.0, (2.5, 0.03, 1.0), 2.0), 0.9), 0.3)
    a = n.math("MULTIPLY", n.math("MULTIPLY", face, streak), tone)
    e = n.new("ShaderNodeEmission")
    e.inputs["Color"].default_value = (1.0, 0.68, 0.36, 1)
    e.inputs["Strength"].default_value = float(os.environ.get("SHAFT", 0.3))
    tr = n.new("ShaderNodeBsdfTransparent")
    mx = n.new("ShaderNodeMixShader")
    n.link(n.math("MULTIPLY", a, 0.5, clamp=True), mx.inputs[0]); n.link(tr.outputs[0], mx.inputs[1]); n.link(e.outputs[0], mx.inputs[2])
    n.link(mx.outputs[0], n.new("ShaderNodeOutputMaterial").inputs["Surface"])
    m.surface_render_method = "BLENDED"
    m.use_transparency_overlap = True
    return m


def materials():
    M = {
        "stone": stone("stone", (0.085, 0.098, 0.125), (0.19, 0.2, 0.225), (0.05, 0.056, 0.07), 0.86, 0.36),
        "step": stone("step", (0.14, 0.15, 0.17), (0.27, 0.27, 0.28), (0.07, 0.075, 0.09), 1.3, 0.52, 0.55),
        "dark": plain("dark", (0.004, 0.005, 0.007), 1.0, amp=0.0, bump=0.0),
        "statue": plain("statue", (0.2, 0.2, 0.2), 0.7, (2, 2, 7), 0.7, bump=0.5),
        "wood": plain("wood", (0.07, 0.04, 0.022), 0.7, (10, 1, 1), 0.8),
        "iron": plain("iron", (0.03, 0.03, 0.034), 0.45, (6, 6, 6), 0.5, metal=0.8),
        "glow": glow(),
        "water": fall("water", (0.55, 0.72, 0.9), 0.7, 3.2, 0.5),
        "dust": fall("dust", (0.8, 0.66, 0.45), 0.5, 1.1, 0.5),
        "cloth": plain("cloth", (0.2, 0.03, 0.025), 0.9, (30, 2, 1), 0.7),
        "root": plain("root", (0.06, 0.042, 0.028), 0.8, (8, 8, 1.5), 0.9, bump=0.8),
        "cloak": plain("cloak", (0.022, 0.024, 0.032), 0.75, (14, 1.5, 1), 0.7, bump=0.35),
        "skin": plain("skin", (0.5, 0.36, 0.28), 0.6, amp=0.2),
        "flesh": flesh(),
        "shaft": shaft(),
    }
    return M


def set_mesh(obj, V, F, uv, tone):
    me = bpy.data.meshes.new(obj.name)
    n, m = len(V), len(F)
    if m:
        me.vertices.add(n)
        me.vertices.foreach_set("co", np.ascontiguousarray(V, np.float32).ravel())
        me.loops.add(3 * m)
        me.loops.foreach_set("vertex_index", np.ascontiguousarray(F, np.int32).ravel())
        me.polygons.add(m)
        me.polygons.foreach_set("loop_start", np.arange(0, 3 * m, 3, dtype=np.int32))
        me.polygons.foreach_set("use_smooth", np.ones(m, bool))
        me.attributes.new("uv", "FLOAT_VECTOR", "POINT").data.foreach_set("vector", np.ascontiguousarray(uv, np.float32).ravel())
        me.attributes.new("tone", "FLOAT", "POINT").data.foreach_set("value", np.ascontiguousarray(tone, np.float32).ravel())
        me.update()
    old = obj.data
    me.materials.append(old.materials[0])
    obj.data = me
    bpy.data.meshes.remove(old)


def new_obj(name, mat):
    me = bpy.data.meshes.new(name)
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return o


def point(name, watts, radius=0.07, shadow=True, vol=0.5):
    d = bpy.data.lights.new(name, "POINT")
    d.energy, d.color, d.shadow_soft_size, d.use_shadow, d.volume_factor = watts, WARM, radius, shadow, vol
    o = bpy.data.objects.new(name, d)
    bpy.context.collection.objects.link(o)
    return o


class Film:
    def __init__(self, a):
        self.a = a
        sc = self.sc = bpy.context.scene
        for o in list(bpy.data.objects):
            bpy.data.objects.remove(o)
        sc.render.engine = "BLENDER_EEVEE"
        sc.render.resolution_x, sc.render.resolution_y = int(1920 * a.scale), int(1080 * a.scale)
        sc.render.resolution_percentage = 100
        e = sc.eevee
        e.taa_render_samples = a.samples
        e.use_shadows = True
        e.shadow_ray_count, e.shadow_step_count = 1, 6
        e.volumetric_tile_size, e.volumetric_samples = "8", int(os.environ.get("VOLS", 64))
        e.volumetric_start, e.volumetric_end = 0.3, 70.0
        e.use_volumetric_shadows = True
        e.use_raytracing = False
        sc.render.use_motion_blur = False
        sc.render.image_settings.file_format = "PNG"
        sc.render.image_settings.color_depth = "8"
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Medium High Contrast"
        sc.view_settings.exposure = a.exposure
        self.world()
        self.M = materials()
        self.B, self.ex, _ = world.build()
        self.o4 = {m: new_obj("4d_" + m, self.M[m]) for m in self.B}
        self.o3 = {m: new_obj("3d_" + m, self.M[m]) for m in G.MATS + ("shaft",)}
        for m in ("glow", "water", "dust", "shaft"):
            self.o3[m].visible_shadow = False
        cd = bpy.data.cameras.new("cam")
        cd.clip_start, cd.clip_end, cd.sensor_width = 0.1, 200, 36
        self.cam = bpy.data.objects.new("cam", cd)
        bpy.context.collection.objects.link(self.cam)
        sc.camera = self.cam
        self.lamps = [point("lamp%d" % i, wt * LAMP, shadow=False, vol=0.25) for i, (_, _, wt, _) in enumerate(self.ex["lamps"])]
        self.walk_l = [point("walker%d" % i, wt * LAMP, shadow=False, vol=0.25) for i, (_, _, _, wt) in enumerate(world.WALKERS)]
        self.hero_l = point("hero", 420, 0.05)
        self.last_w = None
        for l in bpy.data.lights:
            l.shadow_maximum_resolution = float(os.environ.get("SHRES", 0.04))  # the default 1 mm costs 4x here
        bpy.data.lights["fill"].use_shadow = False
        if os.environ.get("NOSHADOW"):
            for l in bpy.data.lights:
                l.use_shadow = False
        if os.environ.get("SIMPLEMAT"):
            for o in list(self.o4.values()) + list(self.o3.values()):
                o.data.materials[0] = self.M["dark"]

    def world(self):
        w = bpy.data.worlds.new("w")
        self.sc.world = w
        w.use_nodes = True
        t = w.node_tree
        t.nodes.clear()
        bg = t.nodes.new("ShaderNodeBackground")
        bg.inputs[0].default_value = (0.05, 0.075, 0.13, 1)
        bg.inputs[1].default_value = 0.5
        vs = t.nodes.new("ShaderNodeVolumeScatter")
        vs.inputs["Color"].default_value = (0.82, 0.9, 1.0, 1)
        vs.inputs["Density"].default_value = float(os.environ.get("DENS", 0.02))
        vs.inputs["Anisotropy"].default_value = 0.35
        o = t.nodes.new("ShaderNodeOutputWorld")
        t.links.new(bg.outputs[0], o.inputs["Surface"])
        em = t.nodes.new("ShaderNodeEmission")  # the far air: depth turns blue-grey
        em.inputs[0].default_value = (0.3, 0.44, 0.66, 1)
        em.inputs[1].default_value = float(os.environ.get("AIR", 0.0012))
        ad = t.nodes.new("ShaderNodeAddShader")
        t.links.new(vs.outputs[0], ad.inputs[0])
        t.links.new(em.outputs[0], ad.inputs[1])
        t.links.new(ad.outputs[0], o.inputs["Volume"])
        d = bpy.data.lights.new("sun", "SUN")
        d.energy, d.color, d.angle, d.volume_factor = float(os.environ.get("SUN", 30.0)), (1.0, 0.66, 0.33), 0.06, 2.2
        s = bpy.data.objects.new("sun", d)
        bpy.context.collection.objects.link(s)
        s.rotation_euler = (np.radians(-13), np.radians(7), 0)
        d = bpy.data.lights.new("fill", "AREA")
        d.energy, d.color, d.size, d.volume_factor, d.use_shadow = float(os.environ.get("FILL", 1700.0)), (0.5, 0.64, 1.0), 14.0, 0.0, True
        f = bpy.data.objects.new("fill", d)
        bpy.context.collection.objects.link(f)
        f.location = (5.0, -11.0, 12.0)
        f.rotation_euler = (np.radians(52), 0, np.radians(12))

    def residents(self, t, w):
        """What lives in the slice itself: the bearers, flames, falls, banners."""
        g = G.Geo()
        h = shot.hero(t)
        fr = G.Fr(G.basis(world.Z, h["fwd"]), h["pos"])
        parts, lamp = figure.figure(h["phase"], h["walk"], h["lift"], t, h["look"])
        figure.add(g, parts, fr)
        k = 1 + 0.05 * np.sin(2 * np.pi * 1.7 * t) + 0.03 * np.sin(2 * np.pi * 4.3 * t)
        self.hero_l.location = fr(lamp)
        self.hero_l.data.energy = 420 * k
        V, F, _ = figure.flame(t, 99, 1.0)
        g.add("glow", V, F, fr=G.Fr(fr.R, fr(lamp)), flat=False)
        for i, (si, s0, sp, wt) in enumerate(world.WALKERS):
            st = world.STAIRS[si]
            s = s0 + sp * t
            f2 = st.at(s)
            if sp < 0:
                f2 = f2.turn(G.rotz(np.pi))
            Rt = G.rotz(world.twist(st.tier, w))
            f2 = G.Fr(Rt @ f2.R, Rt @ f2.t)
            speed = abs(sp) * (st.run + 5.0)
            parts, lamp = figure.figure((t * speed / figure.STRIDE + 0.37 * i) % 1.0, 0.8, 0.0, t)
            figure.add(g, parts, f2)
            V, F, _ = figure.flame(t, i, 1.0)
            g.add("glow", V, F, fr=G.Fr(f2.R, f2(lamp)), flat=False)
            self.walk_l[i].location = f2(lamp)
        for i, (p, up, wt, tier) in enumerate(self.ex["lamps"]):
            Rt = G.rotz(world.twist(tier, w))
            V, F, fl = figure.flame(t, i + 7, 2.2)
            up = np.asarray(up, float)
            g.add("glow", V, F, fr=G.Fr(Rt @ G.basis(up, world.X if abs(up[0]) < 0.9 else world.Y), Rt @ p), flat=False)
            self.lamps[i].location = Rt @ p
            self.lamps[i].data.energy = wt * LAMP * (0.9 + 0.1 * fl)
        for p, d, across, L, tier, kind in self.ex["falls"]:
            Rt = G.rotz(world.twist(tier, w))
            s = np.linspace(0, 1, 14)
            path = p + np.outer(s * L, d)
            V, F, uv = G.ribbon(path @ Rt.T, 0.5 if kind == "water" else 0.4, Rt @ across, 2)
            tone = np.tile(np.sin(np.pi * np.clip(s * 1.02, 0, 1)) ** 0.4 * (1 - 0.7 * s), 3)
            g.add(kind, V, F, flat=False, uv=uv + [p[0] * 3, 0, 0], tone=tone)
        for j, (p, d, across, L, tier) in enumerate(self.ex["banners"]):
            Rt = G.rotz(world.twist(tier, w))
            s = np.linspace(0, 1, 12)
            nrm = np.cross(d, across)
            path = p + np.outer(s * L, d) + np.outer(0.16 * s * np.sin(2 * np.pi * 0.3 * t + 3.0 * s + j), nrm)
            V, F, uv = G.ribbon(path @ Rt.T, 1.3, Rt @ across, 3)
            g.add("cloth", V, F, flat=False, uv=uv)
        top = np.array([2.0, 5.0, 21.0])
        down = np.array([-0.12, -0.22, -0.97])
        for k, r in enumerate((5.6, 4.0, 2.4)):
            path = [top + down * d for d in (0.0, 12.0, 26.0, 44.0)]
            V, F = G.tube3(path, [r, r * 1.12, r * 1.25, r * 1.4], 28)
            V, F = V[:-2], F[:-56]
            ang = np.tile(np.linspace(0, 2 * np.pi, 28, endpoint=False), 4)
            hgt = np.repeat([0.0, 12.0, 26.0, 44.0], 28)
            g.add("shaft", V, F, flat=False, uv=np.column_stack([ang * r + k, hgt, 0 * ang]), tone=np.repeat([1.0, 0.85, 0.5, 0.0], 28))
        for m in G.MATS + ("shaft",):
            if m in g.parts:
                set_mesh(self.o3[m], *g.merged(m))
            else:
                set_mesh(self.o3[m], np.zeros((0, 3)), np.zeros((0, 3), int), None, None)

    def frame(self, f, path):
        t = f / shot.FPS
        w = shot.w_at(t)
        t0 = time.time()
        if w != self.last_w:
            sl = S.Slice(w)
            for m, b in self.B.items():
                V, F, A = S.cut(b, sl)
                set_mesh(self.o4[m], V, F, A["uv"], A["tone"])
            self.last_w = w
        self.residents(t, w)
        for m in ("water", "dust"):
            self.M[m].node_tree.nodes["T"].outputs[0].default_value = t
        pos, aim, roll, lens = shot.camera(t)
        if self.a.cam:
            c = [float(x) for x in self.a.cam.split(",")]
            pos, aim, lens = np.array(c[:3]), np.array(c[3:6]), c[6]
        fw = (aim - pos) / np.linalg.norm(aim - pos)
        right = np.cross(fw, world.Z)
        right /= np.linalg.norm(right)
        up = np.cross(right, fw)
        right, up = right * np.cos(roll) + up * np.sin(roll), up * np.cos(roll) - right * np.sin(roll)
        import mathutils
        R = mathutils.Matrix(np.column_stack([right, up, -fw]).tolist())
        self.cam.matrix_world = mathutils.Matrix.Translation(pos.tolist()) @ R.to_4x4()
        self.cam.data.lens = lens
        t1 = time.time()
        print("BUILT %.1fs" % (t1 - t0), flush=True)
        self.sc.frame_set(1)  # one frame number for all: the sampler's pattern never changes
        self.sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        print("FRAME %d t=%.2f w=%.3f build %.1fs render %.1fs" % (f, t, w, t1 - t0, time.time() - t1), flush=True)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--frames", default="0")
    p.add_argument("--scale", type=float, default=1.0)
    p.add_argument("--samples", type=int, default=24)
    p.add_argument("--exposure", type=float, default=0.3)
    p.add_argument("--cam", default="")
    a = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
    frames = []
    for part in a.frames.split(","):
        if "-" in part:
            lo, hi = part.split("-")
            frames += range(int(lo), int(hi) + 1)
        else:
            frames.append(int(part))
    os.makedirs(a.out, exist_ok=True)
    film = Film(a)
    for f in frames:
        path = os.path.join(a.out, "f_%04d.png" % f)
        if not os.path.exists(path):
            film.frame(f, path)


main()
