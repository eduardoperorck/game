shader_type spatial;
render_mode unshaded, cull_front;

// Contorno de HQ: uma casca um pouco maior, desenhada por dentro (cull_front).
// Use como "Next Pass" do material hq. A espessura é medida em pixels de uma
// tela de 720 de altura, então o traço tem o mesmo peso perto e longe.

#include "res://visual/hq_comum.gdshaderinc"

uniform float espessura = 3.0;
// Ligue em caixas (CSGBox3D, BoxMesh): as quinas ficam fechadas.
// Desligue em formas arredondadas (cápsula, esfera, personagens).
uniform bool caixa = false;
uniform float lembrado : hint_range(0.0, 1.0) = 1.0;
uniform float presenca : hint_range(0.0, 1.0) = 1.0;
uniform vec4 cor_tinta : source_color = vec4(0.078, 0.082, 0.106, 1.0);
uniform vec4 cor_grafite : source_color = vec4(0.102, 0.106, 0.137, 1.0);

void vertex() {
	vec3 direcao = caixa ? sign(VERTEX) : NORMAL;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 direcao_vista = (MODELVIEW_MATRIX * vec4(direcao, 0.0)).xyz;
	vec2 direcao_tela = (PROJECTION_MATRIX * vec4(direcao_vista, 0.0)).xy;
	float tamanho = length(direcao_tela);
	if (tamanho > 0.0001) {
		// O traço de lápis é mais fino que o de tinta.
		float pixels = espessura * mix(0.55, 1.0, smoothstep(0.0, 0.5, lembrado));
		clip.xy += direcao_tela / tamanho * pixels * (2.0 / 720.0) * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, 1.0) * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec2 px = pixel_720(FRAGCOORD.xy, VIEWPORT_SIZE);
	if (rascunho_descarta(px, presenca)) {
		discard;
	}
	ALBEDO = mix(cor_grafite.rgb, cor_tinta.rgb, smoothstep(0.0, 0.5, lembrado));
}
