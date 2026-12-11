extends RefCounted
## Design 2.0 (dez/2026): os estilos da tela inicial. Cada estilo desenha o fundo, o cabeçalho, a
## navegação entre categorias, os itens e a ficha do item em foco. Os dados (categorias, itens, arte,
## ficha) continuam no main.gd; aqui fica só o desenho. "ps3" não passa por aqui: é a XMB original
## do main.gd, guardada como tema clássico.

# 11/dez: Névoa é o padrão recomendado (vem primeiro e é a sugestão do assistente de primeiro acesso)
const LISTA := ["nevoa", "linha", "holo", "orbita", "mosaico", "terminal", "poster", "neon", "ps3"]
const PADRAO := "nevoa"
const NOMES := {
	"linha": "Linha", "holo": "Holo", "orbita": "Órbita", "mosaico": "Mosaico", "nevoa": "Névoa",
	"terminal": "Terminal", "poster": "Pôster", "neon": "Neon", "ps3": "Clássico (PS3)",
}
const DESCR := {
	"linha": "Cinema editorial: arte em tela cheia, lista numerada e título gigante",
	"holo": "HUD tático: grade técnica, cantos chanfrados e fileira de capas",
	"orbita": "Os jogos giram num anel; ficha grande ao lado",
	"mosaico": "Painel em blocos: destaque, recentes, SkyNetwork e sistema",
	"nevoa": "Tema claro e suave, capas grandes e arredondadas",
	"terminal": "Retrô de monitor antigo, verde fósforo",
	"poster": "Brutalista: blocos de borda grossa, vermelho e amarelo",
	"neon": "Arcade anos 80: chão quadriculado e carrossel 3D",
	"ps3": "A interface original, com as ondas e as cores do Tema",
}
# cor de destaque própria de cada estilo (a "Cor de destaque" das Configurações pode trocar)
const DESTAQUE := {
	"linha": Color("ffb020"), "holo": Color("22d3ee"), "orbita": Color("22d3ee"), "mosaico": Color("c6f432"),
	"nevoa": Color("0e7490"), "terminal": Color("4ade80"), "poster": Color("e8361f"), "neon": Color("ff4fd8"),
}
# estilos em que os itens ficam numa fileira: ◀ ▶ andam nos itens e L1/R1 trocam de categoria (11/dez)
const FILEIRA := ["holo", "mosaico", "nevoa", "poster", "neon"]
const DIAS := ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]
const MESES := ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]

var m   # o Control do main.gd (sem tipo: os ajudantes dele são chamados pelo nome)


func _init(menu) -> void:
	m = menu


func desenhar(estilo: String, w: float, h: float, a: float) -> void:
	match estilo:
		"holo":
			_holo(w, h, a)
		"orbita":
			_orbita(w, h, a)
		"mosaico":
			_mosaico(w, h, a)
		"nevoa":
			_nevoa(w, h, a)
		"terminal":
			_terminal(w, h, a)
		"poster":
			_poster(w, h, a)
		"neon":
			_neon(w, h, a)
		_:
			_linha(w, h, a)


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
	if tex != null:
		_cobrir(tex, r, Color(1, 1, 1, a))
		return
	if k == "game":
		m._capa_gerada(r, _titulo(it), m._rotulo_jogo(it.get("game", {})), _cor_item(it), a)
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
	var dicas := [["A", "Abrir"], ["B", "Voltar"], ["Y", "Opções"]]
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


# ---------------------------------------------------------------- 1. LINHA (padrão): cinema editorial

func _linha(w: float, h: float, a: float) -> void:
	var bg := Color("0a0908")
	var txt := Color("f5f1ea")
	var mudo := Color("a39a8c")
	var apagado := Color("7d756a")
	var acc: Color = m.accent
	_fundo(bg, a)
	var inf := _info()
	var it: Dictionary = inf["it"]
	# arte à direita, sumindo para a esquerda e para baixo
	var ar := Rect2(w * 0.30, 0, w * 0.70, h)
	var s := _arte(ar, a)
	if not it.is_empty() and s < 1.0:
		var c := _cor_item(it).darkened(0.35)
		m._grad(Rect2(ar.position.x, 0, ar.size.x, h * 0.75), Color(c, 0.0), Color(c, 0.55 * (1.0 - s) * a), true)
	_sumir_esq(Rect2(ar.position.x, 0, ar.size.x * 0.40, h), Color(bg, a))
	_sumir_baixo(Rect2(ar.position.x, h * 0.40, ar.size.x, h * 0.60), Color(bg, 0.95 * a))

	# cabeçalho: logo, abas, usuário e hora
	_t("sky", Vector2(56, 52), 22, Color(txt, a), true)
	var sw := _tw("sky", 22, true)
	_t(".", Vector2(56 + sw, 52), 22, Color(acc, a), true)
	_t("station", Vector2(56 + sw + _tw(".", 22, true), 52), 22, Color(txt, a), true)
	var dir := _quem().to_upper()
	var hr := _hora()
	var hw := _tw(hr, 15, true)
	_t(hr, Vector2(w - 56 - hw, 51), 15, Color(txt, a), true)
	var qw := _tw(dir, 13)
	_t(dir, Vector2(w - 56 - hw - 24 - qw, 50), 13, Color(mudo, a))
	var x_abas := 250.0
	for e in _abas(x_abas, w - x_abas - qw - hw - 140, 13, 28, true):
		var on: bool = e[0] == m.cat
		_aba(e, Vector2(e[1], 50), 13, Color(txt if on else mudo, a), on)
		if on:
			_r(Rect2(e[1], 60, e[2], 2), Color(acc, a))

	# lista numerada à esquerda
	var itens := _itens()
	var cur: int = m._cur_item()
	var y0 := 132.0
	var y1 := h - 80.0
	m.draw_rect(Rect2(56, y0, 1, y1 - y0), Color(txt, 0.15 * a))
	var passo := 38.0
	var vis := int((y1 - y0) / passo)
	var ini := _janela(itens.size(), vis, 2)
	var larg_lista := minf(w * 0.30, 380.0)
	for j in itens.size():
		var y := y0 + 24.0 + (float(j) - ini) * passo
		if y < y0 + 10.0 or y > y1:
			continue
		var on := j == cur
		var ia := a * clampf((y1 - y) / 40.0, 0.0, 1.0)
		var num := "%02d" % (j + 1)
		if on:
			_r(Rect2(54, y - 22, 4, 30), Color(acc, ia))
			_t(num, Vector2(80, y), 12, Color(acc, ia), true)
			_t(_fit(_titulo(itens[j]), 21, larg_lista - 60, true), Vector2(112, y + 1), 21, Color(txt, ia), true)
		else:
			_t(num, Vector2(80, y), 12, Color(apagado, ia))
			_t(_fit(_titulo(itens[j]), 16, larg_lista - 60), Vector2(112, y), 16, Color(apagado.lightened(0.15), ia))
	_t("%02d / %02d  ·  %s" % [cur + 1, itens.size(), _cat_nome().to_upper()], Vector2(56, h - 34), 12, Color(apagado, a))

	# ficha: título gigante embaixo à direita
	if it.is_empty():
		return
	var x0 := maxf(larg_lista + 110.0, w * 0.37)
	var larg := w - x0 - 56.0
	var yb := h - 64.0
	var bot := Rect2(x0, yb - 50, 150, 50)
	_r(bot, Color(acc, a), 4)
	_t(str(inf["botao"]).to_upper(), Vector2(bot.position.x, yb - 18), 16, Color(bg, a), true, bot.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var b2 := Rect2(x0 + 164, yb - 50, 140, 50)
	_r(b2, Color(0, 0, 0, 0), 4, Color(txt, 0.35 * a), 1)
	_t("Y  OPÇÕES", Vector2(b2.position.x, yb - 18), 14, Color(txt, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var res := str(inf["resumo"])
	var lr := minf(larg, 620.0)
	var rh := _alto(res, lr, 16, 3)
	var y_res := yb - 50 - 22 - rh
	if res != "":
		_multi(res, Vector2(x0, y_res + 16), lr, 16, 3, Color(Color("d6cfc4"), a))
	var tit := str(inf["titulo"]).to_upper()
	var fs := 64 if _tw(tit, 64, true) < larg * 1.7 else 44
	var th := _alto(tit, larg, fs, 2, true)
	var y_tit := y_res - 18 - th
	_multi(tit, Vector2(x0, y_tit + fs * 0.92), larg, fs, 2, Color(txt, a), true)
	var linha := str(inf["linha"]).to_upper()
	if linha != "":
		_t(_fit(linha, 12, larg), Vector2(x0, y_tit - 12), 12, Color(acc, a), true)
	_sel_rect(Rect2(x0, y_tit, minf(larg, 300), th))
	_dicas(w - 56, h - 30, 12, Color(apagado, 1.0), Color(txt, 0.8), a, true)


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
	# colchetes da moldura da arte
	var cc := Color(acc, 0.5 * a)
	m.draw_polyline(PackedVector2Array([Vector2(w - 60, ar.position.y + 16), Vector2(w - 20, ar.position.y + 16), Vector2(w - 20, ar.position.y + 56)]), cc, 1.0)
	m.draw_polyline(PackedVector2Array([Vector2(w - 60, ar.end.y - 16), Vector2(w - 20, ar.end.y - 16), Vector2(w - 20, ar.end.y - 56)]), cc, 1.0)

	# cabeçalho
	m.draw_rect(Rect2(0, 0, w, 64), Color(bg, 0.7 * a))
	m.draw_rect(Rect2(0, 64, w, 1), Color(acc, 0.18 * a))
	_t("SKY", Vector2(48, 42), 22, Color(txt, a), true)
	_t("//", Vector2(48 + _tw("SKY", 22, true), 42), 22, Color(acc, a), true)
	_t("STATION", Vector2(48 + _tw("SKY//", 22, true), 42), 22, Color(txt, a), true)
	var hr := _hora()
	var ini := _quem().substr(0, 2).to_upper()
	var chip := Rect2(w - 48 - 36, 14, 36, 36)
	_chanfro(chip, 8, Color(acc, a))
	_t(ini, Vector2(chip.position.x, 38), 14, Color(bg, a), true, 36, HORIZONTAL_ALIGNMENT_CENTER)
	var hw := _tw(hr, 14)
	_t(hr, Vector2(chip.position.x - 20 - hw, 38), 14, Color(mudo, a))
	var xa := 280.0
	var abas_h := _abas(xa, chip.position.x - hw - 120 - xa, 13, 30, true)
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


# ---------------------------------------------------------------- 3. ÓRBITA: anel orbital

func _orbita(w: float, h: float, a: float) -> void:
	var bg := Color("07061a")
	var txt := Color("eef0ff")
	var mudo := Color("c3c5e0")
	var acc: Color = m.accent
	var acc2 := Color("8b5cf6")
	_fundo(bg, a)
	var inf := _info()
	var it: Dictionary = inf["it"]
	var ar := Rect2(w * 0.34, 0, w * 0.66, h)
	var s := _arte(ar, a, 0.55)
	if not it.is_empty():
		m._glow(Vector2(w * 0.70, h * 0.42), 460.0, Color(_cor_item(it).lightened(0.1), 0.35 * (1.0 - s * 0.5) * a))
	_sumir_esq(Rect2(ar.position.x, 0, 300, h), Color(bg, a))
	_sumir_baixo(Rect2(ar.position.x, h * 0.55, ar.size.x, h * 0.45), Color(bg, 0.9 * a))
	# anéis
	var c := Vector2(-200, h / 2.0)
	m.draw_arc(c, 440, -1.4, 1.4, 64, Color(acc2, 0.35 * a), 1.5, true)
	m.draw_arc(c, 520, -1.2, 1.2, 64, Color(acc, 0.12 * a), 1.0, true)
	m.draw_arc(c, 360, -1.5, 1.5, 64, Color(acc, 0.08 * a), 1.0, true)
	# itens no anel
	var itens := _itens()
	var cur: int = m._cur_item()
	var ordem: Array = []
	for j in itens.size():
		var off: float = float(j) - m.item_smooth
		if absf(off) > 4.5:
			continue
		ordem.append([absf(off), j, off])
	ordem.sort_custom(func(x, y): return x[0] > y[0])   # o do meio por último (fica por cima)
	for e in ordem:
		var j: int = e[1]
		var off: float = e[2]
		var ang := off * 0.34
		var p := c + Vector2(cos(ang), sin(ang)) * 440.0
		var sel: float = clampf(1.0 - absf(off), 0.0, 1.0)
		var rad := lerpf(40.0, 80.0, sel)
		var ia := a * clampf(1.0 - absf(off) * 0.2, 0.15, 1.0)
		if j == cur:
			m._glow(p, rad * 1.9, Color(acc, 0.35 * a))
		_circulo(itens[j], p, rad, ia)
		if j == cur:
			m.draw_arc(p, rad + 4, 0, TAU, 48, Color(bg, a), 3.0, true)
			m.draw_arc(p, rad + 7, 0, TAU, 48, Color(acc, a), 2.5, true)
			_sel_rect(Rect2(p - Vector2(rad, rad), Vector2(rad, rad) * 2.0))
	# topo direito: hora e usuário
	var av := Vector2(w - 72, 64)
	m.draw_circle(av, 24, Color(acc, a))
	m.draw_circle(av, 22, Color(Color("15123a"), a))
	_t(_quem().substr(0, 1).to_upper(), av + Vector2(-24, 6), 16, Color(txt, a), true, 48, HORIZONTAL_ALIGNMENT_CENTER)
	var q := _quem()
	_t(q, Vector2(av.x - 34 - _tw(q, 15, true), 60), 15, Color(txt, a), true)
	var hr := _hora()
	var xh := av.x - 34 - maxf(_tw(q, 15, true), 60) - 24
	m.draw_rect(Rect2(xh, 42, 1, 44), Color(1, 1, 1, 0.15 * a))
	_t(hr, Vector2(xh - 20 - _tw(hr, 28), 66), 28, Color(txt, a))
	var dt := _data()
	_t(dt, Vector2(xh - 20 - _tw(dt, 12), 84), 12, Color(Color("a5a8c8"), a))
	# ficha
	var x0 := maxf(480.0, w * 0.375)
	var larg := minf(w - x0 - 80, 620.0)
	if not it.is_empty():
		var tit := str(inf["titulo"])
		var th := _alto(tit, larg, 54, 2, true)
		var res := str(inf["resumo"])
		var rh := _alto(res, larg, 16, 3)
		var bloco := 30 + 16 + th + 14 + rh + 22 + 52
		var y := maxf(150.0, h * 0.47 - bloco / 2.0)
		var px := x0
		for chip in [[_cat_nome(), acc, 0.14], [str(inf["linha"]).split("  ·  ")[0], acc2, 0.18]]:
			var ct: String = _fit(str(chip[0]), 12, 260)
			if ct == "":
				continue
			var cw := _tw(ct, 12) + 26
			_r(Rect2(px, y, cw, 26), Color(chip[1], chip[2] * a), 13)
			_t(ct, Vector2(px + 13, y + 18), 12, Color(Color(chip[1]).lightened(0.35), a))
			px += cw + 8
		y += 26 + 16
		_multi(tit, Vector2(x0, y + 48), larg, 54, 2, Color(txt, a), true)
		y += th + 14
		if res != "":
			_multi(res, Vector2(x0, y + 16), larg, 16, 3, Color(mudo, a))
			y += rh + 22
		var b := Rect2(x0, y, 136, 50)
		_r(b, Color(acc, a), 25)
		_t(str(inf["botao"]), Vector2(b.position.x, y + 32), 16, Color(bg, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b2 := Rect2(x0 + 148, y, 136, 50)
		_r(b2, Color(1, 1, 1, 0.05 * a), 25, Color(1, 1, 1, 0.22 * a), 1)
		_t("Y  Opções", Vector2(b2.position.x, y + 32), 15, Color(txt, a), false, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# dock de categorias
	var dy := h - 78.0
	var dica := "▲▼ girar a órbita   ◀ ▶ categorias"
	var dl := w - x0 - _tw(dica, 12) - 100
	var abas := _abas(x0 + 18, dl - 36, 13, 34, false)
	if not abas.is_empty():
		var ini_x: float = abas[0][1] - 18
		var fim: float = abas[-1][1] + abas[-1][2] + 18
		_r(Rect2(ini_x, dy, fim - ini_x, 48), Color(1, 1, 1, 0.06 * a), 24, Color(1, 1, 1, 0.10 * a), 1)
		for e in abas:
			var on: bool = e[0] == m.cat
			if on:
				_r(Rect2(e[1] - 16, dy + 6, e[2] + 32, 36), Color(txt, a), 18)
			_aba(e, Vector2(e[1], dy + 29), 13, Color(bg if on else mudo, a), on)
	_t(dica, Vector2(w - 48 - _tw(dica, 12), h - 50), 12, Color(Color("8f92b5"), a))


func _circulo(it: Dictionary, c: Vector2, rad: float, a: float) -> void:
	var n := 40
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tex := _miniatura(it)
	var uv := _uv_cobrir(tex, 1.0) if tex != null else Rect2(0, 0, 1, 1)
	for i in n:
		var ang := TAU * i / n
		var d := Vector2(cos(ang), sin(ang))
		pts.append(c + d * rad)
		uvs.append(uv.position + (Vector2(0.5, 0.5) + d * 0.5) * uv.size)
	if tex != null:
		_tex_poli(tex, pts, uvs, Color(1, 1, 1, a))
	else:
		var col := _cor_item(it)
		m.draw_colored_polygon(pts, Color(col.darkened(0.45), a))
		var g := str(it.get("glyph", ""))
		if g != "":
			m._icon(g, c, rad * 0.85, Color(1, 1, 1, 0.9 * a))
		else:
			_t(_fit(_titulo(it), 13, rad * 1.6, true), c + Vector2(-rad, 5), 13, Color(1, 1, 1, a), true, rad * 2.0, HORIZONTAL_ALIGNMENT_CENTER)
	pts.append(pts[0])
	m.draw_polyline(pts, Color(1, 1, 1, 0.15 * a), 1.0, true)


# ---------------------------------------------------------------- 4. MOSAICO: painel modular

func _mosaico(w: float, h: float, a: float) -> void:
	var bg := Color("0b0c0f")
	var bloco := Color("15171b")
	var txt := Color("f1f3f5")
	var mudo := Color("9aa0a8")
	var acc: Color = m.accent
	_fundo(bg, a)
	# cabeçalho
	_r(Rect2(40, 34, 22, 22), Color(acc, a), 6)
	_t("skystation", Vector2(72, 53), 22, Color(txt, a), true)
	var hr := _hora()
	var av := Rect2(w - 80, 26, 40, 40)
	_r(av, Color(acc, a), 12)
	_t(_quem().substr(0, 1).to_upper(), Vector2(av.position.x, 52), 16, Color(bg, a), true, 40, HORIZONTAL_ALIGNMENT_CENTER)
	_t(hr, Vector2(av.position.x - 16 - _tw(hr, 14), 51), 14, Color(mudo, a))
	var xa := 240.0
	xa += 26.0
	var abas_m := _abas(xa, av.position.x - 150 - xa, 14, 34, false)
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
		_t("Y  Opções", Vector2(b2.position.x, y + 30), 15, Color(txt, a), false, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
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
	var linhas := [["SKYROMS", "conectado" if m.skyroms_present else "ausente", m.skyroms_present],
		["Temperatura", ("%d °C" % m.temp_c) if m.temp_c >= 0 else "—", false],
		["Controles", str(m.pads), m.pads > 0]]
	var sy := sc.position.y + 58
	for l in linhas:
		if sy > sc.end.y - 8:
			break
		_t(l[0], Vector2(sc.position.x + 20, sy), 14, Color(txt, a))
		var vw := _tw(str(l[1]), 14)
		_t(str(l[1]), Vector2(sc.end.x - 20 - vw, sy), 14, Color(acc if l[2] else mudo, a))
		sy += 26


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
	_t("skystation", Vector2(56, 62), 20, Color(tinta, a), true)
	var av := Vector2(w - 76, 56)
	m.draw_circle(av, 21, Color(0, 0, 0, 0.06 * a))
	m.draw_circle(av, 20, Color(1, 1, 1, a))
	_t(_quem().substr(0, 1).to_upper(), av + Vector2(-20, 6), 15, Color(tinta, a), true, 40, HORIZONTAL_ALIGNMENT_CENTER)
	var hr := _hora()
	_t(hr, Vector2(av.x - 36 - _tw(hr, 14), 61), 14, Color(mudo, a))
	var larg_nav := minf(w - 660, 720.0)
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
		_t("Y  Opções", Vector2(b2.position.x, y + 31), 15, Color(tinta, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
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


# ---------------------------------------------------------------- 7. PÔSTER: brutalista

func _poster(w: float, h: float, a: float) -> void:
	var papel := Color("f2ede4")
	var tinta := Color("111111")
	var verm: Color = m.accent
	var amar := Color("ffd400")
	_fundo(papel, a)
	var p := 24.0
	var bw := 4.0
	var linha_c := Color(tinta, a)
	# barra de cima
	var top := Rect2(p, p, w - 2 * p, 56)
	_borda(top, linha_c, bw)
	var logo_w := _tw("SKYSTATION", 20, true) + 44
	_r(Rect2(top.position, Vector2(logo_w, top.size.y)), linha_c)
	_t("SKYSTATION", top.position + Vector2(22, 36), 20, Color(papel, a), true)
	var dir := "%s ● %s" % [_quem().to_upper(), _hora()]
	var dw := _tw(dir, 14, true) + 44
	m.draw_rect(Rect2(top.end.x - dw, top.position.y, bw, top.size.y), linha_c)
	_t(dir, Vector2(top.end.x - dw + 22, top.position.y + 35), 14, Color(tinta, a), true)
	var xa := top.position.x + logo_w + 22 + 52
	var abas_p := _abas(xa, top.end.x - dw - xa - 22 - 52, 14, 44, true, true)
	_ombros(abas_p, top.get_center().y, 12, Color(tinta), papel, a, 34)
	for e in abas_p:
		var on: bool = e[0] == m.cat
		var cx: float = e[1] - 22
		if on:
			_r(Rect2(cx, top.position.y, e[2] + 44, top.size.y), Color(amar, a))
		m.draw_rect(Rect2(cx + e[2] + 44, top.position.y, bw, top.size.y), linha_c)
		_aba(e, Vector2(e[1], top.position.y + 35), 14, Color(tinta, a), true)
	if not abas_p.is_empty():
		m.draw_rect(Rect2(abas_p[0][1] - 22 - bw, top.position.y, bw, top.size.y), linha_c)
	# faixa do meio
	var baixo_h := 190.0
	var meio := Rect2(p, top.end.y, w - 2 * p, h - p - baixo_h - top.end.y)
	var col_l := 300.0
	var col_r := 300.0
	var inf := _info()
	var it: Dictionary = inf["it"]
	var esq := Rect2(meio.position, Vector2(col_l, meio.size.y))
	var cen := Rect2(meio.position.x + col_l, meio.position.y, meio.size.x - col_l - col_r, meio.size.y)
	var dirr := Rect2(cen.end.x, meio.position.y, col_r, meio.size.y)
	_borda(meio, linha_c, bw)
	m.draw_rect(Rect2(cen.position.x - bw / 2, meio.position.y, bw, meio.size.y), linha_c)
	m.draw_rect(Rect2(dirr.position.x - bw / 2, meio.position.y, bw, meio.size.y), linha_c)
	var cur: int = m._cur_item()
	_t("%02d" % (cur + 1), esq.position + Vector2(20, 112), 110, Color(verm, a), true)
	var meta := str(inf["linha"]).to_upper().replace("  ·  ", "\n")
	_multi(meta, Vector2(esq.position.x + 22, esq.end.y - 24 - _alto(meta, col_l - 44, 14, 5, true) + 14), col_l - 44, 14, 5, Color(tinta, a), true)
	# centro: arte ou o "cartaz" gerado
	var arte := cen.grow(-bw / 2)
	var cor := _cor_item(it) if not it.is_empty() else verm
	m.draw_rect(arte, Color(verm, a))
	var s := _arte(arte, a, 1.0)
	if s < 1.0:
		var k := (1.0 - s) * a
		m.draw_circle(arte.position + Vector2(arte.size.x * 0.7, arte.size.y * 0.32), arte.size.y * 0.22, Color(amar, k))
		m.draw_colored_polygon(PackedVector2Array([Vector2(arte.position.x, arte.end.y),
			arte.position + Vector2(arte.size.x * 0.25, arte.size.y * 0.52), arte.position + Vector2(arte.size.x * 0.43, arte.size.y * 0.76),
			arte.position + Vector2(arte.size.x * 0.63, arte.size.y * 0.40), arte.position + Vector2(arte.size.x * 0.83, arte.size.y * 0.68),
			Vector2(arte.end.x, arte.position.y + arte.size.y * 0.52), arte.end]), Color(cor.darkened(0.8), k))
	if not it.is_empty():
		var tit := str(inf["titulo"]).to_upper()
		var fs := 66 if _tw(tit, 66, true) < arte.size.x * 1.8 else 46
		var th := _alto(tit, arte.size.x - 48, fs, 2, true)
		_multi(tit, Vector2(arte.position.x + 24, arte.end.y - 20 - th + fs * 0.9), arte.size.x - 48, fs, 2, Color(papel, a), true)
		_sel_rect(arte)
	# direita: resumo e botões
	if not it.is_empty():
		var res := str(inf["resumo"])
		if res != "":
			_multi(res, dirr.position + Vector2(22, 38), col_r - 44, 16, 7, Color(tinta, a))
		var b2 := Rect2(dirr.position.x + 22, dirr.end.y - 22 - 46, col_r - 44, 46)
		_r(b2, Color(papel, a))
		_borda(b2, linha_c, bw)
		_t("Y  OPÇÕES", Vector2(b2.position.x, b2.position.y + 30), 15, Color(tinta, a), true, b2.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var b := Rect2(b2.position.x, b2.position.y - 16 - 62, b2.size.x - 6, 62)
		_r(Rect2(b.position + Vector2(6, 6), b.size), linha_c)
		_r(b, Color(amar, a))
		_borda(b, linha_c, bw)
		_t(str(inf["botao"]).to_upper() + " →", Vector2(b.position.x, b.position.y + 41), 24, Color(tinta, a), true, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# faixa de baixo: os itens em células numeradas
	var fx := Rect2(p, meio.end.y, w - 2 * p, baixo_h - bw)
	_borda(fx, linha_c, bw)
	var itens := _itens()
	var n := 6
	var cw := fx.size.x / n
	var ini := int(round(_janela(itens.size(), n, 1)))
	for k in n:
		var j := ini + k
		var r := Rect2(fx.position.x + k * cw, fx.position.y, cw, fx.size.y)
		if k > 0:
			m.draw_rect(Rect2(r.position.x - bw / 2, r.position.y, bw, r.size.y), linha_c)
		if j >= itens.size():
			continue
		var on := j == cur
		if on:
			m.draw_rect(r.grow(-bw / 2), linha_c)
		var ct := amar if on else tinta
		_t("%02d" % (j + 1), r.position + Vector2(16, 44), 30, Color(ct, a), true)
		_multi(_titulo(itens[j]).to_upper(), Vector2(r.position.x + 16, r.end.y - 18 - _alto(_titulo(itens[j]).to_upper(), cw - 32, 14, 2, true) + 14), cw - 32, 14, 2, Color(ct if on else tinta, a), true)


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
	_t("SKY·STATION", Vector2(48, 50), 22, Color(ciano, a), true)
	var dir := "P1 · %s · %s" % [_quem().to_upper(), _hora()]
	_t(dir, Vector2(w - 48 - _tw(dir, 14), 49), 14, Color(mudo, a))
	var xa := 260.0
	var abas_ne := _abas(xa, w - xa - _tw(dir, 14) - 160, 14, 26, true)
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
