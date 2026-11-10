shader_type canvas_item;
render_mode blend_add;
// The color of the lights, added faintly over the scene (SceneLight): what the
// light map holds above the ambient light.
uniform vec3 ambient = vec3(0.5);
uniform float strength = 0.2;

void fragment() {
	vec3 light = texture(TEXTURE, UV).rgb;
	COLOR = vec4(max(light - ambient, vec3(0.0)) * strength, 1.0);
}
