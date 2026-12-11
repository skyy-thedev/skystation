extends SceneTree
## Fotos das janelas de Configurações (settings.gd) com dados de mentira (precisa de tela: xvfb-run).
##   cp console/tests/launcher/janelas.gd console/launcher/zz_jan.gd
##   CAP_DIR=/tmp/fotos JAN_ESTILOS="nevoa,neon" xvfb-run -a godot --path console/launcher --script res://zz_jan.gd
## Cada estilo gera: inicio, skynet, skynet_dialogo, amigo, usuarios, wifi, teclado e icones.
var m
var s
var f := 0
var fila: Array = []

const NET := {"ok": true, "conectado": true, "online": true, "url": "https://skynetwork.app", "nuvem": true, "pendentes": 2,
	"eu": {"apelido": "Sky", "usuario": "sky", "avatar": "raposa", "codigo": "K7Q2", "invisivel": false},
	"amigos": [
		{"id": "a1", "apelido": "Jogador 2", "usuario": "camis", "avatar": "gato", "status": "jogando", "jogo": "Gran Turismo 4", "amizadeId": "x1"},
		{"id": "a2", "apelido": "Biel", "usuario": "biel", "avatar": "robo", "status": "online", "amizadeId": "x2"},
		{"id": "a3", "apelido": "Duda", "usuario": "duda", "avatar": "lua", "status": "offline", "amizadeId": "x3"}],
	"pedidos": [{"amizadeId": "p1", "de": {"apelido": "Léo", "usuario": "leo"}}],
	"enviados": [], "conflitos": [], "vinculado": false}


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for e in OS.get_environment("JAN_ESTILOS").split(","):
		for tela in ["inicio", "skynet", "skynet_dialogo", "amigo", "usuarios", "wifi", "teclado", "icones"]:
			fila.append([e, tela])


func _process(_d: float) -> bool:
	f += 1
	if f < 200:
		if f > 60:
			m.intro_t = 999.0
			m.quem_open = false
			m.quem_pendente = false
		return false
	var k := (f - 200) / 30
	var fase := (f - 200) % 30
	if k >= fila.size():
		return true
	var est: String = fila[k][0]
	var tela: String = fila[k][1]
	if fase == 0:
		m.estilo = est
		m._apply_theme(true)
		if m.settings != null:
			m.settings.visible = false
		match tela:
			"inicio":
				m._open_settings(-1)
				m.settings.section = 4
			"skynet", "skynet_dialogo", "amigo", "icones":
				m._open_settings(4)
			"usuarios":
				m._open_settings(5)
			"wifi":
				m._open_settings(0)
			"teclado":
				m._open_settings(4)
		s = m.settings
	if fase == 12:   # a consulta de verdade já falhou (não há sky-cloud aqui): entram os dados de mentira
		s.dlg = {}
		s.kb_open = false
		s.grade_open = false
		match tela:
			"skynet", "skynet_dialogo", "teclado", "icones":
				s._on_net(NET, 4)
				s.item = 2
				s.status = ""
			"amigo":
				s.net_amigo = "a1"
				s._on_net(NET, 4)
				s.item = 1
				s.status = "@camis:  GG!   |   Bora mais uma?"
			"usuarios":
				s.items = []
				s.usr_sel = ""
				s.items = [
					{"text": "Sky", "label": "Sky", "sub": "@sky  ·  jogando agora", "icon": "avatar:raposa", "seta": true, "value": "Jogador 1", "action": "usr_abrir", "arg": "p1", "grupo": "Usuários deste console"},
					{"text": "Camis", "label": "Camis", "sub": "@camis", "icon": "avatar:gato", "seta": true, "action": "usr_abrir", "arg": "p2", "grupo": "Usuários deste console"},
					{"text": "Criar usuário", "label": "Criar usuário", "sub": "Até 4, cada um com saves e troféus próprios", "icon": "plus", "seta": true, "action": "usr_criar", "grupo": "Usuários deste console"},
					{"text": "x", "label": "Entrar automaticamente ao ligar", "value": "Sky", "icon": "power", "action": "info", "grupo": "Ao ligar"}]
				s.item = 1
				s.status = "Escolha um usuário para ver as opções."
			"wifi":
				s._on_wifi({"ok": true, "networks": [
					{"ssid": "Casa_5G", "signal": 88, "secure": true, "active": true},
					{"ssid": "Casa_2G", "signal": 71, "secure": true, "active": false},
					{"ssid": "Vizinho", "signal": 34, "secure": false, "active": false}]}, 0)
				s.item = 1
		if tela == "skynet_dialogo":
			for i in s.items.size():
				if str(s.items[i]["action"]) == "net_confirmar":
					s.item = i
			s._activate()
		if tela == "teclado":
			s._kb_start("Mensagem para @camis", "")
			s.kb_text = "bora jogar"
			s.kb_row = 2
			s.kb_col = 3
		if tela == "icones":
			s._grade_abrir()
			s.grade_sel = 11
	if fase == 26:
		root.get_texture().get_image().save_png(OS.get_environment("CAP_DIR") + "/%s_%s.png" % [est, tela])
	return false
