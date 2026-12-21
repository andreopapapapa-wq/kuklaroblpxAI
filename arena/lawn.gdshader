shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 pos;
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xz; }
float stripe(float d,float w) {return 1.-smoothstep(w,w+max(fwidth(d),.012),abs(d));}
void fragment() {
	vec2 p = pos*.08;
	vec3 blades = texture(grass, p).rgb;
	vec3 patches = texture(grass, p.yx*0.23).rgb;
	vec2 q = pos+vec2(19.,0.);
	float r = length(q);
	float paint = max(stripe(r-5.8,.062),stripe(r-6.12,.025));
	paint = max(paint,stripe(r-1.6,.045));
	paint = max(paint,stripe(q.x,.055)*step(r,5.8)*step(1.6,r));
	paint = max(paint,stripe(q.y,.06)*step(r,5.8)*step(1.6,r));
	float track = max(stripe(r-6.48,.21),stripe(r-7.15,.032));
	vec3 turf = mix(blades,patches,.18)*vec3(.69,.96,.72);
	turf *= .9+.09*smoothstep(-.05,.05,sin(q.y*.82));
	vec3 ground = mix(turf,vec3(.087,.174,.205)*(.84+blades.r*.45),1.-smoothstep(7.43,7.46,r));
	ground = mix(ground,vec3(.99,.31,.045),track);
	ALBEDO = mix(ground,vec3(.83,.83,.68),paint*.88);
}
