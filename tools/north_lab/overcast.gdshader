shader_type sky;
uniform vec3 horizon : source_color;
uniform vec3 ceiling : source_color;
uniform vec3 solar;
uniform float daylight;
uniform float twilight;
uniform float cover;
uniform float drift;
uniform float mist;

float cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.109, .103, .097));
	q += dot(q, q.yzx + 31.3);
	return fract((q.x + q.y) * q.z);
}
float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(cell(i), cell(i + vec2(1, 0)), f.x),
	           mix(cell(i + vec2(0, 1)), cell(i + vec2(1, 1)), f.x), f.y);
}
float cloud_bank(vec2 at) {
	vec2 wind = vec2(drift, .31*drift);
	mat2 turn = mat2(vec2(.8,.6),vec2(-.6,.8));
	vec2 p = at - wind;
	vec2 q = turn * (at - 1.18*wind);
	return .5*cloud(p) + .263*cloud(q*2.16) + .124*cloud(p*4.81) + .067*cloud(q*10.7) + .046*cloud(p*20.);
}
void sky() {
	float y = max(EYEDIR.y, 0.);
	float energy = mix(.32, .83, daylight);
	vec3 base = mix(horizon, ceiling, smoothstep(.025, .88, y)) * energy;
	if (AT_CUBEMAP_PASS) {
		COLOR = base;
	} else {
		float facing = clamp(dot(EYEDIR, solar), -1., 1.);
		float glow = pow(max(facing, 0.), 7.);
		vec3 sunset = vec3(1.,.208,.045);
		vec3 sunlight = mix(vec3(1.,.89,.67),vec3(1.,.35,.105),twilight);
		// Broad light below the clouds, with a smaller hot disc. The moon
		// follows the opposite arc, so its halo also matches the shadows.
		base += sunlight * (.19*glow + .7*pow(max(facing,0.),124.)) * (.28+.72*daylight);
		base += sunlight * 5. * smoothstep(.99968,.99986,facing);
		base += vec3(.42,.58,.85) * (.075*pow(max(-facing,0.),58.) + 1.1*smoothstep(.9998,.9999,-facing));
		base += sunset * twilight * (.17+.46*glow) * (1.-smoothstep(.07,.39,y));
		vec2 star = 90.*EYEDIR.xz / (.36+y);
		float stars = smoothstep(.986,1.,cell(floor(star))) * (1.-smoothstep(.01,.23,length(fract(star)-.5)));
		base += vec3(.56,.68,.75)*stars*(1.-daylight)*smoothstep(.08,.38,y);
		// Bank edges pick up a warm rim with the sun low. Heavy weather
		// replaces the rim and disc with a cool, nearly continuous ceiling.
		vec2 p = vec2(2.4,3.48) * EYEDIR.xz / (.17+y);
		float n = cloud_bank(p);
		float threshold = mix(.7,.06,cover*cover*.58+cover*.42);
		float cloudiness = smoothstep(threshold-.086,threshold+.095,n);
		float rim = 1.-smoothstep(threshold+.04,threshold+.3,n);
		vec3 vapour = mix(vec3(.024,.033,.044),vec3(.82,.79,.73),daylight);
		vapour *= (.69 + .36*rim + (.5-n)*.53) * (1.-.72*cover);
		float light = smoothstep(.13,.94,rim) * (.38+.62*glow);
		vec3 fire = mix(vec3(.106,.068,.115),vec3(1.26,.24,.044),light);
		fire += vec3(.65,.38,.12)*pow(light,4.);
		vapour = mix(vapour, fire, twilight*.96);
		vec3 sky_color = mix(base, vapour, cloudiness*smoothstep(.0,.125,y));
		// Dissolve the distant treeline into haze, keeping the disc above it.
		float veil = 1.-smoothstep(.024,.16,EYEDIR.y);
		veil *= 1.-.94*smoothstep(.9994,.99993,facing)*(1.-cover);
		sky_color = mix(sky_color,horizon*mix(.36,.77,daylight),veil);
		COLOR = mix(sky_color,horizon*energy,mist*.81);
	}
}
