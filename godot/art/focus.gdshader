shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float night;
uniform float clock;
uniform int area;
uniform bool lantern;
uniform vec2 offset;
uniform vec2 lights[12];
uniform int count;
uniform vec2 hero;
uniform float fade;

void fragment() {
	vec2 uv=SCREEN_UV;
	vec2 p=uv*vec2(1280.,768.);
	vec2 d=uv-.5;
	float far=smoothstep(.23,.54,abs(d.y));
	float vignette=smoothstep(.36,.69,length(d));
	vec3 c=textureLod(screen_tex,uv,far*2.5+vignette*.65).rgb;
	vec3 bloom=textureLod(screen_tex,uv,3.6).rgb;
	float heat=0.;
	for(int i=0; i<count; i++){
		vec2 a=(p-lights[i])/117.;
		heat+=exp(-dot(a,a)*.66)*(.93+.07*sin(clock*5.+float(i)));
	}
	vec2 a=(p-hero)/vec2(184.,147.);
	float pool=exp(-dot(a,a)*.68);
	vec3 warm=vec3(1.,.74,.37);
	if(area==0) {
		vec2 field=p+offset;
		float shaft=field.x+.59*field.y+sin(clock*.31)*13.;
		float ray=pow(max(0.,sin(.021*shaft)+.4*sin(.037*shaft))*.72,4.);
		float shade=.92+.12*sin(shaft*.013+sin(field.y*.021))+.08*cos(field.y*.032+field.x*.023);
		vec3 day=c*vec3(1.06,1.02,.99)*shade + warm*(ray*.20+.055)*(1.-uv.y);
		day+=max(bloom-.55,0.)*.53;
		day=mix(day,day*vec3(1.19,.85,.74)+vec3(.086,.022,.005),sin(night*3.14159));
		c=mix(day,c*vec3(.27,.38,.58)+vec3(.012,.035,.093), night);
		c+=night*(lantern ? 1. : .19)*pool*warm*(textureLod(screen_tex,uv,0.).rgb*.74+.09);
		c+=vec3(.23,.3,.28)*far*.34;
	} else if(area==1) {
		c*=vec3(1.14,1.01,.88);
	} else {
		vec3 moon=area==2 ? vec3(.34,.43,.64) : vec3(.49,.36,.64);
		c*=moon + (lantern ? vec3(.96,.71,.37) : vec3(.26,.31,.38))*pool;
		c+=vec3(.025,.042,.091)+vec3(.11,.09,.18)*far*.52;
	}
	c+=min(heat,1.12)*(area==1 ? .36 : .66)*(warm*(c+.15)+vec3(.092,.02,0.));
	c*=1.-vignette*.45;
	COLOR=vec4(c*(1.-fade),1.);
}
