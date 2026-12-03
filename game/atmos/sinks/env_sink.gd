class_name EnvSink
extends AtmosSink
## T2290: a mood on an Environment: its fill (the sky's share and the sky in damp stone only where it is open), depth
## haze and floor mist, lit haze.

var env: Environment

func _init(env_: Environment) -> void:
	env = env_

func apply(m: Mood, _dt: float) -> void:
	env.ambient_light_color = m.fill
	env.ambient_light_energy = m.fill_light
	env.ambient_light_sky_contribution = m.sky_share * m.sky_open
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if m.sky_open >= 0.5 else Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = m.fog
	env.fog_density = m.fog_k
	env.fog_height = m.mist_at
	env.fog_height_density = m.mist
	env.volumetric_fog_albedo = m.haze
	env.volumetric_fog_density = m.haze_k
