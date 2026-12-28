shader_type canvas_item;
uniform vec4 tint : source_color;
void fragment() {
	float alpha = texture(TEXTURE, UV).a;
	COLOR = vec4(tint.rgb, tint.a * smoothstep(0.38,0.75,alpha));
}
