shader_type sky;

// 第 6 周废土天空：地平线到天顶的渐变、太阳/月亮光晕、流动云层、夜间星点。
// 颜色由 atmosphere.gd 随昼夜与天气逐帧驱动。

uniform vec3 top_color : source_color = vec3(0.16, 0.18, 0.20);
uniform vec3 horizon_color : source_color = vec3(0.42, 0.42, 0.38);
uniform vec3 sun_color : source_color = vec3(1.0, 0.85, 0.6);
uniform float sun_energy = 1.0;
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.6;
uniform float cloud_dark : hint_range(0.0, 1.0) = 0.5;
uniform float star_amount : hint_range(0.0, 1.0) = 0.0;
uniform float cloud_speed = 0.004;
uniform vec3 sun_dir = vec3(0.3, 0.6, 0.5);
uniform vec3 moon_dir = vec3(-0.3, 0.6, -0.5);
uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;

float hash31(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void sky() {
	float h = clamp(EYEDIR.y, -1.0, 1.0);
	float t = pow(clamp(h, 0.0, 1.0), 0.45);
	vec3 col = mix(horizon_color, top_color, t);
	col = mix(col, horizon_color * 0.75, smoothstep(0.0, -0.3, h));

	// 太阳与月亮（方向由 atmosphere.gd 每帧写入，不依赖引擎光源顺序）
	float sd = max(dot(EYEDIR, normalize(sun_dir)), 0.0);
	col += sun_color * (pow(sd, 700.0) * 5.0 + pow(sd, 14.0) * 0.32) * sun_energy;
	float md = max(dot(EYEDIR, normalize(moon_dir)), 0.0);
	col += vec3(0.75, 0.82, 1.0) * (pow(md, 900.0) * 2.5 + pow(md, 24.0) * 0.12) * star_amount;

	if (h > 0.0) {
		vec2 uv = EYEDIR.xz / (h + 0.14) * 0.07 + TIME * vec2(cloud_speed, cloud_speed * 0.4);
		float d = texture(cloud_tex,uv * 1.9).r;
		float c = texture(cloud_tex, uv + .036*d).r * .57 + texture(cloud_tex, uv * 3.7 + vec2(.3,.7)).r * .29 + texture(cloud_tex,uv*9.).r*.14;
		float m = smoothstep(.25,.72, c + (cloud_cover-.7)*.32);
		vec3 cloud_col = mix(horizon_color * 1.4,top_color*.49,m) * (1.25-cloud_dark*.58);
		cloud_col += sun_color * pow(sd,3.) * .22 * sun_energy * (1.-m);
		col = mix(col, cloud_col, .88 * smoothstep(.0, .23, h));

		if (star_amount > 0.01) {
			vec2 grid=vec2(atan(EYEDIR.x,-EYEDIR.z),asin(h))*151.;
			vec3 cell=vec3(floor(grid),4.);
			float a=hash31(cell);
			vec2 shift=vec2(hash31(cell+17.),hash31(cell+39.))*.62+.19;
			float dist=length(fract(grid)-shift);
			float star=(1.-smoothstep(.012,.23,dist))*step(.964,a)*(.14+pow(a,84.)*1.1);
			float band=exp(-abs(dot(EYEDIR,normalize(vec3(.89,.25,.32))))*13.);
			col += vec3(.6,.72,.93)*(star+band*d*d*.14)*star_amount*(1.-.72*m)*smoothstep(.03,.23,h);
			col += vec3(.95,.92,.81)*(1.-smoothstep(.00024,.00034,1.-md))*star_amount*1.8;
		}
	}
	COLOR = col;
}
