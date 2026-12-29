shader_type sky;
render_mode use_debanding;
// The sky over a battlefield: the upper half of a Poly Haven sky photo
// (assets/sky/map_*.jpg, the sun in its middle column), graded for the world,
// melting into haze at the horizon. MapLook sets it all.

uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float sun_yaw = 0.0;             // where the sun stands (radians)
uniform vec3 tint = vec3(1.0);
uniform float sat = 1.0;
uniform float gain = 1.0;
uniform float curve = 1.0;               // > 1 = darker darks, more drama
uniform vec3 haze = vec3(0.7);
uniform float haze_high = 0.1;           // how far up it reaches (sine of the height)
uniform float haze_most = 0.9;
uniform vec3 below = vec3(0.3);          // the ground's own colour, seen from the air
uniform float sea = 0.0;                 // 1 = open water below the horizon (Kamino)

void sky() {
	vec3 d = normalize(EYEDIR);
	float el = asin(clamp(d.y, -1.0, 1.0));
	float az = atan(d.x, d.z);
	float u = 0.5 - (az - sun_yaw) / TAU;
	float up = clamp(abs(el) / (PI * 0.5), 0.0005, 0.997);   // (mirrored under the horizon: one row held there draws every star out into a streak)
	vec3 c = textureLod(pano, vec2(u, 1.0 - up), 0.0).rgb;
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = max(mix(vec3(l), c, sat), vec3(0.0));
	c = pow(c, vec3(curve)) * tint * gain;
	c *= 1.0 + 1.6 * pow(l, 6.0);                 // the sun and what it lights burn brighter
	float hz = exp(-max(d.y, 0.0) / haze_high) * haze_most;
	// The haze is brighter toward the sun.
	float toward = pow(max(cos(az - sun_yaw), 0.0), 3.0) * 0.25;
	vec3 hc = haze * (1.0 + toward);
	c = mix(c, hc, hz);
	if (d.y < 0.0) {
		// (blended from the sky's own colour: going straight to the haze leaves a line round the horizon)
		c = mix(c, hc, smoothstep(0.0, 0.05, -d.y));
		c = mix(c, below, smoothstep(0.0, 0.2, -d.y) * (1.0 - 0.5 * sea));
	}
	COLOR = c;
}
