shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tar : source_color, repeat_enable, filter_nearest_mipmap;
uniform sampler2D grain : source_color, repeat_enable, filter_nearest_mipmap;
uniform float ice;
uniform float wetness;
uniform float depth_m;
varying vec2 world_xz;
void vertex(){
	world_xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 p=world_xz;
	vec3 asphalt=texture(tar,UV).rgb;
	bool across=(abs(p.y-12.15)<3.64||p.y< -216.25);
	float lane=across ? p.y-(p.y>0.?12.15:-219.85):p.x-6.5;
	float along=across ? p.x:p.y;
	float span=abs(lane+.05*sin(.87*along));
	float track=smoothstep(.11,.367,abs(abs(span-1.55)-.68));
	float grit=texture(grain,p*.31).r;
	float rime=texture(grain,p.yx*.13).r;
	float stain=texture(grain,p*.072+.343).r;
	float cloud=.42*rime+.46*stain+.12*grit;
	float wet=wetness*smoothstep(.04,.69,cloud);
	float glaze=ice*smoothstep(.18,.86,cloud+.087*track);
	float powder=smoothstep(.005,.235,depth_m)*track*smoothstep(.29,.79,grit)*(.104+.78*smoothstep(2.06,3.64,span));
	vec3 stone=asphalt*(1.-.43*wet);
	// Crusted rims, transparent blue ice and low-angle sky glints.
	float scuff=smoothstep(.53,.83,rime)*(1.-grit);
	scuff+=.25*smoothstep(.88,.96,texture(grain,vec2(p.x*1.7,p.y*.44)).r);
	vec3 frozen=stone*.82+vec3(.037,.065,.098)*(.32+.58*cloud+1.17*scuff);
	// Thin white margins and streaks in the direction of travel catch low light.
	float shelf=cloud+.07*track;
	float lip=(1.-smoothstep(.002,.046,abs(shelf-.49)))*smoothstep(.31,.78,grit);
	float sliver=texture(grain,vec2(lane*2.55,along*.184)).r;
	float glint=smoothstep(.87,.99,sliver)*smoothstep(.29,.71,stain);
	frozen+=vec3(.103,.149,.176)*(lip*.67+glint*.39+.13*rime);
	float grazing=pow(clamp(1.-dot(VIEW,NORMAL),0.,1.),3.);
	ALBEDO=mix(mix(stone,frozen,glaze),vec3(.59,.66,.71),powder);
	ALBEDO+=grazing*vec3(.059,.084,.116)*(.49*wet+glaze)*(1.-powder);
	ROUGHNESS=mix(mix(.94,.343,wet),.157+.08*grit,glaze);
	ROUGHNESS=mix(ROUGHNESS,.893,powder);
	SPECULAR=.23+.19*wet+.31*glaze;
}
