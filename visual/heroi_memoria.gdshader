shader_type spatial;
// O herói 3D (A8): a textura pintada à mão, com a luz já pintada nela.
// Três estados de cor no mesmo mapa UV: vazio (0), vestígio (1), lembrança (2).
// "memoria" mistura os vizinhos: a cor volta conforme ele recupera quem é.
render_mode unshaded, cull_disabled;

uniform sampler2D vazio : source_color, filter_linear_mipmap;
uniform sampler2D vestigio : source_color, filter_linear_mipmap;
uniform sampler2D lembranca : source_color, filter_linear_mipmap;
uniform float memoria : hint_range(0.0, 2.0) = 1.0;
// Um pouco de volume por cima da luz pintada, para ler em qualquer ângulo da câmera.
uniform float volume : hint_range(0.0, 1.0) = 0.35;
// Pisca branco ao levar dano (0 normal, 1 branco).
uniform float clarao : hint_range(0.0, 1.0) = 0.0;
// Clareia um pouco e acende a borda, para o corpo escuro não sumir no chão escuro.
uniform float brilho : hint_range(0.5, 2.0) = 1.2;
uniform vec3 cor_borda : source_color = vec3(0.55, 0.5, 0.75);
// O dash: o corpo vira sombra (0 normal, 1 sombra), escuro com a borda acesa.
uniform float sombra : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 a = texture(vazio, UV).rgb;
	vec3 b = texture(vestigio, UV).rgb;
	vec3 c = texture(lembranca, UV).rgb;
	vec3 cor = memoria < 1.0 ? mix(a, b, memoria) : mix(b, c, memoria - 1.0);
	vec3 luz = normalize(vec3(0.35, 0.7, 0.6));
	float lado = clamp(dot(NORMAL, luz), 0.0, 1.0);
	cor *= mix(1.0, mix(0.7, 1.15, lado), volume);
	cor *= brilho;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	cor += cor_borda * borda * 0.35;
	cor = mix(cor, vec3(0.05, 0.03, 0.09), sombra * 0.92);
	cor += vec3(0.5, 0.32, 0.9) * borda * sombra * 1.6;
	ALBEDO = mix(cor, vec3(1.0), clarao);
}
