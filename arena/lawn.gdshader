shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * 11.0;
	vec3 blades = texture(grass, p).rgb;
	vec3 patches = texture(grass, p.yx*0.23).rgb;
	ALBEDO = mix(blades,patches,.22)*vec3(.87,1.14,.90);
}
