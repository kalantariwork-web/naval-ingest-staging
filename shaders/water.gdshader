shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_opaque;

// شیدر سبک و واقع‌گرایانه‌تر آب: چند موج جهت‌دار روی هم، نوسان سطح در رأس و پیکسل،
// نرمال تحلیلی، رنگ عمق/کم‌عمق، بازتاب فرنل به رنگ افق، برق خورشید و کف روی قلهٔ موج‌ها.
// فقط با امکانات پایهٔ رندرر Compatibility کار می‌کند (بدون بافت و بدون حلقهٔ سنگین).

uniform vec3 deep_color : source_color = vec3(0.010, 0.115, 0.230);
uniform vec3 shallow_color : source_color = vec3(0.035, 0.330, 0.470);
uniform vec3 foam_color : source_color = vec3(0.90, 0.95, 0.97);
uniform vec3 horizon_color : source_color = vec3(0.62, 0.78, 0.90);
uniform vec3 sun_dir = vec3(0.42, 0.72, 0.55);
uniform float wave_height = 0.35;
uniform float wave_scale = 0.085;
uniform float wave_speed = 1.0;
uniform float foam_amount = 0.25;
uniform float water_alpha = 1.0;
uniform float glint_intensity = 1.0;
uniform vec2 dock_center = vec2(-18.0, 0.0);
uniform int ship_count = 0;
uniform vec2 ship_pos[16];

varying vec3 v_world;
varying float crest;

// ارتفاع موج: چهار موج جهت‌دار با طول موج‌های متفاوت.
float wave(vec2 p, float t) {
	float s = wave_scale;
	float a = sin(p.x * s + t * 0.9) * 0.46;
	float b = sin((p.y * 1.57 + p.x * 0.35) * s - t * 1.15) * 0.30;
	float c = sin((p.x * 0.71 - p.y * 0.71) * s * 1.9 + t * 1.55) * 0.16;
	float d = sin((p.x * 0.45 + p.y * 0.9) * s * 3.3 - t * 2.1) * 0.08;
	return a + b + c + d;
}

// گرادیان موج (برای نرمال). 
vec2 wave_grad(vec2 p, float t) {
	float s = wave_scale;
	float c1 = cos(p.x * s + t * 0.9) * 0.46;
	float c2 = cos((p.y * 1.57 + p.x * 0.35) * s - t * 1.15) * 0.30;
	float c3 = cos((p.x * 0.71 - p.y * 0.71) * s * 1.9 + t * 1.55) * 0.16;
	float c4 = cos((p.x * 0.45 + p.y * 0.9) * s * 3.3 - t * 2.1) * 0.08;
	float dx = c1 * s + c2 * 0.35 * s * 1.57 + c3 * 0.71 * s * 1.9 - c4 * 0.45 * s * 3.3;
	float dz = c2 * 1.57 * s * 1.57 - c3 * 0.71 * s * 1.9 + c4 * 0.9 * s * 3.3;
	return vec2(dx, dz);
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float t = TIME * wave_speed;
	float h = wave(wp.xz, t);
	VERTEX.y += h * wave_height;
	crest = h;
	v_world = wp.xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	float t = TIME * wave_speed;
	// دورتر از دوربین موج‌ریز کمتر و سطح افق تمیزتر.
	float v_fade = clamp(length(v_world.xz - CAMERA_POSITION_WORLD.xz) / 700.0, 0.0, 1.0);
	// نرمال موج اصلی + موج‌ریز ریزتر در پیکسل (فقط نزدیک دوربین).
	vec2 g = wave_grad(p, t) * wave_height * 4.2;
	float rip = (1.0 - v_fade);
	vec2 rg = vec2(
		cos(p.x * 1.9 + p.y * 0.7 + t * 2.6),
		cos(p.y * 2.3 - p.x * 0.5 - t * 2.2)) * 0.055 * rip;
	g += rg;
	vec3 wn = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);

	// رنگ: نزدیک ساحل فیروزه‌ای روشن، دور آبی تیره.
	float depth_mix = clamp((v_world.x + 26.0) / 260.0, 0.0, 1.0);
	float up = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 body = mix(shallow_color, deep_color, 0.15 + 0.85 * depth_mix);
	// بازتاب آسمان/افق با فرنل
	float fres = pow(1.0 - up, 4.0);
	vec3 sky_ref = mix(horizon_color, vec3(0.34, 0.56, 0.78), clamp(up * 1.2, 0.0, 1.0));
	vec3 col = mix(body, sky_ref, clamp(fres * 0.85, 0.0, 0.80));

	// روشن‌تر شدن سایه‌روشن سطح با نوسان موج (حس برجستگی)
	float lift = clamp(crest * 0.5 + 0.5, 0.0, 1.0);
	col += body * (lift - 0.5) * 0.35;

	// کف سفید روی قلهٔ موج‌ها و خط‌های نازک کف
	float crest_foam = smoothstep(0.52, 0.92, crest) * foam_amount;
	float line_a = sin(p.x * 0.115 + p.y * 0.045 + t * 0.65);
	float line_b = sin(p.y * 0.14 - p.x * 0.03 - t * 0.5);
	float lines = smoothstep(0.88, 0.995, line_a * 0.55 + line_b * 0.45 + crest * 0.25) * foam_amount * 0.50;
	col = mix(col, foam_color, clamp(crest_foam * 0.65 + lines, 0.0, 0.85));

	// تیرگی زیر اسکله و زیر بدنه کشتی‌ها.
	float dock_d = distance(v_world.xz, dock_center);
	float dock_dark = smoothstep(14.0, 4.0, dock_d);
	float ship_dark = 0.0;
	float contact_foam = dock_dark * 0.20;
	for (int i = 0; i < 16; i++) {
		if (i >= ship_count) break;
		float sd = distance(v_world.xz, ship_pos[i]);
		ship_dark = max(ship_dark, smoothstep(18.0, 3.0, sd));
		contact_foam += smoothstep(12.0, 2.5, sd) * 0.30;
	}
	float dark = clamp(dock_dark * 0.30 + ship_dark * 0.22, 0.0, 0.45);
	col *= (1.0 - dark);
	col = mix(col, foam_color, clamp(contact_foam, 0.0, 0.65));

	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.24, depth_mix);
	SPECULAR = 0.85;
	METALLIC = 0.0;
	// برق خورشید روی سطح آب: درخشش اضافه در جهت بازتاب خورشید.
	vec3 V = normalize(CAMERA_POSITION_WORLD - v_world);
	vec3 H = normalize(V + normalize(sun_dir));
	float ndh = max(dot(wn, H), 0.0);
	float glint = pow(ndh, 220.0) * 1.6 + pow(ndh, 28.0) * 0.22;
	EMISSION = vec3(1.0, 0.95, 0.82) * glint * glint_intensity * (0.55 + 0.45 * (1.0 - depth_mix));
	ALPHA = water_alpha;
}