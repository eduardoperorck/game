// Funções do visual de HQ, usadas por hq.gdshader e contorno.gdshader.

// Escala dos padrões: os pontos e as linhas têm o mesmo tamanho em qualquer
// resolução, medido como se a tela tivesse 720 pixels de altura.
vec2 pixel_720(vec2 frag, vec2 tela) {
	return frag / tela.y * 720.0;
}

// Pontilhado ordenado (Bayer 4x4): devolve um valor de 0 a 1 por pixel.
float bayer2(vec2 a) {
	a = floor(a);
	return fract(dot(a, vec2(0.5, a.y * 0.75)));
}
float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

// Some aos poucos: com presenca abaixo de 1, parte dos pixels é descartada.
bool rascunho_descarta(vec2 px, float presenca) {
	return presenca < 0.999 && bayer4(px * 0.5) >= presenca;
}

// Retícula de pontos a 45 graus. quanto: 0 sem tinta, 1 tudo tinta.
float reticula(vec2 px, float tamanho, float quanto) {
	vec2 p = px / tamanho;
	p = vec2(p.x + p.y, p.y - p.x) * 0.7071;
	vec2 c = fract(p) - 0.5;
	float raio = sqrt(clamp(quanto, 0.0, 1.0)) * 0.72;
	return 1.0 - smoothstep(raio - 0.06, raio + 0.06, length(c));
}

// Hachura de lápis: linhas diagonais, mais grossas quanto mais escuro.
float hachura(vec2 px, float espacamento, float quanto) {
	float linha = fract((px.x + px.y) / espacamento);
	float largura = clamp(quanto, 0.0, 1.0) * 0.55;
	return step(linha, largura);
}
