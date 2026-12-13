shader_type spatial;
// Fumaça toon: nuvem de dois tons com borda acesa, que some corroendo de fora para dentro.
// Vai num Sprite3D: a cor vem do modulate (rgb) e o alfa do modulate é quanto ainda resta (1 cheia, 0 sumiu).
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform sampler2D forma : filter_linear;
uniform vec3 cor_borda : source_color = vec3(0.2, 0.2, 0.22);
uniform float largura_borda = 0.09;
// Passe da borda: desenha a nuvem um pouco maior, só na cor da borda, empurrada para trás.
// Assim as nuvens que se encostam viram uma massa só, com uma borda só por fora.
uniform bool contorno = false;

void vertex() {
	// Sempre de frente para a câmera, mantendo a escala do nó.
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	m *= mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	if (contorno) {
		MODELVIEW_MATRIX[3].z -= 0.12;
	}
}

void fragment() {
	vec2 t = texture(forma, UV).rg;
	float corte = mix(0.16, 1.0, 1.0 - COLOR.a);
	if (contorno) {
		if (t.r < corte - largura_borda) {
			discard;
		}
		ALBEDO = cor_borda;
	} else {
		if (t.r < corte) {
			discard;
		}
		vec3 base = COLOR.rgb;
		ALBEDO = t.g > corte + 0.1 ? base * 1.4 + 0.03 : base * 0.75;
	}
}
