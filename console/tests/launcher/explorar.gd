extends SceneTree
## 17/dez: busca, franquias, gêneros e tipos em Jogos; grupo Nuvem em Apps; teste de controle em
## Sistema → Controles. Roda sem tela, com uma biblioteca de mentira:
##   cp console/tests/launcher/explorar.gd console/launcher/zz_exp.gd
##   godot --headless --path console/launcher --script res://zz_exp.gd
var m
var f := 0
var falhas := 0
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
func _ok(c: bool, s: String) -> void:
	print(("  ok  " if c else "FALHOU ") + s)
	if not c:
		falhas += 1
func _jogo(id: String, titulo: String, tipo: String, sys: String = "") -> Dictionary:
	return {"id": id, "dir": "/tmp", "sys": sys, "title": titulo, "type": tipo, "exec": "true", "description": "",
		"color": Color("4fd1ff"), "order": 100, "grupo": "", "genero": "", "cover": null}
func _acoes(c: Dictionary) -> Array:
	return c["items"].map(func(i): return str(i.get("action", "")))
func _cat(id: String) -> Dictionary:
	for i in m.cats.size():
		if m.cats[i]["id"] == id:
			m.cat = i
			return m.cats[i]
	return {}
func _process(_d: float) -> bool:
	f += 1
	if f < 5:
		return false
	var g: Array = []
	for t in ["Resident Evil (USA)", "Resident Evil 2 (USA)", "Metal Gear Solid (USA)", "Gran Turismo (USA)",
			"Gran Turismo 2 (USA)", "Crash Bandicoot (USA)"]:
		g.append(_jogo("ps1-" + t, t, "retro", "ps1"))
	for t in ["Resident Evil 4 (USA)", "Metal Gear Solid 2 - Sons of Liberty (USA)", "Metal Gear Solid 3 - Snake Eater (USA)",
			"Guitar Hero (USA)", "Guitar Hero II (USA)", "Grand Theft Auto - San Andreas (USA)",
			"Grand Theft Auto - Vice City (USA)", "Grand Theft Auto III (USA)", "Gran Turismo 4 (USA)",
			"Shadow of the Colossus (USA)", "Spider-Man 2 (USA)", "Spider-Man 3 (USA)"]:
		g.append(_jogo("ps2-" + t, t, "retro", "ps2"))
	g.append(_jogo("psp-gow", "God of War - Chains of Olympus (USA)", "retro", "psp"))
	g.append(_jogo("moonlight", "Moonlight", "app"))
	g.append(_jogo("xcloud", "Xbox Cloud Gaming", "app"))
	g.append(_jogo("youtube", "YouTube", "app"))
	g.append(_jogo("teste-controles", "Teste de controles", "ferramenta"))
	var nv := _jogo("meu-nuvem", "Meu App de Nuvem", "app")
	nv["grupo"] = "nuvem"
	g.append(nv)
	m.games = g
	m._build_cats()
	# franquias
	_ok(m.franquias.has("Resident Evil") and m.franquias["Resident Evil"].size() == 3, "franquia: Resident Evil junta PS1 e PS2 (3)")
	_ok(m.franquias.has("Metal Gear") and m.franquias["Metal Gear"].size() == 3, "franquia: Metal Gear Solid 1, 2 e 3")
	_ok(m.franquias.has("Guitar Hero") and m.franquias["Guitar Hero"].size() == 2, "franquia: Guitar Hero (2)")
	_ok(m.franquias.has("Grand Theft Auto") and m.franquias["Grand Theft Auto"].size() == 3, "franquia: GTA (3)")
	_ok(m.franquias.has("Gran Turismo") and m.franquias["Gran Turismo"].size() == 3, "franquia: Gran Turismo PS1 e PS2 (3)")
	_ok(not m.franquias.has("Crash Bandicoot"), "franquia: com um jogo só não aparece")
	_ok(m.franquias.has("Spider-Man"), "franquia: nome repetido vira franquia sozinho (Spider-Man): " + str(m.franquias.keys()))
	var re: Array = m.franquias["Resident Evil"]
	_ok(str(re[0]["game"]["sys"]) == "ps1" and str(re[2]["game"]["sys"]) == "ps2", "franquia: em ordem de plataforma")
	_ok(m.generos.has("Terror") and m.generos.has("Corrida"), "gênero: vem da franquia quando não há ficha")
	# Jogos: Buscar e Explorar no começo
	var cj := _cat("jogos")
	var ac := _acoes(cj)
	_ok(ac[0] == "busca" and ac[1] == "jogos:explorar", "jogos: Buscar e Explorar no começo")
	m.item_sel["jogos"] = 1
	m._activate()
	_ok(m.jogos_sys == "explorar" and m.cats[m.cat]["title"] == "Explorar", "jogos: A em Explorar abre a lista")
	var ae := _acoes(m.cats[m.cat])
	var k: int = ae.find("jogos:franquia:Resident Evil")
	_ok(k >= 0, "explorar: tem a franquia Resident Evil")
	_ok(ae.has("jogos:genero:Terror") and ae.has("jogos:tipo:portateis"), "explorar: tem gêneros e tipos")
	m.item_sel["jogos"] = k
	m._activate()
	_ok(m.jogos_sys == "franquia:Resident Evil" and m.cats[m.cat]["items"].size() == 4, "franquia: A abre os 3 jogos + Voltar")
	m._jogos_entrar(m._jogos_pai(m.jogos_sys))
	_ok(m.jogos_sys == "explorar" and m._cur_item() == k, "franquia: B volta para Explorar com o foco nela")
	m._jogos_entrar(m._jogos_pai(m.jogos_sys))
	_ok(m.jogos_sys == "", "explorar: B volta para Jogos")
	# busca
	_ok(m._busca_resultado("gran").size() == 6, "busca: 'gran' acha Gran Turismo e Grand Theft Auto (%d)" % m._busca_resultado("gran").size())
	_ok(m._busca_resultado("metal 3").size() == 1, "busca: várias palavras ('metal 3')")
	_ok(m._busca_resultado("résident").size() == 3, "busca: sem acento e sem maiúsculas")
	m.busca_txt = "guitar"
	m._jogos_entrar("busca")
	_ok(m.cats[m.cat]["items"].size() == 4 and str(m.cats[m.cat]["items"][0]["kind"]) == "game", "busca: lista com os 2 jogos + buscar de novo + voltar")
	m._jogos_entrar("")
	m._busca_abrir()
	_ok(m.busca_open, "busca: A em Buscar abre o teclado")
	m._busca_fechar(false)
	# Apps: Nuvem em grupo; teste de controle fora
	var ca := _cat("apps")
	var aa := _acoes(ca)
	_ok(aa[0] == "apps:nuvem", "apps: Nuvem é o primeiro item")
	var titulos: Array = ca["items"].map(func(i): return str(i["title"]))
	_ok(not titulos.has("Teste de controles") and not titulos.has("Moonlight") and titulos.has("YouTube"), "apps: teste de controle e Moonlight não ficam soltos")
	_ok(bool(ca["items"][1].get("redondo", false)), "apps: ícones redondos")
	m.item_sel["apps"] = 0
	m._activate()
	var tn: Array = m.cats[m.cat]["items"].map(func(i): return str(i["title"]))
	_ok(m.apps_grupo == "nuvem" and tn.has("Moonlight") and tn.has("Xbox Cloud Gaming") and tn.has("Meu App de Nuvem"), "nuvem: Moonlight, Xbox Cloud e grupo do game.json")
	m._apps_entrar("")
	_ok(m.apps_grupo == "" and m._cur_item() == 0, "nuvem: B volta para Apps")
	var filhos: Array = m._sys_filhos("controles").map(func(i): return str(i["title"]))
	_ok(filhos.has("Teste de controles"), "sistema: teste de controle em Controles")
	print("RESULTADO: " + ("tudo certo" if falhas == 0 else "%d falha(s)" % falhas))
	return true
