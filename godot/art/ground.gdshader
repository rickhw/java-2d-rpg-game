shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D terrain : filter_linear, repeat_disable;
uniform int area;
uniform bool masonry;
varying vec3 world;
varying vec3 normal_world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	normal_world = mat3(MODEL_MATRIX) * NORMAL;
}

vec3 surface(vec2 uv, vec2 cell) {
	vec2 p = (0.006 + fract(uv)*0.988 + cell)*0.5;
	return textureGrad(atlas,p,dFdx(uv)*0.5,dFdy(uv)*0.5).rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(41.7, 113.5)))*4375.54);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p = world.xz;
	vec2 uv = p / 50.;
	vec4 mask = texture(terrain,uv);
	float grit = noise(p*19.);
	vec3 col;
	if (masonry) {
		bool top = normal_world.y > 0.5;
		vec2 st = top ? p : vec2(world.x+world.z,-world.y*2.1);
		col = surface(st/4., vec2(0.,1.));
		if (area==1) col=surface(st/3.,vec2(1.));
		col *= top ? vec3(.42,.5,.63) : vec3(1.12,1.,.94)*(.58+.55*world.y);
		if(top) col *= 1. - smoothstep(.68,1.,mask.a)*.66;
	} else if (area==1) {
		col = surface(p/4.,vec2(1.))*vec3(.92,.76,.7);
		vec2 rug = abs(p-vec2(12.5,11.));
		float border = max(rug.x/1.05,rug.y/1.95);
		if (border<1.) {
			col = vec3(.54,.105,.12)*(.76+grit*.32);
			if (abs(border-.91)<.016 || abs(border-.81)<.012 || abs(rug.x+rug.y*.55-.49)<.035)
				col = vec3(.97,.62,.24);
		}
		if (mask.r<.1) col = vec3(.024,.033,.053);
	} else if (area>=2) {
		col=surface(p/5.,vec2(0.,1.))*vec3(.93,1.05,1.32);
		col*=.83+noise(p*.56)*.4;
		if(mask.r<.1) col=vec3(.03,.044,.065);
	} else {
		vec3 grass = surface(p/5.,vec2(0.))*vec3(.82,1.,.92);
		vec3 sand = surface(p/5.,vec2(1.,0.));
		float edge = .13*(grit-.5)+.12*(noise(p*4.)-.5);
		col = mix(grass,sand,smoothstep(.47,.63,mask.r+edge));
		col *= .88+.2*noise(p*.56);
		if(mask.b>.4) col=surface(p/5.,vec2(0.,1.));
		float shore = mask.g + edge*.34;
		if(shore>.47) {
			float ripple = noise(vec2(p.x*4.,p.y*16.+TIME*1.7)+noise(p*3.+TIME*.45)*2.);
			col = mix(vec3(.04,.27,.44),vec3(.12,.77,.75),1.-smoothstep(.48,1.,shore)+.27*ripple);
			col+=vec3(.64,.92,1.)*(smoothstep(.84,.99,ripple)*.78+(1.-smoothstep(.47,.55,shore))*.76);
		}
	}
	if(!masonry) col*=1.-mask.a*.78;
	ALBEDO=col;
}
