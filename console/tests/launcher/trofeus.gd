extends SceneTree
## Fotos da janela Troféus e das categorias Troféus/Capturas (precisa de tela: xvfb-run). Usa os
## troféus de verdade do sky-trofeus (rode com HOME apontando para uma pasta de teste com
## skystation/saves/trofeus.json e skystation/capturas) e um ranking de mentira.
##   cp console/tests/launcher/trofeus.gd console/launcher/zz_trof.gd
##   HOME=/tmp/fh CAP_DIR=/tmp/fotos CAP_ESTILOS="nevoa,mosaico" xvfb-run -a godot --path console/launcher --script res://zz_trof.gd
var m
var f := 0
var fila: Array = []
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for e in OS.get_environment("CAP_ESTILOS").split(","):
		for v in ["janela", "trofeus", "capturas"]:
			fila.append([e, v])
func _process(_d: float) -> bool:
	f += 1
	if f < 240:
		if f > 60:
			m.intro_t = 999.0
			m.quem_open = false
			m.quem_pendente = false
		return false
	var k := (f - 240) / 50
	var fase := (f - 240) % 50
	if k >= fila.size():
		return true
	var e: String = fila[k][0]
	var v: String = fila[k][1]
	if fase == 0:
		m.profile_name = "Sky"
		m.net["online"] = true
		m.net["ranking"] = [
			{"apelido": "Jogador 2", "usuario": "camis", "avatar": "gato", "cor": "#ff8ad8", "posicao": 1, "nivel": 11, "estrelas": 1, "faixa": "ouro", "pontos": 410},
			{"apelido": "Sky", "usuario": "sky", "avatar": "estrela", "eu": true, "posicao": 2, "nivel": 8, "estrelas": 3, "faixa": "prata", "pontos": 230},
			{"apelido": "Léo", "usuario": "leo", "avatar": "", "posicao": 3, "nivel": 4, "estrelas": 4, "faixa": "bronze", "pontos": 70},
			{"apelido": "Duda", "usuario": "duda", "avatar": "", "posicao": 4, "nivel": 2, "estrelas": 2, "faixa": "bronze", "pontos": 20}]
		m.estilo = e
		m.painel_sel = -1
		m._apply_theme(true)
		m._reload_games()
		var out := []
		OS.execute("python3", [ProjectSettings.globalize_path("res://").path_join("../bin/sky-trofeus"), "listar"], out)
		m.trophies = JSON.parse_string(out[0])
		m._build_cats()
		for i in m.cats.size():
			if m.cats[i]["id"] == ("capturas" if v == "capturas" else "trofeus"):
				m.cat = i
				m.cat_smooth = float(i)
		m.trof_open = v == "janela"
		m.trof_sel = 0
	if fase == 45:
		root.get_texture().get_image().save_png(OS.get_environment("CAP_DIR") + "/" + e + "_" + v + ".png")
	return false
