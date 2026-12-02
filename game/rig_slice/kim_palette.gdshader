shader_type spatial;

// glTF COLOR_0 is linear. The project's Compatibility renderer shades in sRGB.
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
// Enabled only on Kim's per-instance skin material by the visual adapter.
uniform float mouth_open : hint_range(0.0, 1.0) = 0.0;
varying vec3 face_point;

void vertex() {
	face_point = VERTEX;
}

void fragment() {
	vec3 linear = max(COLOR.rgb, vec3(0.0));
	vec3 srgb = mix(12.92 * linear, 1.055 * pow(linear, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), linear));
	ALBEDO = OUTPUT_IS_SRGB ? srgb : linear;
	// A local mouth interior keeps the continuous head mesh intact. These are
	// model-space coordinates before skinning, so it follows the physical head.
	vec2 mouth = (face_point.xy - vec2(.011, 1.798)) / vec2(.133, .008 + .045 * mouth_open);
	float interior = (1.0 - smoothstep(.85, 1.05, dot(mouth, mouth)))
		* smoothstep(.228, .249, face_point.z) * smoothstep(.03, .16, mouth_open);
	ALBEDO = mix(ALBEDO, vec3(.065, .022, .018), interior);
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
