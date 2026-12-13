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
uniform vec3 cor_borda : source_color = vec3(0.55, 0.55, 0.58);
// O dash: o corpo vira sombra (0 normal, 1 sombra), escuro com a borda acesa.
uniform float sombra : hint_range(0.0, 1.0) = 0.0;
// O corpo se desfaz em sombra (0 inteiro, 1 sumido): some dos pés para cima, com borda negra.
uniform float desfeito : hint_range(0.0, 1.0) = 0.0;

varying vec3 pos_corpo;

float _h(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float _ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(_h(i), _h(i + vec3(1, 0, 0)), f.x), mix(_h(i + vec3(0, 1, 0)), _h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(_h(i + vec3(0, 0, 1)), _h(i + vec3(1, 0, 1)), f.x), mix(_h(i + vec3(0, 1, 1)), _h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	pos_corpo = VERTEX;
}

void fragment() {
	float marca = 1.0;
	if (desfeito > 0.0) {
		marca = _ruido(pos_corpo * 7.0) * 0.6 + _ruido(pos_corpo * 19.0) * 0.15 + clamp(pos_corpo.y / 1.9, 0.0, 1.0) * 0.25;
		if (marca < desfeito * 1.05) {
			discard;
		}
	}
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
	cor = mix(cor, vec3(0.03, 0.03, 0.035), sombra * 0.92);
	cor += vec3(0.3, 0.3, 0.32) * borda * sombra;
	if (desfeito > 0.0 && marca < desfeito * 1.05 + 0.07) {
		cor = vec3(0.02, 0.02, 0.025);
	}
	ALBEDO = mix(cor, vec3(1.0), clarao);
}
