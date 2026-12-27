shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform vec3 deep_color : source_color = vec3(0.02, 0.15, 0.25);
uniform vec3 shallow_color : source_color = vec3(0.05, 0.34, 0.44);
uniform vec3 foam_color : source_color = vec3(0.86, 0.93, 0.96);
uniform float wave_height = 0.35;
uniform float wave_scale = 0.055;
uniform float wave_speed = 0.9;
uniform float foam_amount = 0.25;
uniform float water_alpha = 0.96;

varying float crest;

float wave(vec2 p, float t, float offset) {
	float a = sin(p.x * wave_scale + t * wave_speed + offset) * 0.55;
	float b = sin(p.y * wave_scale * 1.37 + t * wave_speed * 1.21 + offset * 1.7) * 0.30;
	float c = sin((p.x + p.y) * wave_scale * 0.71 + t * wave_speed * 0.63 + offset * 0.5) * 0.15;
	return a + b + c;
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float h = wave(wp.xz, TIME * wave_speed, 0.0);
	VERTEX.y += h * wave_height;
	crest = h;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	vec3 col = mix(shallow_color, deep_color, clamp(fres + 0.15, 0.0, 1.0));
	float foam = smoothstep(0.55, 0.95, crest) * foam_amount;
	col = mix(col, foam_color, foam);
	ALBEDO = col;
	ROUGHNESS = 0.16;
	SPECULAR = 0.65;
	METALLIC = 0.0;
	ALPHA = water_alpha;
}
