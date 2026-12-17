extends RefCounted
## Design 2.0 (dez/2026): os estilos da tela inicial. Cada estilo desenha o fundo, o cabeçalho, a
## navegação entre categorias, os itens e a ficha do item em foco. Os dados (categorias, itens, arte,
## ficha) continuam no main.gd; aqui fica só o desenho. "ps3" não passa por aqui: é a XMB original
## do main.gd, guardada como tema clássico.

# 11/dez: Névoa é o padrão recomendado (vem primeiro e é a sugestão do assistente de primeiro acesso)
const LISTA := ["nevoa", "cinema", "mosaico", "neon", "terminal", "holo", "ps3"]
const PADRAO := "nevoa"
const NOMES := {
	"cinema": "Cinema", "holo": "Holo", "mosaico": "Mosaico", "nevoa": "Névoa",
	"terminal": "Terminal", "neon": "Neon", "ps3": "Clássico (PS3)",
}
const DESCR := {
	"cinema": "Catálogo de streaming: arte em tela cheia e fileiras de capas",
	"holo": "HUD tático: grade técnica, cantos chanfrados e fileira de capas",
	"mosaico": "Painel em blocos: destaque, recentes, SkyNetwork e sistema",
	"nevoa": "Tema claro e suave, capas grandes e arredondadas",
	"terminal": "Retrô de monitor antigo, verde fósforo",
	"neon": "Arcade anos 80: chão quadriculado e carrossel 3D",
	"ps3": "A interface original, com as ondas e as cores do Tema",
}
# cor de destaque própria de cada estilo (a "Cor de destaque" das Configurações pode trocar)
# 15/dez: o Névoa (padrão) usa o Pulso da marca (#3d2bff)
const DESTAQUE := {
	"cinema": Color("e8463c"), "holo": Color("22d3ee"), "mosaico": Color("c6f432"),
	"nevoa": Color("3d2bff"), "terminal": Color("4ade80"), "neon": Color("ff4fd8"),
}
# estilos em que os itens ficam numa fileira: ◀ ▶ andam nos itens e L1/R1 trocam de categoria (11/dez)
const FILEIRA := ["cinema", "holo", "mosaico", "nevoa", "neon"]
const DIAS := ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]
const MESES := ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]

var m   # o Control do main.gd (sem tipo: os ajudantes dele são chamados pelo nome)


func _init(menu) -> void:
	m = menu


func desenhar(estilo: String, w: float, h: float, a: float) -> void:
	match estilo:
		"holo":
			_holo(w, h, a)
		"mosaico":
			_mosaico(w, h, a)
		"nevoa":
			_nevoa(w, h, a)
		"terminal":
			_terminal(w, h, a)
		"neon":
			_neon(w, h, a)
		_:
			_cinema(w, h, a)
	_assinatura(estilo, w, h, a)


# ---------------------------------------------------------------- 17/dez: a assinatura de cada tema
# Um detalhe por cima do desenho que dá a cara do tema: luz que respira no Névoa, vinheta e grão de filme
# no Cinema, grade de pontos no Mosaico, estrelas e brilho no horizonte no Neon, tubo de CRT no Terminal e
# varredura de radar no Holo. Tudo leve: no modo leve ou com gráficos baixos fica só a parte parada.

func _assinatura(estilo: String, w: float, h: float, a: float) -> void:
	if a <= 0.01:
		return
	var t := float(Time.get_ticks_msec()) / 1000.0
	var vivo: bool = not (m.low_gfx or m.modo_leve)
	var acc: Color = m.accent
	match estilo:
		"nevoa":
			if vivo:   # duas luzes grandes que flutuam devagar atrás do conteúdo, como névoa iluminada
				m._glow(Vector2(w * (0.78 + 0.05 * sin(t * 0.11)), h * (0.22 + 0.04 * cos(t * 0.13))), w * 0.42,
					Color(acc, 0.10 * a))
				m._glow(Vector2(w * (0.18 + 0.04 * cos(t * 0.09)), h * (0.86 + 0.03 * sin(t * 0.12))), w * 0.36,
					Color(acc.lerp(Color("ff9ad5"), 0.5), 0.07 * a))
			m._grad(Rect2(0, 0, w, 3), Color(acc, 0.0), Color(acc, 0.55 * a))   # fio de luz no alto
		"cinema":
			var esc := Color(0, 0, 0, 0.55 * a)
			m._grad(Rect2(0, 0, w * 0.10, h), esc, Color(0, 0, 0, 0))
			m._grad(Rect2(w * 0.90, 0, w * 0.10, h), Color(0, 0, 0, 0), esc)
			m._grad(Rect2(0, h - h * 0.06, w, h * 0.06), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5 * a), false)
			if vivo:   # grão de filme: pontinhos que mudam 12 vezes por segundo
				var rng := RandomNumberGenerator.new()
				rng.seed = int(t * 12.0)
				for i in 90:
					var c := 1.0 if rng.randf() > 0.5 else 0.0
					m.draw_rect(Rect2(rng.randf() * w, rng.randf() * h, 2, 2), Color(c, c, c, 0.05 * a))
		"mosaico":
			var passo := 28.0
			var cor := Color(acc, 0.05 * a)
			var y := passo * 0.5
			while y < h:
				var x := passo * 0.5
				while x < w:
					m.draw_rect(Rect2(x, y, 2, 2), cor)
					x += passo
				y += passo
		"neon":
			var hz := 380.0   # o mesmo horizonte do chão quadriculado do _neon
			if vivo:
				var rng := RandomNumberGenerator.new()
				rng.seed = 1984
				for i in 60:   # estrelas que piscam no céu, acima do horizonte
					var p := Vector2(rng.randf() * w, rng.randf() * h * 0.32)
					var b := 0.35 + 0.65 * absf(sin(t * (0.6 + rng.randf() * 1.4) + rng.randf() * 6.0))
					m.draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 0.85, 1, 0.5 * b * a))
				m._glow(Vector2(w * 0.5, hz), w * 0.45, Color(acc, (0.10 + 0.04 * sin(t * 1.3)) * a))
			m._grad(Rect2(0, hz - 1, w * 0.5, 2), Color(acc, 0.0), Color(acc, 0.7 * a))
			m._grad(Rect2(w * 0.5, hz - 1, w * 0.5, 2), Color(acc, 0.7 * a), Color(acc, 0.0))
		"terminal":
			var y := 0.0
			while y < h:   # linhas do tubo de CRT
				m.draw_rect(Rect2(0, y, w, 1), Color(0, 0, 0, 0.16 * a))
				y += 3.0
			if vivo:   # faixa clara que rola devagar, como num monitor antigo
				var fy := fmod(t * 60.0, h + 160.0) - 80.0
				m._grad(Rect2(0, fy, w, 80), Color(acc, 0.0), Color(acc, 0.035 * a), false)
			var esc := Color(0, 0, 0, 0.45 * a)
			m._grad(Rect2(0, 0, w * 0.06, h), esc, Color(0, 0, 0, 0))
			m._grad(Rect2(w * 0.94, 0, w * 0.06, h), Color(0, 0, 0, 0), esc)
			m._grad(Rect2(0, 0, w, h * 0.05), esc, Color(0, 0, 0, 0), false)
			m._grad(Rect2(0, h * 0.95, w, h * 0.05), Color(0, 0, 0, 0), esc, false)
		"holo":
			var l := 26.0
			var mg := 14.0
			var cor := Color(acc, 0.55 * a)
			for c in [Vector2(mg, mg), Vector2(w - mg, mg), Vector2(mg, h - mg), Vector2(w - mg, h - mg)]:
				var sx := 1.0 if c.x < w * 0.5 else -1.0
				var sy := 1.0 if c.y < h * 0.5 else -1.0
				m.draw_line(c, c + Vector2(l * sx, 0), cor, 2.0)
				m.draw_line(c, c + Vector2(0, l * sy), cor, 2.0)
			if vivo:   # varredura de radar descendo a tela
				var vy := fmod(t * 0.18, 1.0) * h
				m._grad(Rect2(0, vy - 60, w, 60), Color(acc, 0.0), Color(acc, 0.06 * a), false)
				m.draw_rect(Rect2(0, vy, w, 1), Color(acc, 0.22 * a))
				var hex := "%06X · SYNC %02d%% · %s" % [int(t * 977.0) % 0xFFFFFF, int(60 + 39 * absf(sin(t * 0.7))), _hora()]
				_t(hex, Vector2(mg + 8, h - mg - 8), 11, Color(acc, 0.55 * a))


# ---------------------------------------------------------------- ajudantes

func _t(s: String, pos: Vector2, fs: int, col: Color, bold: bool = false, larg: float = -1.0,
		al: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	m._text(s, pos, fs, col, bold, larg, al)


func _tw(s: String, fs: int, bold: bool = false) -> float:
	var f: Font = m.font_bold if bold else m.font
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _multi(s: String, pos: Vector2, larg: float, fs: int, linhas: int, col: Color, bold: bool = false,
		al: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	m.draw_multiline_string(m.font_bold if bold else m.font, pos, s, al, larg, fs, linhas, col)


func _alto(s: String, larg: float, fs: int, linhas: int, bold: bool = false) -> float:
	if s == "":
		return 0.0
	var f: Font = m.font_bold if bold else m.font
	return f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, larg, fs, linhas).y


func _fit(s: String, fs: int, larg: float, bold: bool = false) -> String:
	return m._fit(s, fs, larg, bold)


func _r(r: Rect2, col: Color, raio: int = 0, borda: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	if raio == 0 and bw == 0:
		m.draw_rect(r, col)
	else:
		m._rrect(r, col, raio, borda, bw)


func _borda(r: Rect2, col: Color, lw: float) -> void:
	m.draw_rect(r, col, false, lw)


func _hora() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%02d:%02d" % [dt["hour"], dt["minute"]]


func _data() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%s, %d de %s" % [DIAS[dt["weekday"]], dt["day"], MESES[dt["month"] - 1]]


func _cats() -> Array:
	return m.cats


func _itens() -> Array:
	if m.cats.is_empty():
		return []
	return m.cats[m.cat]["items"]


func _cat_nome() -> String:
	if m.cats.is_empty():
		return ""
	return str(m.cats[m.cat].get("title", ""))


func _quem() -> String:
	return str(m.profile_name) if str(m.profile_name) != "" else "Convidado"


func _cor_item(it: Dictionary) -> Color:
	var c: Color = it.get("color", Color(0, 0, 0, 0))
	return c if c.a > 0.0 else m.accent


func _titulo(it: Dictionary) -> String:
	return str(it.get("title", "")).trim_prefix("★ ")


func _info() -> Dictionary:
	# o que a ficha do item em foco mostra: título, linha de cima (sistema, tempo…) e o resumo em português
	var it: Dictionary = m._cur()
	var r := {"it": it, "titulo": "", "linha": "", "resumo": "", "jogo": false, "botao": "Abrir"}
	if it.is_empty():
		return r
	r["titulo"] = _titulo(it)
	var jogo: bool = str(it.get("kind", "")) == "game"
	r["jogo"] = jogo
	if jogo:
		r["botao"] = "Jogar"
		r["linha"] = str(it.get("sub", ""))
		r["resumo"] = str(it.get("desc", ""))
		var f: Dictionary = m.ficha_on
		if not f.is_empty() and str(m.ficha_on_game.get("id", "")) == str(it["game"].get("id", "")):
			var res: String = m._nulo(f.get("resumo"))
			if res != "":
				r["resumo"] = res
			if typeof(f.get("generos")) == TYPE_ARRAY and not f["generos"].is_empty():
				r["linha"] = str(r["linha"]).split("  ·  ")[0] + "  ·  " + " / ".join(PackedStringArray(f["generos"].map(func(x): return str(x))))
	elif str(it.get("kind", "")) == "shot":
		r["botao"] = "Ver"
		r["linha"] = "Captura  ·  " + str(it.get("sub", ""))
	else:
		r["linha"] = _cat_nome()
		r["resumo"] = str(it.get("sub", ""))
	return r


func _uv_cobrir(tex: Texture2D, aspecto: float) -> Rect2:
	var ts := tex.get_size()
	var ta := ts.x / maxf(ts.y, 1.0)
	if ta > aspecto:
		var nw := aspecto / ta
		return Rect2((1.0 - nw) / 2.0, 0, nw, 1)
	var nh := ta / aspecto
	return Rect2(0, (1.0 - nh) / 2.0, 1, nh)


func _cobrir(tex: Texture2D, r: Rect2, col: Color) -> void:
	# a textura cobre o retângulo sem distorcer (corta as sobras), com cor/transparência
	if tex == null or r.size.x < 2.0 or r.size.y < 2.0:
		return
	var uv := _uv_cobrir(tex, r.size.x / r.size.y)
	var ts := tex.get_size()
	m.draw_texture_rect_region(tex, r, Rect2(uv.position * ts, uv.size * ts), col)


func _tex_poli(tex: Texture2D, pts: PackedVector2Array, uvs: PackedVector2Array, col: Color) -> void:
	m.draw_colored_polygon(pts, col, uvs, tex)


func _miniatura(it: Dictionary) -> Texture2D:
	if str(it.get("kind", "")) == "shot":
		if not it.has("thumb"):
			it["thumb"] = null
			var img := Image.load_from_file(str(it.get("path", "")))   # só quando aparece na tela
			if img != null and not img.is_empty():
				img.resize(320, int(320.0 * img.get_height() / max(1, img.get_width())), Image.INTERPOLATE_BILINEAR)
				it["thumb"] = ImageTexture.create_from_image(img)
		return it["thumb"]
	return it.get("cover", null)


func _capa(it: Dictionary, r: Rect2, a: float, fundo_acao: Color = Color(0, 0, 0, 0), cor_icone: Color = Color(1, 1, 1, 1)) -> void:
	# capa do jogo; sem capa, a caixa gerada do main.gd; ação (Wi-Fi, Desligar…) vira um bloco com o ícone
	var k := str(it.get("kind", ""))
	var tex := _miniatura(it)
	if bool(it.get("redondo", false)) and (tex != null or str(it.get("glyph", "")) != ""):
		m._icone_app(tex, r, a, _cor_item(it), str(it.get("glyph", "")))   # 17/dez: apps com ícone redondo
		return
	if tex != null:
		_cobrir(tex, r, Color(1, 1, 1, a))
		if it.get("original", false):
			m._selo_original(r, a)
		return
	if str(it.get("sistema", "")) != "":   # 11/dez: sistema dentro de Jogos vira uma caixa com a empresa no topo
		m._capa_gerada(r, _titulo(it), str(it.get("empresa", "")), _cor_item(it), a, null, str(it.get("glyph", "")))
		return
	if k == "game":
		m._capa_gerada(r, _titulo(it), m._rotulo_jogo(it.get("game", {})), _cor_item(it), a)
		if it.get("original", false):
			m._selo_original(r, a)
		return
	var fundo := fundo_acao if fundo_acao.a > 0.0 else _cor_item(it).darkened(0.55)
	_r(r, Color(fundo, fundo.a * a))
	var g := str(it.get("glyph", ""))
	if g != "":
		var ci := cor_icone
		var c: Color = it.get("color", Color(0, 0, 0, 0))
		if str(it.get("kind", "")) == "action" and c.a > 0.0 and cor_icone == Color(1, 1, 1, 1):
			ci = c
		m._icon(g, r.get_center(), minf(r.size.x, r.size.y) * 0.42, Color(ci, ci.a * a))


func _arte(r: Rect2, a: float, forca: float = 0.85, tinta: Color = Color(1, 1, 1)) -> float:
	# a arte larga do jogo (ou a capa, escurecida) entra depois de 1 s parado no item, como na XMB
	var s: float = maxf(m.art_a, m.art_prev_a)
	if m.art_prev != null and m.art_prev_a > 0.01:
		_cobrir(m.art_prev, r, Color(tinta, m.art_prev_a * forca * a))
	if m.art_tex != null and m.art_a > 0.01:
		_cobrir(m.art_tex, r, Color(tinta, m.art_a * (0.5 if m.art_is_cover else 1.0) * forca * a))
	return s


func _sumir_esq(r: Rect2, cor: Color) -> void:
	m._grad(r, cor, Color(cor, 0.0), true)


func _sumir_baixo(r: Rect2, cor: Color) -> void:
	m._grad(r, Color(cor, 0.0), cor, false)


func _fundo(cor: Color, a: float) -> void:
	# com papel de parede escolhido, o estilo só tinge a imagem; sem ele, cobre as ondas por inteiro
	var w: float = m.size.x
	var h: float = m.size.y
	m.draw_rect(Rect2(0, 0, w, h), Color(cor, (0.62 if not m.fundo.is_empty() else 1.0) * a))


func _abas(x0: float, larg: float, fs: int, gap: float, maiusc: bool, bold: bool = false) -> Array:
	# posições das abas de categoria numa faixa de largura fixa; rola para a aba atual ficar visível
	var cs := _cats()
	var xs: Array = []
	var acc := 0.0
	for i in cs.size():
		var nome := str(cs[i].get("title", ""))
		if maiusc:
			nome = nome.to_upper()
		var tipo := _aba_tipo(cs[i])
		var wi := _tw(nome, fs, bold)
		match tipo:
			"icone":
				wi = fs * 1.5
			"selo":
				wi = m._selo_largura(str(cs[i].get("icon", "")), fs * 2.4)
			"icone+texto":
				wi += fs * 1.5
		xs.append([i, acc, wi, nome, tipo, str(cs[i].get("icon", ""))])
		acc += wi + gap
	var total := acc - gap
	var off := 0.0
	if total > larg and not xs.is_empty():
		var cs_f: float = clampf(m.cat_smooth, 0.0, float(xs.size() - 1))
		var i0 := int(floor(cs_f))
		var i1 := mini(i0 + 1, xs.size() - 1)
		var c0: float = xs[i0][1] + xs[i0][2] / 2.0
		var c1: float = xs[i1][1] + xs[i1][2] / 2.0
		off = clampf(lerpf(c0, c1, cs_f - i0) - larg * 0.4, 0.0, total - larg)
	var out: Array = []
	for e in xs:
		var x: float = x0 + e[1] - off
		if x < x0 - 1.0 or x + e[2] > x0 + larg + 1.0:
			continue
		out.append([e[0], x, e[2], e[3], e[4], e[5]])
	return out


# 11/dez: ícones na barra de categorias. Energia vira só o ícone de energia; os consoles PlayStation
# mostram o selo próprio no lugar do nome; SkyStore, SkyNetwork e PC ganham o ícone antes do nome.
const ABA_ICONE := ["energia"]
const ABA_SELO := ["ps1", "ps2", "ps3", "psp", "vita"]
const ABA_ICONE_TEXTO := ["skystore", "skynetwork", "pc"]


func _aba_tipo(c: Dictionary) -> String:
	var id := str(c.get("id", ""))
	if ABA_ICONE.has(id):
		return "icone"
	if ABA_SELO.has(id):
		return "selo"
	if ABA_ICONE_TEXTO.has(id):
		return "icone+texto"
	return "texto"


func _aba(e: Array, pos: Vector2, fs: int, col: Color, bold: bool = false) -> void:
	# desenha o conteúdo de uma aba de _abas(): pos é a linha de base do texto, como em _t()
	var cy := pos.y - fs * 0.36
	match str(e[4]):
		"icone":
			m._icon(str(e[5]), Vector2(pos.x + e[2] / 2.0, cy), fs * 1.45, col)
		"selo":
			m._icon(str(e[5]), Vector2(pos.x + e[2] / 2.0, cy), fs * 2.4, col)
		"icone+texto":
			m._icon(str(e[5]), Vector2(pos.x + fs * 0.6, cy), fs * 1.3, col)
			_t(e[3], Vector2(pos.x + fs * 1.5, pos.y), fs, col, bold)
		_:
			_t(e[3], pos, fs, col, bold)


func _ombros(abas: Array, cy: float, fs: int, fundo: Color, txt: Color, a: float, folga: float = 14.0) -> void:
	# 11/dez: as teclas que trocam de categoria (L1/R1, LB/RB no Xbox, Q/E no teclado) nas pontas da barra
	if abas.is_empty():
		return
	var nomes: Array = m._ombro_nomes()
	var xl: float = abas[0][1] - folga
	var xr: float = abas[-1][1] + abas[-1][2] + folga
	for k in 2:
		var rot: String = nomes[k]
		var bw := maxf(fs * 2.2, _tw(rot, fs, true) + fs * 1.0)
		var r := Rect2((xl - bw) if k == 0 else xr, cy - fs * 0.8, bw, fs * 1.6)
		_r(r, Color(fundo, fundo.a * a), int(fs * 0.5))
		_t(rot, Vector2(r.position.x, cy + fs * 0.36), fs, Color(txt, txt.a * a), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _janela(n: int, visiveis: int, antes: int) -> float:
	# primeiro item visível de uma lista que rola acompanhando o item em foco (suave)
	if n <= visiveis:
		return 0.0
	return clampf(m.item_smooth - antes, 0.0, float(n - visiveis))


func _dicas(xd: float, y: float, fs: int, cor: Color, cor_botao: Color, a: float, maiusc: bool = false) -> void:
	# A abrir · B voltar · Y opções, alinhado à direita em xd
	var dicas := [["A", "Abrir"], ["B", "Voltar"], ["Y", m._rotulo_y()]]
	var x := xd
	for i in range(dicas.size() - 1, -1, -1):
		var rot: String = dicas[i][1].to_upper() if maiusc else dicas[i][1]
		var lw := _tw(rot, fs)
		x -= lw
		_t(rot, Vector2(x, y), fs, Color(cor, cor.a * a))
		x -= 8.0
		var bw := _tw(dicas[i][0], fs, true)
		x -= bw
		_t(dicas[i][0], Vector2(x, y), fs, Color(cor_botao, cor_botao.a * a), true)
		x -= 26.0


func _chanfro(r: Rect2, c: float, cor: Color, linha: Color = Color(0, 0, 0, 0), lw: float = 0.0) -> void:
	var p := PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y), Vector2(r.position.x, r.end.y),
		r.position + Vector2(0, c)])
	if cor.a > 0.0:
		m.draw_colored_polygon(p, cor)
	if lw > 0.0:
		p.append(p[0])
		m.draw_polyline(p, linha, lw, true)


func _sel_rect(r: Rect2) -> void:
	m.sel_rect = r   # de onde a capa "voa" para a tela de abertura do jogo


# 11/dez: controles ligados com a bateria de cada um, à vista no cabeçalho de todos os estilos
func _pads_larg(fs: int) -> float:
	var n: int = m.pads
	if n <= 0:
		return 0.0
	var tot := 0.0
	for i in n:
		tot += fs * 2.0
		if i < m.pad_bats.size():
			tot += _tw("%d%%" % int(m.pad_bats[i][0]), fs, true) + (fs * 0.9 if bool(m.pad_bats[i][1]) else 4.0)
		tot += fs * 0.9
	return tot


func _pads_hud(xr: float, cy: float, fs: int, cor: Color, acc: Color, a: float) -> float:
	# desenha alinhado à direita em xr; devolve onde terminou à esquerda (xr se não há controle)
	var x := xr - _pads_larg(fs)
	var x_ini := x
	for i in m.pads:
		m._icon("pad", Vector2(x + fs * 0.95, cy), fs * 1.9, Color(cor, a))
		x += fs * 2.0
		if i < m.pad_bats.size():
			var cap := int(m.pad_bats[i][0])
			var chg := bool(m.pad_bats[i][1])
			if chg:   # raio: carregando
				var b := Vector2(x + fs * 0.35, cy)
				m.draw_colored_polygon(PackedVector2Array([b + Vector2(1, -7), b + Vector2(-4, 1), b + Vector2(-1, 1),
					b + Vector2(-2, 7), b + Vector2(3, -2), b + Vector2(0, -2)]), Color(acc, a))
				x += fs * 0.9
			else:
				x += 4.0
			var baixa := cap <= 15 and not chg
			_t("%d%%" % cap, Vector2(x, cy + fs * 0.36), fs, Color(Color("ff8a4a") if baixa else cor, a), true)
			x += _tw("%d%%" % cap, fs, true)
		x += fs * 0.9
	return x_ini


# ---------------------------------------------------------------- 1. CINEMA: catálogo de streaming
# 11/dez: o antigo LINHA refeito no jeito "Netflix": arte do item em foco em tela cheia, ficha grande à
# esquerda e fileiras de capas embaixo (a da categoria atual e a seguinte espiando). ◀ ▶ nas capas, L1/R1
# trocam de categoria.

func _cinema(w: float, h: float, a: float) -> void:
	var bg := Color("0b0b0d")
	var txt := Color("f6f6f6")
	var mudo := Color("a9a9b0")
	var acc: Color = m.accent
	_fundo(bg, a)
	var inf := _info()
	var it: Dictionary = inf["it"]
	# arte em tela cheia (sem arte: a cor do item, bem escura), sumindo para a esquerda e para baixo
	var ar := Rect2(w * 0.18, 0, w * 0.82, h * 0.80)
	if not it.is_empty():
		var c := _cor_item(it).darkened(0.45)
		m._grad(ar, Color(c, 0.0), Color(c, 0.75 * a), true)
	_arte(ar, a, 1.0)
	_sumir_esq(Rect2(ar.position.x, 0, ar.size.x * 0.55, ar.size.y), Color(bg, a))
	m._grad(Rect2(0, 0, w, 110), Color(bg, 0.85 * a), Color(bg, 0.0), false)
	_sumir_baixo(Rect2(0, ar.end.y - h * 0.38, w, h * 0.38), Color(bg, a))
	m.draw_rect(Rect2(0, ar.end.y, w, h - ar.end.y), Color(bg, a))

	# cabeçalho
	var logo_w: float = m.marca.logo_horizontal(52, 44, 22, acc, acc.lightened(0.35), acc, a)
	var hr := _hora()
	var hw := _tw(hr, 15, true)
	_t(hr, Vector2(w - 52 - hw, 51), 15, Color(txt, a), true)
	var av := Rect2(w - 52 - hw - 52, 28, 34, 34)
	_r(av, Color(acc, a), 6)
	_t(_quem().substr(0, 1).to_upper(), Vector2(av.position.x, 51), 15, Color(bg, a), true, av.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var xp := _pads_hud(av.position.x - 18, 45, 13, mudo, acc, a)
	var xa := 52.0 + logo_w + 70.0
	var abas := _abas(xa, xp - 70 - xa, 14, 26, false)
	_ombros(abas, 46, 11, Color(1, 1, 1, 0.12), txt, a, 16)
	for e in abas:
		var on: bool = e[0] == m.cat
		_aba(e, Vector2(e[1], 51), 14, Color(txt if on else mudo, a), on)
		if on:
			_r(Rect2(e[1], 60, e[2], 3), Color(acc, a), 1)

	# ficha grande à esquerda
	var y_fila := h - 232.0
	if not it.is_empty():
		var larg := minf(w * 0.46, 600.0)
		var yb := y_fila - 44.0
		var b := Rect2(52, yb - 48, 150, 48)
		_r(b, Color(txt, a), 6)
		_t("▶  " + str(inf["botao"]).to_upper(), Vector2(b.position.x, yb - 17), 16, Color(bg, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(b.end.x + 12, yb - 48, 170, 48)
		_r(b2, Color(Color("6d6d74"), 0.7 * a), 6)
		_t("Y  Mais opções", Vector2(b2.position.x, yb - 17), 15, Color(txt, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var res := str(inf["resumo"])
		var rh := _alto(res, larg, 16, 3)
		var y := yb - 48 - 20 - rh
		if res != "":
			_multi(res, Vector2(52, y + 16), larg, 16, 3, Color(Color("dedee3"), a))
		var tit := str(inf["titulo"])
		var fs := 54 if _tw(tit, 54, true) < larg * 1.6 else 40
		var th := _alto(tit, larg, fs, 2, true)
		y -= 14 + th
		_multi(tit, Vector2(50, y + fs * 0.92), larg, fs, 2, Color(0, 0, 0, 0.5 * a), true)
		_multi(tit, Vector2(52, y + fs * 0.9), larg, fs, 2, Color(txt, a), true)
		var linha := str(inf["linha"])
		if linha != "":
			_t(_fit(linha.to_upper(), 12, larg), Vector2(52, y - 10), 12, Color(acc, a), true)

	# fileira da categoria atual
	var itens := _itens()
	var cur: int = m._cur_item()
	_t(_cat_nome(), Vector2(52, y_fila), 17, Color(txt, a), true)
	_t("%d / %d" % [cur + 1, itens.size()], Vector2(52 + _tw(_cat_nome(), 17, true) + 14, y_fila), 13, Color(mudo, a))
	var ch := 150.0
	var cw := ch * 0.75
	var passo := cw + 14.0
	var vis := maxi(1, int((w - 104) / passo))
	var ini := _janela(itens.size(), vis, 2)
	var yc := y_fila + 18.0
	for j in itens.size():
		var x := 52.0 + (float(j) - ini) * passo
		if x < -cw or x > w:
			continue
		var on := j == cur
		var r := Rect2(x, yc, cw, ch)
		if on:
			r = r.grow(6)
		_capa(itens[j], r, a * (1.0 if on else 0.75))
		if on:
			_r(r.grow(2), Color(0, 0, 0, 0), 4, Color(txt, a), 3)
			_sel_rect(r)
	_sumir_esq(Rect2(0, yc - 8, 40, ch + 16), Color(bg, a))
	# a categoria seguinte espiando embaixo
	if m.cat + 1 < _cats().size():
		var prox: Dictionary = _cats()[m.cat + 1]
		var yp := yc + ch + 40.0
		var ra := clampf((h - yp) / 30.0, 0.0, 1.0)
		_t(str(prox.get("title", "")), Vector2(52, yp), 15, Color(mudo, ra * a), true)
		var pi: Array = prox["items"]
		for j in mini(pi.size(), vis + 1):
			_capa(pi[j], Rect2(52.0 + j * passo, yp + 14, cw, ch), a * 0.35)


# ---------------------------------------------------------------- 2. HOLO: HUD tático

func _holo(w: float, h: float, a: float) -> void:
	var bg := Color("05080c")
	var txt := Color("e6f6fb")
	var mudo := Color("7f9aa6")
	var acc: Color = m.accent
	_fundo(bg, a)
	# grade técnica
	var gc := Color(acc, 0.05 * a)
	var gx := 0.0
	while gx < w:
		m.draw_rect(Rect2(gx, 0, 1, h), gc)
		gx += 40.0
	var gy := 0.0
	while gy < h:
		m.draw_rect(Rect2(0, gy, w, 1), gc)
		gy += 40.0
	var inf := _info()
	var it: Dictionary = inf["it"]
	var ar := Rect2(w - 760, 64, 760, 410)
	var s := _arte(ar, a)
	if not it.is_empty() and s < 1.0:
		var c := _cor_item(it).darkened(0.45)
		m._grad(ar, Color(c, 0.0), Color(c, 0.6 * (1.0 - s) * a), true)
	_sumir_esq(Rect2(ar.position.x, ar.position.y, 340, ar.size.y), Color(bg, a))
	_sumir_baixo(Rect2(ar.position.x, ar.end.y - 160, ar.size.x, 160), Color(bg, a))

	# cabeçalho
	m.draw_rect(Rect2(0, 0, w, 64), Color(bg, 0.7 * a))
	m.draw_rect(Rect2(0, 64, w, 1), Color(acc, 0.18 * a))
	m.marca.logo_horizontal(48, 33, 19, acc, acc.lightened(0.35), txt, a)
	var hr := _hora()
	var ini := _quem().substr(0, 2).to_upper()
	var chip := Rect2(w - 48 - 36, 14, 36, 36)
	_chanfro(chip, 8, Color(acc, a))
	_t(ini, Vector2(chip.position.x, 38), 14, Color(bg, a), true, 36, HORIZONTAL_ALIGNMENT_CENTER)
	var hw := _tw(hr, 14)
	_t(hr, Vector2(chip.position.x - 20 - hw, 38), 14, Color(mudo, a))
	var xp := _pads_hud(chip.position.x - 36 - hw, 33, 12, mudo, acc, a)
	var xa := 280.0
	var abas_h := _abas(xa, xp - 100 - xa, 13, 30, true)
	_ombros(abas_h, 33, 11, Color(acc, 0.14), acc, a, 22)
	for e in abas_h:
		var on: bool = e[0] == m.cat
		if on:
			_t("[", Vector2(e[1] - _tw("[ ", 13), 38), 13, Color(acc, a), true)
			_aba(e, Vector2(e[1], 38), 13, Color(acc, a), true)
			_t("]", Vector2(e[1] + e[2] + _tw(" ", 13), 38), 13, Color(acc, a), true)
			_r(Rect2(e[1] - _tw("[ ", 13), 50, e[2] + _tw("[  ]", 13), 2), Color(acc, a))
		else:
			_aba(e, Vector2(e[1], 38), 13, Color(mudo, a))

	# ficha
	if not it.is_empty():
		var larg := minf(540.0, w * 0.45)
		var y := 110.0
		_t(_fit("> " + str(inf["linha"]).to_upper(), 12, larg), Vector2(48, y), 12, Color(acc, a), true)
		var tit := str(inf["titulo"]).to_upper()
		var th := _alto(tit, larg, 52, 2, true)
		_multi(tit, Vector2(48, y + 58), larg, 52, 2, Color(txt, a), true)
		y += 22 + th
		var res := str(inf["resumo"])
		if res != "":
			_multi(res, Vector2(48, y + 16), larg, 15, 3, Color(Color("b4c7ce"), a))
			y += _alto(res, larg, 15, 3) + 18
		var b := Rect2(48, y + 4, 150, 46)
		_chanfro(b, 12, Color(acc, a))
		_t("▶ " + str(inf["botao"]).to_upper(), Vector2(b.position.x, b.position.y + 30), 16, Color(Color("031015"), a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(212, y + 4, 150, 46)
		_chanfro(b2, 12, Color(acc, 0.06 * a), Color(acc, 0.5 * a), 1.0)
		_t("Y  OPÇÕES", Vector2(b2.position.x, b2.position.y + 30), 14, Color(Color("cfeff6"), a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)

	# 11/dez: painel de varredura à direita (o lado vazio virou o "scanner" do item em foco)
	if not it.is_empty():
		_holo_scanner(Rect2(w - 448, 92, 400, 300), it, acc, txt, mudo, bg, a)

	# fileira de capas
	var itens := _itens()
	var cur: int = m._cur_item()
	var base := h - 30.0
	_t("%s   %02d / %02d" % [_cat_nome().to_upper(), cur + 1, itens.size()], Vector2(48, base - 226), 12, Color(mudo, a))
	_t("%02d / %02d" % [cur + 1, itens.size()], Vector2(48 + _tw(_cat_nome().to_upper() + "   ", 12), base - 226), 12, Color(acc, a))
	var passo := 150.0
	var vis := int((w - 96) / passo)
	var ini_f := _janela(itens.size(), vis, 2)
	var foco := Rect2()
	for j in itens.size():
		var x := 48.0 + (float(j) - ini_f) * passo
		if x < 20.0 or x > w - 140.0:
			continue
		var sel: float = clampf(1.0 - absf(float(j) - m.item_smooth), 0.0, 1.0)
		var cw := lerpf(132.0, 160.0, sel)
		var ch := lerpf(176.0, 206.0, sel)
		var r := Rect2(x + 66 - cw / 2.0, base - ch, cw, ch)
		var ia := a * (0.75 + 0.25 * sel)
		_capa(itens[j], r, ia)
		if _miniatura(itens[j]) != null:   # a caixa gerada já traz o nome; só a capa de verdade ganha legenda
			_sumir_baixo(Rect2(r.position.x, r.end.y - 50, r.size.x, 50), Color(0, 0, 0, 0.8 * ia))
			_t(_fit(_titulo(itens[j]).to_upper(), 13, r.size.x - 20, true), Vector2(r.position.x + 10, r.end.y - 12), 13, Color(txt, ia), true)
		if j == cur:
			foco = r
	if foco.size.x > 0:
		_sel_rect(foco)
		_borda(foco, Color(acc, a), 2.0)
		var f := foco.grow(7)
		var bc := Color(Color("a5f3fc"), a)
		for cx in [0, 1]:
			for cy in [0, 1]:
				var p := Vector2(f.position.x + cx * f.size.x, f.position.y + cy * f.size.y)
				var dx := 16.0 if cx == 0 else -16.0
				var dy := 16.0 if cy == 0 else -16.0
				m.draw_polyline(PackedVector2Array([p + Vector2(0, dy), p, p + Vector2(dx, 0)]), bc, 2.0)
	_dicas(w - 48, h - 8, 11, Color(mudo, 1.0), Color(acc, 1.0), a, true)


func _holo_scanner(r: Rect2, it: Dictionary, acc: Color, txt: Color, mudo: Color, bg: Color, a: float) -> void:
	# moldura chanfrada translúcida, anel girando com a capa no meio e os dados do item em barras
	var t := 0.0 if m.modo_leve else Time.get_ticks_msec() / 1000.0
	_chanfro(r, 18, Color(bg, 0.72 * a), Color(acc, 0.45 * a), 1.0)
	_t("SCAN // " + ("JOGO" if str(it.get("kind", "")) == "game" else "ITEM"), r.position + Vector2(20, 28), 11, Color(acc, a), true)
	var pisca := 0.5 + 0.5 * sin(t * 4.0)
	m.draw_circle(Vector2(r.end.x - 26, r.position.y + 24), 4, Color(acc, (0.4 + 0.6 * pisca) * a))
	# anel
	var c := Vector2(r.position.x + 92, r.position.y + 128)
	var rad := 64.0
	m.draw_arc(c, rad + 10, 0, TAU, 64, Color(acc, 0.15 * a), 1.0, true)
	for k in 3:
		var ang := t * (0.8 + k * 0.35) + k * 2.1
		m.draw_arc(c, rad + 4 + k * 4, ang, ang + 1.1, 24, Color(acc, (0.7 - k * 0.18) * a), 2.0, true)
	for k in 24:
		var ang := k * TAU / 24.0
		var d := Vector2(cos(ang), sin(ang))
		m.draw_line(c + d * (rad + 14), c + d * (rad + (20 if k % 6 == 0 else 17)), Color(acc, 0.4 * a), 1.0)
	var cap := Rect2(c - Vector2(rad * 0.62, rad * 0.82), Vector2(rad * 1.24, rad * 1.64))
	_capa(it, cap, a)
	_borda(cap, Color(acc, 0.6 * a), 1.0)
	# linha de varredura passando pela capa
	var ys := cap.position.y + fposmod(t * 50.0, cap.size.y)
	m.draw_rect(Rect2(cap.position.x, ys, cap.size.x, 2), Color(Color("a5f3fc"), 0.55 * a))
	# dados
	var linhas: Array = []
	if str(it.get("kind", "")) == "game":
		var g: Dictionary = it.get("game", {})
		var pt: Dictionary = m.playtime.get(str(g.get("id", "")), {})
		var seg := int(pt.get("seconds", 0))
		var sistema := str(it.get("sub", "")).split("  ·  ")[0]
		linhas = [["SISTEMA", sistema, 1.0],
			["TEMPO JOGADO", m._fmt_time(seg) if seg > 0 else "—", clampf(seg / 36000.0, 0.04, 1.0)],
			["ÚLTIMA SESSÃO", m._fmt_when(int(pt.get("last", 0))) if pt.has("last") else "nunca", 1.0 if pt.has("last") else 0.04],
			["FAVORITO", "sim" if bool(it.get("fav", false)) else "não", 1.0 if bool(it.get("fav", false)) else 0.04]]
	else:
		linhas = [["SEÇÃO", _cat_nome(), 1.0], ["TIPO", "captura" if str(it.get("kind", "")) == "shot" else "ação", 1.0]]
	var x0 := r.position.x + 186
	var lw := r.end.x - 20 - x0
	var y := r.position.y + 66
	for l in linhas:
		_t(str(l[0]), Vector2(x0, y), 10, Color(mudo, a), true)
		_t(_fit(str(l[1]), 13, lw), Vector2(x0, y + 18), 13, Color(txt, a), true)
		m.draw_rect(Rect2(x0, y + 26, lw, 2), Color(acc, 0.15 * a))
		m.draw_rect(Rect2(x0, y + 26, lw * float(l[2]), 2), Color(acc, 0.8 * a))
		y += 50
	_t("ID " + str(hash(_titulo(it)) % 100000).pad_zeros(5), Vector2(r.position.x + 20, r.end.y - 18), 10, Color(mudo, a))


# ---------------------------------------------------------------- 4. MOSAICO: painel modular

func _mosaico(w: float, h: float, a: float) -> void:
	var bg := Color("0b0c0f")
	var bloco := Color("15171b")
	var txt := Color("f1f3f5")
	var mudo := Color("9aa0a8")
	var acc: Color = m.accent
	_fundo(bg, a)
	# cabeçalho
	m.marca.logo_horizontal(40, 46, 22, acc, acc.lightened(0.35), txt, a)
	var hr := _hora()
	var av := Rect2(w - 80, 26, 40, 40)
	_r(av, Color(acc, a), 12)
	_t(_quem().substr(0, 1).to_upper(), Vector2(av.position.x, 52), 16, Color(bg, a), true, 40, HORIZONTAL_ALIGNMENT_CENTER)
	_t(hr, Vector2(av.position.x - 16 - _tw(hr, 14), 51), 14, Color(mudo, a))
	var xp := _pads_hud(av.position.x - 32 - _tw(hr, 14), 46, 13, mudo, acc, a)
	var xa := 266.0
	var abas_m := _abas(xa, xp - 90 - xa, 14, 34, false)
	for e in abas_m:
		var on: bool = e[0] == m.cat and m.painel_sel < 0
		if on:
			_r(Rect2(e[1] - 16, 26, e[2] + 32, 40), Color(Color("1b1d22"), a), 10)
		_aba(e, Vector2(e[1], 51), 14, Color(txt if on else mudo, a), on)
	_ombros(abas_m, 46, 12, Color(1, 1, 1, 0.08), mudo, a, 22)
	# grade 4 x 3
	var gx := 40.0
	var gy := 88.0
	var gw := w - 80.0
	var gh := h - gy - 28.0
	var gap := 16.0
	var cw := (gw - gap * 3) / 4.0
	var rh := (gh - gap * 2) / 3.0
	var cel := func(c0: int, r0: int, nc: int, nr: int) -> Rect2:
		return Rect2(gx + c0 * (cw + gap), gy + r0 * (rh + gap), cw * nc + gap * (nc - 1), rh * nr + gap * (nr - 1))
	var inf := _info()
	var it: Dictionary = inf["it"]
	# 11/dez: foco no painel da direita (Continuar, SkyNetwork, Sistema): ◀ ou L1 voltam à biblioteca
	var foco_b := ""
	var foco_it: Dictionary = {}
	if m.painel_sel >= 0:
		var pi: Array = m._painel_itens()
		if m.painel_sel < pi.size():
			foco_b = str(pi[m.painel_sel][0])
			foco_it = pi[m.painel_sel][1]
	# destaque
	var hero: Rect2 = cel.call(0, 0, 3, 2)
	var cor := _cor_item(it) if not it.is_empty() else acc
	m._grad(hero, Color(cor.darkened(0.2), a), Color(cor.darkened(0.8), a), true)
	_arte(hero, a)
	if str(it.get("kind", "")) == "shot":   # captura: a foto inteira à vista, só uma sombra embaixo do texto
		_sumir_baixo(Rect2(hero.position.x, hero.end.y - 200, hero.size.x, 200), Color(bg, 0.9 * a))
	else:
		m._grad(Rect2(hero.position, Vector2(hero.size.x * 0.75, hero.size.y)), Color(bg, a), Color(bg, 0.0), true)
	_r(hero, Color(0, 0, 0, 0), 4, Color(acc, a), 3)
	if not it.is_empty():
		var larg := minf(hero.size.x * 0.6, 520.0)
		var res := str(inf["resumo"])
		var rh2 := _alto(res, larg, 15, 2)
		var tit := str(inf["titulo"])
		var th := _alto(tit, larg, 46, 2, true)
		var y := hero.end.y - 32 - 46
		var b := Rect2(hero.position.x + 32, y, 120, 46)
		_r(b, Color(acc, a), 14)
		_t(str(inf["botao"]), Vector2(b.position.x, y + 30), 16, Color(bg, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(b.end.x + 10, y, 120, 46)
		_r(b2, Color(1, 1, 1, 0.1 * a), 14)
		_t("Y  " + ("Forçar" if m._forcar_no_y() else "Opções"), Vector2(b2.position.x, y + 30), 15, Color(txt, a), false, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		y -= 16 + rh2
		if res != "":
			_multi(res, Vector2(hero.position.x + 32, y + 15), larg, 15, 2, Color(Color("d0d4d9"), a))
		y -= 12 + th
		_multi(tit, Vector2(hero.position.x + 32, y + 42), larg, 46, 2, Color(txt, a), true)
		var linha_f := str(inf["linha"]) if foco_b == "" or foco_b == "continuar" else ("SkyNetwork" if foco_b == "net" else "Sistema")
		_t(_fit("EM FOCO · " + linha_f.to_upper(), 13, larg), Vector2(hero.position.x + 32, y - 10), 13, Color(acc, a), true)
	# continuar (recentes)
	var rc: Rect2 = cel.call(3, 0, 1, 1)
	_r(rc, Color(bloco, a), 22)
	if foco_b == "continuar":
		_r(rc.grow(2), Color(0, 0, 0, 0), 22, Color(acc, a), 3)
	_t("CONTINUAR", rc.position + Vector2(20, 30), 12, Color(mudo, a))
	var rec := _cat_por_id("recentes")
	if rec.is_empty() or rec["items"].is_empty():
		_t("Nenhum jogo recente", rc.position + Vector2(20, 64), 15, Color(mudo, a))
	else:
		var ri: Dictionary = rec["items"][0]
		var cr := Rect2(rc.position + Vector2(20, 48), Vector2(52, 52))
		_capa(ri, cr, a)
		_t(_fit(_titulo(ri), 16, rc.size.x - 108, true), rc.position + Vector2(84, 70), 16, Color(txt, a), true)
		_t(_fit(str(ri.get("sub", "")), 12, rc.size.x - 108), rc.position + Vector2(84, 90), 12, Color(mudo, a))
	# SkyNetwork
	var nc: Rect2 = cel.call(3, 1, 1, 1)
	_r(nc, Color(bloco, a), 22)
	_t("SKYNETWORK", nc.position + Vector2(20, 30), 12, Color(mudo, a))
	var net := _cat_por_id("skynetwork")
	if not net.is_empty():
		var ny := nc.position.y + 52
		for ni in net["items"].slice(0, 3):
			if ny + 30 > nc.end.y:
				break
			if foco_b == "net" and ni == foco_it:
				_r(Rect2(nc.position.x + 10, ny - 5, nc.size.x - 20, 40), Color(acc, 0.16 * a), 12, Color(acc, a), 2)
			var ic := Rect2(nc.position.x + 20, ny, 30, 30)
			_r(ic, Color(_cor_item(ni).darkened(0.3), a), 10)
			if str(ni.get("glyph", "")) != "":
				m._icon(str(ni["glyph"]), ic.get_center(), 16, Color(1, 1, 1, a))
			_t(_fit(_titulo(ni), 14, nc.size.x - 80), Vector2(nc.position.x + 60, ny + 20), 14, Color(txt, a))
			ny += 40
	# categoria atual (bloco de destaque)
	var kc: Rect2 = cel.call(0, 2, 1, 1)
	_r(kc, Color(acc, a), 22)
	_t("CATEGORIA", kc.position + Vector2(20, 30), 12, Color(bg, a), true)
	_multi(_cat_nome(), kc.position + Vector2(20, 62), kc.size.x - 40, 24, 2, Color(bg, a), true)
	_t("%d itens" % _itens().size(), Vector2(kc.position.x + 20, kc.end.y - 40), 13, Color(bg, a))
	var on_n: Array = m._ombro_nomes()
	_t("%s %s categorias  ·  ▶ painel" % on_n, Vector2(kc.position.x + 20, kc.end.y - 20), 13, Color(bg, a), true)
	# biblioteca (fileira da categoria)
	var lc: Rect2 = cel.call(1, 2, 2, 1)
	_r(lc, Color(bloco, a), 22)
	_t("BIBLIOTECA", lc.position + Vector2(20, 30), 12, Color(mudo, a))
	var itens := _itens()
	var cur: int = m._cur_item()
	var ch := lc.size.y - 64
	var cwid := ch * 0.75
	var passo := cwid + 12
	var vis := maxi(1, int((lc.size.x - 40) / passo))
	var ini := _janela(itens.size(), vis, 1)
	for j in itens.size():
		var x := lc.position.x + 20 + (float(j) - ini) * passo
		if x < lc.position.x + 10 or x + cwid > lc.end.x - 10:
			continue
		var r := Rect2(x, lc.position.y + 44, cwid, ch)
		_capa(itens[j], r, a * (1.0 if j == cur else 0.7))
		if j == cur:
			_r(r.grow(3), Color(0, 0, 0, 0), 6, Color(acc, a if foco_b == "" else 0.3 * a), 3)
			if foco_b == "":
				_sel_rect(r)
	# sistema
	var sc: Rect2 = cel.call(3, 2, 1, 1)
	_r(sc, Color(bloco, a), 22)
	if foco_b == "sistema":
		_r(sc.grow(2), Color(0, 0, 0, 0), 22, Color(acc, a), 3)
	_t("SISTEMA", sc.position + Vector2(20, 30), 12, Color(mudo, a))
	m._icon("gear", sc.position + Vector2(sc.size.x - 30, 25), 18, Color(mudo, a))
	# 11/dez: ícones no lugar dos rótulos: HD do SKYROMS, temperatura e os dois controles (aceso = ligado)
	var sy := sc.position.y + 66
	var ix := sc.position.x + 34
	m._icon("drive", Vector2(ix, sy - 5), 26, Color(acc if m.skyroms_present else mudo, a))
	_t("conectado" if m.skyroms_present else "sem HD de jogos", Vector2(ix + 26, sy), 14, Color(txt if m.skyroms_present else mudo, a), m.skyroms_present)
	sy += 34
	var tc: int = m.temp_c
	var quente := tc >= 85
	m._icon("thermo", Vector2(ix, sy - 5), 26, Color(Color("ff8a4a") if quente else (acc if tc >= 0 else mudo), a))
	_t(("%d °C" % tc) if tc >= 0 else "sem sensor", Vector2(ix + 26, sy), 14, Color(Color("ff8a4a") if quente else (txt if tc >= 0 else mudo), a), tc >= 0)
	sy += 34
	if sy < sc.end.y - 6:
		var px := ix
		for k in 2:
			var on: bool = k < m.pads
			m._icon("pad", Vector2(px, sy - 5), 30, Color(acc, a) if on else Color(mudo, 0.35 * a))
			px += 26
			if on and k < m.pad_bats.size():
				var txt_b := "%d%%" % int(m.pad_bats[k][0])
				var cor_b := acc if bool(m.pad_bats[k][1]) else (Color("ff8a4a") if int(m.pad_bats[k][0]) <= 15 else txt)
				_t(txt_b, Vector2(px, sy), 13, Color(cor_b, a), true)   # destaque: carregando; laranja: acabando
				px += _tw(txt_b, 13, true)
			px += 22


func _cat_por_id(id: String) -> Dictionary:
	for c in _cats():
		if str(c.get("id", "")) == id:
			return c
	return {}


# ---------------------------------------------------------------- 5. NÉVOA: claro e suave

func _nevoa(w: float, h: float, a: float) -> void:
	var bg := Color("eef1f5")
	var tinta := Color("10151c")
	var mudo := Color("5b6573")
	var acc: Color = m.accent
	_fundo(bg, a)
	m._grad(Rect2(0, 0, w, 380), Color(Color("d9e3ec"), a), Color(bg, a), false)
	var inf := _info()
	var it: Dictionary = inf["it"]
	var ar := Rect2(w * 0.42, 0, w * 0.58, 400)
	var s := _arte(ar, a, 0.9)
	if not it.is_empty() and s < 1.0:
		var c := _cor_item(it).lightened(0.35)
		m._grad(ar, Color(c, 0.0), Color(c, 0.45 * (1.0 - s) * a), true)
	_sumir_esq(Rect2(ar.position.x, 0, 280, ar.size.y), Color(bg, a))
	_sumir_baixo(Rect2(ar.position.x, ar.end.y - 160, ar.size.x, 160), Color(bg, a))
	# cabeçalho
	m.marca.logo_horizontal(56, 56, 26, m.Marca.INDIGO, m.Marca.INDIGO, tinta, a)   # Névoa: a marca na cor-mãe
	var av := Vector2(w - 76, 56)
	m.draw_circle(av, 21, Color(0, 0, 0, 0.06 * a))
	m.draw_circle(av, 20, Color(1, 1, 1, a))
	_t(_quem().substr(0, 1).to_upper(), av + Vector2(-20, 6), 15, Color(tinta, a), true, 40, HORIZONTAL_ALIGNMENT_CENTER)
	var hr := _hora()
	_t(hr, Vector2(av.x - 36 - _tw(hr, 14), 61), 14, Color(mudo, a))
	var pl := _pads_larg(13)
	_pads_hud(av.x - 52 - _tw(hr, 14), 56, 13, mudo, tinta, a)
	var larg_nav := minf(w - 660 - pl * 2.0, 720.0)
	var abas := _abas(0, larg_nav - 40, 14, 36, false)
	if not abas.is_empty():
		var fim: float = abas[-1][1] + abas[-1][2]
		var x0 := (w - fim - 40) / 2.0
		_r(Rect2(x0, 32, fim + 40, 48), Color(1, 1, 1, 0.75 * a), 24)
		for e in abas:
			var on: bool = e[0] == m.cat
			var ex: float = x0 + 20 + e[1]
			if on:
				_r(Rect2(ex - 16, 37, e[2] + 32, 38), Color(tinta, a), 19)
			_aba(e, Vector2(ex, 61), 14, Color(Color.WHITE if on else mudo, a), on)
		var abas_n: Array = abas.map(func(e): return [e[0], x0 + 20 + e[1], e[2]])
		_ombros(abas_n, 56, 12, Color(1, 1, 1, 0.75), tinta, a, 30)
	# ficha
	if not it.is_empty():
		var larg := minf(560.0, w * 0.45)
		var y := 140.0
		_t(_fit(str(inf["linha"]), 13, larg, true), Vector2(56, y), 13, Color(acc, a), true)
		var tit := str(inf["titulo"])
		var th := _alto(tit, larg, 50, 2, true)
		_multi(tit, Vector2(56, y + 52), larg, 50, 2, Color(tinta, a), true)
		y += 22 + th
		var res := str(inf["resumo"])
		if res != "":
			_multi(res, Vector2(56, y + 16), larg, 16, 2, Color(Color("4a5462"), a))
			y += _alto(res, larg, 16, 2) + 18
		var b := Rect2(56, y, 120, 48)
		_r(b, Color(tinta, a), 16)
		_t(str(inf["botao"]), Vector2(b.position.x, y + 31), 15, Color(1, 1, 1, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(186, y, 120, 48)
		_r(b2, Color(1, 1, 1, a), 16)
		_t("Y  " + ("Forçar" if m._forcar_no_y() else "Opções"), Vector2(b2.position.x, y + 31), 15, Color(tinta, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# prateleira
	var itens := _itens()
	var cur: int = m._cur_item()
	var base := h - 46.0
	var passo := 172.0
	var vis := int((w - 112) / passo)
	var ini := _janela(itens.size(), vis, 1)
	for j in itens.size():
		var x := 56.0 + (float(j) - ini) * passo
		if x < 20.0 or x > w - 190.0:
			continue
		var sel: float = clampf(1.0 - absf(float(j) - m.item_smooth), 0.0, 1.0)
		var cw := lerpf(150.0, 180.0, sel)
		var ch := lerpf(200.0, 240.0, sel)
		var r := Rect2(x + 75 - cw / 2.0, base - ch, cw, ch)
		_r(Rect2(r.position + Vector2(0, 10), r.size), Color(0, 0, 0, (0.05 + 0.08 * sel) * a), 8)
		_capa(itens[j], r, a, Color(_cor_item(itens[j]).lightened(0.15)))
		if j == cur:
			_r(r.grow(4), Color(0, 0, 0, 0), 6, Color(1, 1, 1, a), 4)
			_sel_rect(r)
		var rot := _fit(_titulo(itens[j]), 13, cw, j == cur)
		_t(rot, Vector2(r.position.x, h - 18), 13, Color(tinta if j == cur else mudo, a), j == cur, cw, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- 6. TERMINAL: retrô CRT

func _terminal(w: float, h: float, a: float) -> void:
	var bg := Color("020703")
	var verde: Color = m.accent
	var claro := verde.lightened(0.55)
	var escuro := verde.darkened(0.45)
	_fundo(bg, a)
	m._glow(Vector2(w / 2.0, h / 2.0), w * 0.6, Color(verde.darkened(0.7), 0.6 * a))
	var topo := "SKYSTATION OS 2.0 :: /home/" + _quem().to_lower()
	_t(topo, Vector2(40, 46), 20, Color(claro, a), true)
	var dir := "[SKYROMS: %s]  %s" % ["OK" if m.skyroms_present else "--", _hora()]
	_t(dir, Vector2(w - 40 - _tw(dir, 20, true), 46), 20, Color(claro, a), true)
	_pads_hud(w - 60 - _tw(dir, 20, true), 39, 14, claro, claro, a)
	m.draw_dashed_line(Vector2(40, 64), Vector2(w - 40, 64), Color(verde, 0.4 * a), 1.0, 4.0)
	# painel da lista
	var lp := Rect2(40, 92, 400, h - 160)
	_borda(lp, Color(verde, 0.5 * a), 1.0)
	var nome_cat := "< %s (%d) >" % [_cat_nome().to_upper(), _itens().size()]
	_t(nome_cat, lp.position + Vector2(20, 32), 18, Color(claro, a), true)
	var itens := _itens()
	var cur: int = m._cur_item()
	var passo := 26.0
	var vis := int((lp.size.y - 100) / passo)
	var ini := _janela(itens.size(), vis, 3)
	for j in itens.size():
		var y := lp.position.y + 66 + (float(j) - ini) * passo
		if y < lp.position.y + 48 or y > lp.end.y - 44:
			continue
		var it: Dictionary = itens[j]
		var nome := _titulo(it).to_lower().replace(" ", "_")
		var sist := ""
		if str(it.get("kind", "")) == "game":
			sist = str(m._rotulo_jogo(it["game"])).to_upper()
		if j == cur:
			_r(Rect2(lp.position.x + 14, y - 18, lp.size.x - 28, 24), Color(verde, a))
			_t(">", Vector2(lp.position.x + 20, y), 15, Color(bg, a), true)
		var c := bg if j == cur else escuro.lightened(0.2)
		_t("%02d" % (j + 1), Vector2(lp.position.x + 38, y), 15, Color(c, a), j == cur)
		_t(_fit(nome, 15, 240, j == cur), Vector2(lp.position.x + 72, y), 15, Color(c, a), j == cur)
		if sist != "":
			_t(_fit(sist, 13, 70), Vector2(lp.end.x - 22 - _tw(_fit(sist, 13, 70), 13), y), 13, Color(c, a))
	_t("< > categoria   A executar   B voltar", lp.position + Vector2(20, lp.size.y - 18), 14, Color(claro, a))
	# painel da ficha
	var fp := Rect2(472, 92, w - 512, h - 160)
	_borda(fp, Color(verde, 0.5 * a), 1.0)
	var inf := _info()
	var it2: Dictionary = inf["it"]
	var art := Rect2(fp.position + Vector2(26, 22), Vector2(fp.size.x - 52, 200))
	m.draw_rect(art, Color(Color("03140a"), a))
	var s := _arte(art, a, 0.75, Color(0.55, 1.0, 0.65))
	if s < 1.0:
		var k := (1.0 - s) * a
		var pts := PackedVector2Array()
		for i in 8:
			var px := art.position.x + art.size.x * i / 7.0
			pts.append(Vector2(px, art.end.y - 20 - abs(sin(i * 1.7 + 0.4)) * 120))
		m.draw_polyline(pts, Color(verde, k), 2.0)
		m.draw_arc(art.position + Vector2(art.size.x * 0.72, 70), 44, 0, TAU, 40, Color(verde, k), 2.0)
	var ly := art.position.y
	while ly < art.end.y:
		m.draw_rect(Rect2(art.position.x, ly, art.size.x, 1), Color(0, 0, 0, 0.25 * a))
		ly += 3.0
	_borda(art, Color(verde, 0.3 * a), 1.0)
	if not it2.is_empty():
		var larg := fp.size.x - 52
		var y := art.end.y + 60
		var cursor := "_" if fmod(m.t, 1.0) < 0.55 else " "
		_t(_fit(str(inf["titulo"]).to_upper(), 46, larg - 30, true) + cursor, Vector2(fp.position.x + 26, y), 46, Color(claro, a), true)
		y += 30
		_t(_fit(str(inf["linha"]).to_lower(), 13, larg), Vector2(fp.position.x + 26, y), 13, Color(verde.lightened(0.3), a))
		y += 14
		var res := str(inf["resumo"])
		if res != "":
			_multi(res, Vector2(fp.position.x + 26, y + 18), larg, 14, 3, Color(verde.lightened(0.15), a))
		var by := fp.end.y - 70
		var b := Rect2(fp.position.x + 26, by, 170, 44)
		_r(b, Color(verde, a))
		_t("[ " + str(inf["botao"]).to_upper() + " ]", Vector2(b.position.x, by + 28), 15, Color(bg, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(b.end.x + 14, by, 170, 44)
		_borda(b2, Color(verde, a), 1.0)
		_t("[ Y  OPÇÕES ]", Vector2(b2.position.x, by + 28), 15, Color(verde, a), false, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_sel_rect(art)
	# linhas de varredura por cima de tudo
	if not m.modo_leve:
		var vy := 0.0
		while vy < h:
			m.draw_rect(Rect2(0, vy, w, 1), Color(0, 0, 0, 0.16 * a))
			vy += 4.0


# ---------------------------------------------------------------- 8. NEON: arcade 3D

func _neon(w: float, h: float, a: float) -> void:
	var bg := Color("0a0418")
	var rosa: Color = m.accent
	var ciano := Color("7cf3ff")
	var txt := Color("f6eefe")
	var mudo := Color("b9a5d6")
	_fundo(bg, a)
	m._grad(Rect2(0, 0, w, h * 0.55), Color(bg, a), Color(Color("1a0633"), a), false)
	m._grad(Rect2(0, h * 0.55, w, h * 0.45), Color(Color("1a0633"), a), Color(bg, a), false)
	# chão quadriculado em perspectiva (anda devagar na sua direção)
	var hz := 380.0
	var fuga := Vector2(w / 2.0, hz - 140)
	var gcol := Color(rosa, 0.45 * a)
	var desl := 0.0 if m.modo_leve else fmod(m.t * 0.35, 1.0)
	for i in 14:
		var z := (float(i) + desl) / 14.0
		var y := hz + (h - hz) * z * z
		m.draw_line(Vector2(0, y), Vector2(w, y), Color(gcol, gcol.a * clampf(z * 3.0, 0.0, 1.0)), 1.5)
	for i in range(-12, 13):
		var xb := w / 2.0 + i * 120.0
		var dirv := (Vector2(xb, h) - fuga).normalized()
		var p0 := fuga + dirv * ((hz - fuga.y) / maxf(dirv.y, 0.01))
		m.draw_line(p0, Vector2(xb, h), gcol, 1.5)
	m.draw_rect(Rect2(0, hz - 1, w, 2), Color(rosa, a))
	m._glow(Vector2(w / 2.0, hz), w * 0.45, Color(rosa, 0.18 * a))
	# cabeçalho
	m.marca.logo_horizontal(48, 42, 21, rosa, ciano, ciano, a)
	var dir := "P1 · %s · %s" % [_quem().to_upper(), _hora()]
	_t(dir, Vector2(w - 48 - _tw(dir, 14), 49), 14, Color(mudo, a))
	var xp := _pads_hud(w - 64 - _tw(dir, 14), 44, 12, mudo, ciano, a)
	var xa := 260.0
	var abas_ne := _abas(xa, xp - xa - 100, 14, 26, true)
	_ombros(abas_ne, 44, 11, Color(ciano, 0.16), ciano, a, 16)
	for e in abas_ne:
		var on: bool = e[0] == m.cat
		if on:
			_aba(e, Vector2(e[1], 51), 14, Color(rosa, 0.45 * a), true)
		_aba(e, Vector2(e[1], 49), 14, Color(rosa if on else mudo, a), on)
	# ficha centralizada
	var inf := _info()
	var it: Dictionary = inf["it"]
	if not it.is_empty():
		_t(_fit(str(inf["linha"]).to_upper(), 13, w - 200), Vector2(0, 112), 13, Color(ciano, a), false, w, HORIZONTAL_ALIGNMENT_CENTER)
		var tit := _fit(str(inf["titulo"]).to_upper(), 60, w - 160, true)
		_t(tit, Vector2(-3, 178), 60, Color(rosa, 0.55 * a), true, w, HORIZONTAL_ALIGNMENT_CENTER)
		_t(tit, Vector2(3, 176), 60, Color(rosa, 0.35 * a), true, w, HORIZONTAL_ALIGNMENT_CENTER)
		_t(tit, Vector2(0, 176), 60, Color(Color.WHITE, a), true, w, HORIZONTAL_ALIGNMENT_CENTER)
		var res := str(inf["resumo"])
		if res != "":
			var lr := minf(680.0, w - 200)
			_multi(res, Vector2((w - lr) / 2.0, 214), lr, 16, 2, Color(Color("d9cbee"), a), false, HORIZONTAL_ALIGNMENT_CENTER)
	# carrossel 3D
	var itens := _itens()
	var cur: int = m._cur_item()
	var cy := 470.0
	var ordem: Array = []
	for j in itens.size():
		var off: float = float(j) - m.item_smooth
		if absf(off) > 3.6:
			continue
		ordem.append([absf(off), j, off])
	ordem.sort_custom(func(x, y): return x[0] > y[0])
	for e in ordem:
		var j: int = e[1]
		var off: float = e[2]
		var ao := absf(off)
		var sx := signf(off) * (minf(ao, 1.0) * 175.0 + maxf(ao - 1.0, 0.0) * 138.0)
		var sel: float = clampf(1.0 - ao, 0.0, 1.0)
		var cw := lerpf(128.0, 186.0, sel) * (1.0 - maxf(ao - 1.0, 0.0) * 0.12)
		var ch := cw * 1.36
		var cx := w / 2.0 + sx
		var inclina := clampf(off, -1.5, 1.5) * 0.12   # o lado de dentro fica mais alto (perspectiva)
		var hl := ch * (1.0 - maxf(inclina, 0.0))
		var hr := ch * (1.0 + minf(inclina, 0.0))
		var pts := PackedVector2Array([Vector2(cx - cw / 2, cy - hl / 2), Vector2(cx + cw / 2, cy - hr / 2),
			Vector2(cx + cw / 2, cy + hr / 2), Vector2(cx - cw / 2, cy + hl / 2)])
		var ia := a * clampf(1.0 - ao * 0.28, 0.2, 1.0)
		if j == cur:
			m._glow(Vector2(cx, cy), cw * 1.1, Color(rosa, 0.4 * a))
		var tex := _miniatura(itens[j])
		if tex != null:
			var uv := _uv_cobrir(tex, cw / ch)
			_tex_poli(tex, pts, PackedVector2Array([uv.position, uv.position + Vector2(uv.size.x, 0), uv.end,
				uv.position + Vector2(0, uv.size.y)]), Color(1, 1, 1, ia))
		else:
			m.draw_colored_polygon(pts, Color(_cor_item(itens[j]).darkened(0.5), ia))
			var g := str(itens[j].get("glyph", ""))
			if g != "":
				m._icon(g, Vector2(cx, cy - 10), cw * 0.4, Color(1, 1, 1, 0.9 * ia))
			_multi(_titulo(itens[j]).to_upper(), Vector2(cx - cw / 2 + 8, cy + ch * 0.28), cw - 16, 13, 2, Color(txt, ia), true, HORIZONTAL_ALIGNMENT_CENTER)
		var borda := pts.duplicate()
		borda.append(pts[0])
		if j == cur:
			m.draw_polyline(borda, Color(rosa, a), 2.5, true)
			_sel_rect(Rect2(cx - cw / 2, cy - ch / 2, cw, ch))
		else:
			m.draw_polyline(borda, Color(ciano, 0.45 * ia), 1.0, true)
	# botões
	if not it.is_empty():
		var by := h - 84.0
		var b := Rect2(w / 2.0 - 150, by, 140, 50)
		_r(b, Color(rosa, a), 6)
		_t(str(inf["botao"]).to_upper(), Vector2(b.position.x, by + 32), 17, Color(bg, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(w / 2.0 + 10, by, 140, 50)
		_r(b2, Color(bg, 0.6 * a), 6, Color(ciano, a), 2)
		_t("Y  OPÇÕES", Vector2(b2.position.x, by + 32), 15, Color(ciano, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
