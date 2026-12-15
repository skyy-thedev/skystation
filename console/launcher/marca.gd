extends RefCounted
## Marca do SkyStation (dez/2026) e a intro animada que roda antes de abrir um jogo.
## O símbolo é o S·S da SKYZ deitado: parece um controle (os ganchos são as empunhaduras e os vãos ficam
## onde estariam os analógicos) e forma os dois S de Sky Station, encaixados pela diagonal do meio.
## Prancha da identidade: /mnt/project-files/marca/ no projeto; SVGs oficiais em res://marca/.
##
## Linha do tempo da intro (segundos):
##   0,00  o fundo cobre o menu
##   0,10  as duas metades entram pelos lados…
##   0,60  …e se encaixam pela diagonal: "clique" de luz, anel e um tranco na tela
##   0,75  os analógicos acendem nos vãos e o controle balança (como se alguém o pegasse)
##   1,00  o lettering SKYSTATION aparece embaixo, da esquerda para a direita
##   LANCA o jogo começa a abrir por trás (o emulador carrega enquanto a intro termina)
##   2,15  o símbolo cresce e some; 2,35 o fundo se abre para a tela de abertura do jogo

const DURACAO := 2.7
const LANCA := 1.5     # quando o processo do jogo é criado

# Paleta oficial
const INDIGO := Color("13017c")
const PULSO := Color("3d2bff")
const CEU := Color("4fd3ff")
const NOITE := Color("070815")
const NEVOA := Color("eef1f8")
const TINTA := Color("0b0b1a")

# Símbolo normalizado (0..1 na largura e na altura; proporção larg/alt = ASPECTO), tirado do PDF de Sky.
const ASPECTO := 1.99049
const SIMBOLO := [Vector2(0.00191, 0.32891), Vector2(0.16905, 0.0), Vector2(0.34718, 0.00077), Vector2(0.34622, 0.33157),
	Vector2(0.1681, 0.3308), Vector2(0.16714, 0.6616), Vector2(0.35558, 0.66375), Vector2(0.54985, 0.00435),
	Vector2(1.0, 0.00949), Vector2(0.99809, 0.67108), Vector2(0.83095, 1.0), Vector2(0.65429, 0.99798),
	Vector2(0.65524, 0.66717), Vector2(0.8319, 0.66919), Vector2(0.83285, 0.33839), Vector2(0.64442, 0.33624),
	Vector2(0.45015, 0.99564), Vector2(0.0, 0.9905)]
# as duas metades, cortadas no meio da diagonal: S de Sky (esquerda) e S de Station (direita)
const METADE_E := [Vector2(0.00191, 0.32891), Vector2(0.16905, 0.0), Vector2(0.34718, 0.00077), Vector2(0.34622, 0.33157),
	Vector2(0.1681, 0.3308), Vector2(0.16714, 0.6616), Vector2(0.35558, 0.66375), Vector2(0.54985, 0.00435),
	Vector2(0.64573, 0.00544), Vector2(0.35429, 0.99455), Vector2(0.0, 0.9905)]
const METADE_D := [Vector2(0.64573, 0.00544), Vector2(1.0, 0.00949), Vector2(0.99809, 0.67108), Vector2(0.83095, 1.0),
	Vector2(0.65429, 0.99798), Vector2(0.65524, 0.66717), Vector2(0.8319, 0.66919), Vector2(0.83285, 0.33839),
	Vector2(0.64442, 0.33624), Vector2(0.45015, 0.99564), Vector2(0.35429, 0.99455)]
const COSTURA := [Vector2(0.35429, 0.99455), Vector2(0.64573, 0.00544)]
# centro dos vãos (onde ficam os "analógicos")
const VAO_E := Vector2(0.2597, 0.4965)
const VAO_D := Vector2(0.7433, 0.5024)

var m   # o Control do main.gd
var palavra: Texture2D = null      # lettering SKYSTATION em branco (tingido na hora de desenhar)
var _tentou_palavra := false
var som: AudioStreamPlayer = null


func _init(menu) -> void:
	m = menu


func _carregar_palavra() -> void:
	if _tentou_palavra:
		return
	_tentou_palavra = true
	var svg := FileAccess.get_file_as_string("res://marca/palavra-branca.svg")
	if svg == "":
		return
	var img := Image.new()
	if img.load_svg_from_string(svg, 0.62) == OK:   # ~950 px de largura: nítido até em 1080p
		img.generate_mipmaps()
		palavra = ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- ajudantes

static func _sat(x: float) -> float:
	return clampf(x, 0.0, 1.0)


static func _out3(x: float) -> float:
	x = _sat(x)
	return 1.0 - pow(1.0 - x, 3.0)


static func _out_back(x: float) -> float:
	x = _sat(x)
	var c := 1.9
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


func _claro() -> bool:
	return m.estilo == "nevoa"


# pontos do polígono em coordenadas locais (centro do símbolo na origem), com a cor do gradiente Horizonte
# (de baixo-esquerda para cima-direita, seguindo a diagonal) ou uma cor só
func _poligono(pts: Array, larg: float, desl: Vector2, cor_a: Color, cor_b: Color, a: float) -> void:
	var alt := larg / ASPECTO
	var p := PackedVector2Array()
	var c := PackedColorArray()
	for v in pts:
		p.append(Vector2((v.x - 0.5) * larg, (v.y - 0.5) * alt) + desl)
		var k := _sat((v.x + (1.0 - v.y)) * 0.5)
		var cor: Color = cor_a.lerp(cor_b, k)
		cor.a *= a
		c.append(cor)
	m._cv.draw_polygon(p, c)


# ---------------------------------------------------------------- a intro

## Desenha a intro no instante it (0..DURACAO). Por cima de tudo: o menu ou a tela de abertura ficam atrás.
func desenhar(w: float, h: float, it: float) -> void:
	_carregar_palavra()
	var cv: CanvasItem = m._cv
	var claro := _claro()
	# a luz (clique, analógicos, vibração) é o Céu da marca; nos temas de cor forte, o destaque do tema
	var luz: Color = PULSO if claro else CEU
	if m.estilo in ["terminal", "mosaico", "neon"]:
		luz = m.accent
	var fundo := NEVOA if claro else NOITE
	var cor_a := INDIGO if claro else PULSO
	var cor_b := INDIGO if claro else CEU
	var tinta := TINTA if claro else Color.WHITE

	# saída: tudo cresce um pouco e some
	var sai := _sat((it - 2.15) / 0.3)            # o símbolo cresce e some primeiro…
	var geral := 1.0 - sai * sai
	var a_fundo := _out3(it / 0.25) * (1.0 - _sat((it - 2.35) / 0.35))   # …depois o fundo revela a abertura
	cv.draw_rect(Rect2(0, 0, w, h), Color(fundo, a_fundo))
	# luz ambiente: um halo atrás do símbolo (claro: branco; escuro: índigo)
	var centro := Vector2(w * 0.5, h * 0.43)
	var halo := Color(1, 1, 1, 0.9) if claro else Color(PULSO, 0.32)
	m._glow(centro, h * 0.62, Color(halo, halo.a * a_fundo))
	# linha do horizonte que corre a tela no clique
	var larg := minf(w * 0.40, h * 0.68)
	var esc := 1.0 + 0.18 * _out3(sai)
	larg *= esc
	var alt := larg / ASPECTO

	# tranco do clique + vibração do "rumble"
	var tranco := Vector2.ZERO
	if it > 0.6 and it < 1.25:
		var f := exp(-(it - 0.6) * 7.0)
		tranco = Vector2(sin(it * 97.0), cos(it * 83.0)) * 5.0 * f
	# balanço: o controle sendo pego na mão (gira e sobe/desce um pouco, amortecendo)
	var b := maxf(it - 0.68, 0.0)
	var amort := exp(-b * 1.5)
	var giro := -0.13 * sin(b * TAU * 1.25) * amort if it > 0.68 else 0.0
	var sobe := -10.0 * sin(b * TAU * 1.25 + 0.6) * amort if it > 0.68 else 0.0
	var pos := centro + tranco + Vector2(0, sobe)

	# entrada das metades (de fora para dentro, com leve inclinação contrária)
	var e := _out_back((it - 0.1) / 0.5)
	var longe := w * 0.55
	var off_e := Vector2(-longe * (1.0 - e), 0)
	var off_d := Vector2(longe * (1.0 - e), 0)
	var a_sim := _sat((it - 0.08) / 0.18) * geral
	var gir_e := giro - 0.35 * (1.0 - _out3((it - 0.1) / 0.5))
	var gir_d := giro + 0.35 * (1.0 - _out3((it - 0.1) / 0.5))

	# rastro de movimento enquanto as metades viajam
	if it < 0.62:
		for i in range(3, 0, -1):
			var atraso := float(i) * 0.045
			var e2 := _out_back((it - 0.1 - atraso) / 0.5)
			var ra := 0.14 * a_sim * (1.0 - float(i) / 4.0)
			cv.draw_set_transform(pos + Vector2(-longe * (1.0 - e2), 0), gir_e, Vector2.ONE)
			_poligono(METADE_E, larg, Vector2.ZERO, luz, luz, ra)
			cv.draw_set_transform(pos + Vector2(longe * (1.0 - e2), 0), gir_d, Vector2.ONE)
			_poligono(METADE_D, larg, Vector2.ZERO, luz, luz, ra)

	# sombra suave (só no tema claro, onde o símbolo "pousa" no fundo)
	if claro and a_sim > 0.0:
		cv.draw_set_transform(pos + Vector2(0, alt * 0.09), giro, Vector2.ONE)
		_poligono(SIMBOLO, larg, Vector2.ZERO, Color(INDIGO, 0.10), Color(INDIGO, 0.10), a_sim * _sat((it - 0.55) / 0.2))

	cv.draw_set_transform(pos + off_e, gir_e, Vector2.ONE)
	_poligono(METADE_E, larg, Vector2.ZERO, cor_a, cor_b, a_sim)
	cv.draw_set_transform(pos + off_d, gir_d, Vector2.ONE)
	_poligono(METADE_D, larg, Vector2.ZERO, cor_a, cor_b, a_sim)
	# depois do encaixe, o símbolo inteiro por cima (some a emenda entre as metades)
	if it >= 0.6:
		cv.draw_set_transform(pos, giro, Vector2.ONE)
		_poligono(SIMBOLO, larg, Vector2.ZERO, cor_a, cor_b, geral)

	# o clique: a costura acende e a luz escorre pela diagonal
	var clique := it - 0.6
	if clique > -0.02 and clique < 0.9:
		var fl := _sat(1.0 - clique / 0.9)
		fl = fl * fl
		var c0: Vector2 = Vector2((COSTURA[0].x - 0.5) * larg, (COSTURA[0].y - 0.5) * alt)
		var c1: Vector2 = Vector2((COSTURA[1].x - 0.5) * larg, (COSTURA[1].y - 0.5) * alt)
		var ext := (c1 - c0) * 0.25
		cv.draw_set_transform(pos, giro, Vector2.ONE)
		cv.draw_line(c0 - ext, c1 + ext, Color(luz.lightened(0.3), 0.35 * fl * geral), larg * 0.05, true)
		cv.draw_line(c0 - ext * 0.5, c1 + ext * 0.5, Color(Color.WHITE, 0.95 * fl * geral), maxf(2.0, larg * 0.012), true)
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# anel que se expande a partir do centro
		var r := larg * (0.45 + 0.9 * _out3(clique / 0.7))
		var ra := _sat(1.0 - clique / 0.7) * geral
		if ra > 0.0:
			cv.draw_arc(pos, r, 0, TAU, 96, Color(luz, 0.45 * ra), maxf(2.0, larg * 0.012 * ra), true)
		m._glow(pos, larg * 0.9, Color(luz, 0.35 * fl * geral))

	# os analógicos acendem nos vãos e mexem um pouco (como dedões no controle)
	cv.draw_set_transform(pos, giro, Vector2.ONE)
	for i in 2:
		var vao: Vector2 = VAO_E if i == 0 else VAO_D
		var nasce := _out_back((it - 0.75 - 0.1 * i) / 0.35)
		if nasce <= 0.0:
			continue
		var c := Vector2((vao.x - 0.5) * larg, (vao.y - 0.5) * alt)
		var r_anel := larg * 0.052 * nasce
		var mexe := Vector2(sin(it * 5.0 + i * 2.0), cos(it * 4.0 + i)) * larg * 0.012 * _sat((it - 1.0) / 0.3)
		m._glow(c, r_anel * 3.0, Color(luz, 0.35 * geral))
		cv.draw_arc(c, r_anel, 0, TAU, 48, Color(luz, geral), maxf(2.0, larg * 0.014), true)
		cv.draw_circle(c + mexe, r_anel * 0.46, Color(luz.lightened(0.15), geral))

	# ondas de vibração dos dois lados ( ))) ), como o rumble de um controle
	var vib := _sat((it - 0.62) / 0.1) * _sat(1.0 - (it - 0.95) / 0.45) * geral
	if vib > 0.0:
		for lado in [-1.0, 1.0]:
			for k in 3:
				var rr := larg * (0.58 + 0.07 * k + 0.03 * sin(it * 30.0 + k))
				var ang0 := (0.0 if lado > 0 else PI) - 0.32
				cv.draw_arc(Vector2.ZERO, rr, ang0, ang0 + 0.64, 16, Color(luz, vib * (0.7 - 0.2 * k)), maxf(2.0, larg * 0.01), true)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# lettering SKYSTATION: entra da esquerda para a direita, subindo um pouco
	if palavra != null:
		var rev := _out3((it - 1.0) / 0.5)
		if rev > 0.0:
			var pw := larg * 0.86
			var ph := pw * palavra.get_height() / palavra.get_width()
			var py := centro.y + alt * 0.5 + alt * 0.30 + (1.0 - rev) * 14.0
			var px := w * 0.5 - pw * 0.5
			var src := Rect2(0, 0, palavra.get_width() * rev, palavra.get_height())
			cv.draw_texture_rect_region(palavra, Rect2(px, py, pw * rev, ph), src, Color(tinta, geral * _sat(rev * 1.4)))
			# brilho que passa pela palavra
			var brilho_x := px + pw * _sat((it - 1.15) / 0.7)
			if it > 1.15 and it < 1.85:
				m._glow(Vector2(brilho_x, py + ph * 0.5), ph * 1.2, Color(luz, 0.35 * geral))


# ---------------------------------------------------------------- som

## Som da intro, sintetizado (como os outros sons do menu): um sopro que cresce, o clique do encaixe,
## um ronco curto de vibração e um acorde brilhante quando o lettering aparece.
func tocar() -> void:
	if not m.sounds_on or m.modo_leve:
		return
	if som == null:
		som = AudioStreamPlayer.new()
		som.stream = _sintetizar()
		som.volume_db = -6.0
		m.add_child(som)
	som.play()


func _sintetizar() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 2.2)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var lp := 0.0
	for i in n:
		var x := float(i) / rate
		var v := 0.0
		# sopro: ruído filtrado que cresce até o clique (0,1 → 0,6 s)
		if x < 0.62:
			var env := _sat((x - 0.05) / 0.55)
			var corte := 0.04 + 0.3 * env
			lp += (rng.randf_range(-1.0, 1.0) - lp) * corte
			v += lp * env * env * 0.55
		# clique do encaixe (0,6 s): estalo grave + agudo curtinho
		var c := x - 0.6
		if c >= 0.0 and c < 0.25:
			v += sin(TAU * 140.0 * c) * exp(-c * 30.0) * 0.9
			v += sin(TAU * 2400.0 * c) * exp(-c * 90.0) * 0.35
		# vibração (rumble) curta
		if c >= 0.05 and c < 0.6:
			v += sin(TAU * 55.0 * c + 3.0 * sin(TAU * 9.0 * c)) * exp(-(c - 0.05) * 5.0) * 0.35
		# acorde quando o lettering entra (1,0 s): ré maior com brilho
		var d := x - 1.0
		if d >= 0.0:
			var env2 := _sat(d / 0.04) * exp(-d * 2.2)
			for f in [587.33, 739.99, 880.0, 1174.66]:
				v += sin(TAU * f * d) * env2 * 0.09
				v += sin(TAU * f * 2.0 * d) * env2 * 0.025
		s[i] = v * 0.8
	return m._pcm(s, rate)
