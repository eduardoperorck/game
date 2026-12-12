shader_type spatial;
render_mode unshaded, cull_back;

// Visual de HQ: luz em três faixas, retícula na meia-luz e o estado da memória.
//
//   lembrado 0   → lápis: papel e hachura cinza
//   lembrado 0,5 → tinta: papel e retícula preta
//   lembrado 1   → cor: a cor do objeto, com retícula e sombra coloridas
//
//   presenca 1 → sólido; abaixo de 1 vira rascunho pontilhado (some aos poucos)
//
// A luz é uma direção fixa, desenhada, e não vem das lâmpadas da cena. Assim
// a cor final é exatamente a escolhida, como numa página de HQ.

#include "res://visual/hq_comum.gdshaderinc"

uniform vec4 cor : source_color = vec4(0.75, 0.32, 0.28, 1.0);
uniform vec4 cor_sombra : source_color = vec4(0.32, 0.22, 0.36, 1.0);
uniform float lembrado : hint_range(0.0, 1.0) = 1.0;
uniform float presenca : hint_range(0.0, 1.0) = 1.0;

group_uniforms luz;
uniform vec3 direcao_luz = vec3(-0.45, 0.8, 0.55);
// Onde começam a meia-luz e a sombra (0 a 1).
uniform float limite_meia_luz : hint_range(0.0, 1.0) = 0.62;
uniform float limite_sombra : hint_range(0.0, 1.0) = 0.25;
group_uniforms;

group_uniforms papel;
uniform vec4 cor_papel : source_color = vec4(0.29, 0.294, 0.333, 1.0);
uniform vec4 cor_grafite : source_color = vec4(0.102, 0.106, 0.137, 1.0);
uniform vec4 cor_tinta : source_color = vec4(0.078, 0.082, 0.106, 1.0);
uniform float tamanho_reticula = 6.0;
group_uniforms;

void fragment() {
	vec2 px = pixel_720(FRAGCOORD.xy, VIEWPORT_SIZE);
	if (rascunho_descarta(px, presenca)) {
		discard;
	}

	vec3 luz = normalize((VIEW_MATRIX * vec4(normalize(direcao_luz), 0.0)).xyz);
	float n = dot(normalize(NORMAL), luz) * 0.5 + 0.5;
	float meia = 1.0 - step(limite_meia_luz, n); // 1 na meia-luz e na sombra
	float sombra = 1.0 - step(limite_sombra, n); // 1 só na sombra

	// Quanto de "escuro" em cada faixa, para os padrões.
	float escuro = mix(0.0, mix(0.35, 0.8, sombra), meia);

	vec3 lapis = mix(cor_papel.rgb, cor_grafite.rgb, hachura(px, 5.0, escuro) * 0.8);
	vec3 tinta = mix(cor_papel.rgb, cor_tinta.rgb, reticula(px, tamanho_reticula, escuro));
	vec3 pontos = mix(cor.rgb, cor_sombra.rgb, reticula(px, tamanho_reticula, 0.4));
	vec3 colorido = mix(cor.rgb, mix(pontos, cor_sombra.rgb, sombra), meia);

	vec3 final = mix(lapis, tinta, smoothstep(0.0, 0.5, lembrado));
	final = mix(final, colorido, smoothstep(0.5, 1.0, lembrado));
	ALBEDO = final;
}
