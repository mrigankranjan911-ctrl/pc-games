shader_type canvas_item;
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform sampler2D pal : filter_nearest, repeat_disable; // row 0 colour (a = strength), row 1 owner / flags / terrain mode
uniform vec2 size = vec2(2400.0, 2305.0);
uniform float zoom = 1.0;
uniform float pulse = 0.0;

int pid(vec2 uv) { return int(texture(ids, uv).r * 255.0 + 0.5); }
vec4 col(int p) { return texelFetch(pal, ivec2(p, 0), 0); }
vec4 info(int p) { return texelFetch(pal, ivec2(p, 1), 0); }

void fragment() {
	vec3 base = texture(TEXTURE, UV).rgb;
	int p = pid(UV);
	if (p > 0) {
		vec4 c = col(p);
		vec4 me = info(p);
		float edge = 0.0;
		float glow = 0.0;
		float inner = 0.0;
		vec2 px = 1.0 / size;
		for (int r = 0; r < 4; r++) {
			float d = r == 0 ? 0.9 / zoom + 0.5 : float(r) * 3.4;
			for (int k = 0; k < 8; k++) {
				float a = float(k) * 0.7853982;
				int q = pid(UV + vec2(cos(a), sin(a)) * d * px);
				if (q == p) continue;
				if (q == 0) { if (r > 0) glow += 0.02; continue; }
				if (info(q).r != me.r) { if (r == 0) edge = 1.0; else glow += 0.075 / float(r); }
				else if (r == 0) inner = 1.0;
			}
		}
		float lum = dot(base, vec3(0.3, 0.59, 0.11));
		vec3 tint = c.rgb * (0.45 + 0.85 * lum);
		base = mix(base, tint, c.a);
		base = mix(base, c.rgb * 0.75, clamp(glow, 0.0, 0.65));
		if (me.b > 0.5) { // held by an enemy: diagonal stripes
			float s = step(0.5, fract((UV.x * size.x + UV.y * size.y) / 13.0));
			base = mix(base, vec3(0.10, 0.04, 0.05), s * 0.42);
		}
		if (me.g > 0.5) base = mix(base, vec3(1.0, 0.93, 0.70), 0.20 + 0.10 * pulse);
		base = mix(base, vec3(0.16, 0.08, 0.06), inner * 0.36);
		base = mix(base, vec3(0.10, 0.03, 0.04), edge * 0.92);
	}
	COLOR = vec4(base, 1.0);
}
