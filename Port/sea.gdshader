shader_type spatial;
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.025,0.39,0.43);
uniform float ripple : hint_range(0.,1.) = 0.38;
uniform float gloss : hint_range(0.,1.) = 0.88;
void fragment(){
 vec2 p = UV * 110.;
 vec3 a = texture(waves,p+TIME*vec2(.027,.011)).rgb;
 vec3 b = texture(waves,p*2.19-TIME*vec2(.015,.033)).rgb;
 NORMAL_MAP = mix(a,b,.46);
 NORMAL_MAP_DEPTH = ripple;
 ALBEDO = tint*(.83+.3*a.x);
 ROUGHNESS = 1.-gloss;
 METALLIC = .23;
 SPECULAR = .84;
}
