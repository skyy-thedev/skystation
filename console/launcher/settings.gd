extends Control
## SkyStation: Configurações (Wi-Fi, Bluetooth, Som, Sistema, SkyNetwork, Usuários), em janelas (11/dez).
##
## Aberta pelo launcher (main.gd). Tudo é desenhado em _draw (leve, sem dezenas de nós).
## Os controles são lidos direto do Input, e o teclado físico por eventos, para que letras
## digitadas numa senha não virem navegação (no launcher, W/A/S/D também navegam).
## As consultas ao sistema (sky-config) rodam em threads: a tela nunca congela.

signal closed

const SKY_CONFIG := "/opt/skystation/bin/sky-config"
var CYAN := Color("4fd1ff")  # o launcher troca pela cor do tema
const WHITE := Color("eef2ff")
const MUTED := Color("94a3c8")
const DIM := Color("5a6891")
const PANEL := Color("121a3a")
const INK := Color("06091a")
const SECTIONS := ["Wi-Fi", "Bluetooth", "Som", "Sistema", "SkyNetwork", "Usuários"]
const SECTION_DESC := ["Redes sem fio e conexão com a internet", "Parear controles, fones e outros aparelhos",
	"Volume do sistema", "Hardware, versão e armazenamento", "Conta, amigos, mensagens, saves na nuvem e online",
	"Criar, trocar, renomear e excluir usuários; entrar automaticamente; ID SkyNetwork de cada um"]
const SECAO_USUARIOS := 5
const SKY_PERFIS := "/opt/skystation/bin/sky-perfis"
const SKY_CLOUD := "/opt/skystation/bin/sky-cloud"
const SKY_PS3 := "/opt/skystation/bin/sky-ps3"
const NET_RAPIDAS := ["Bora jogar?", "Entra aí!", "GG!", "Já volto", "Agora não dá"]

const KB_LETTERS := ["1234567890", "qwertyuiop", "asdfghjkl@", "zxcvbnm.-_"]
const KB_SYMBOLS := ["1234567890", "!#$%&*()+=", "[]{}<>/\\|~", ";:'\",.?`^-"]
const KB_SPECIAL := ["Maiúsc", "Símbolos", "Espaço", "Apagar", "OK"]

var section: int = 0
var column: int = 0  # 0 = lista de seções, 1 = itens da seção
var direto: bool = false  # aberto por um item do menu: ○ fecha em vez de voltar à lista de seções
var item: int = 0
var items: Array = []
var status: String = ""
var volume: int = -1
var muted: bool = false

var kb_open: bool = false
var kb_text: String = ""
var kb_title: String = ""
var kb_ssid: String = ""
var kb_row: int = 1
var kb_col: int = 0
var kb_shift: bool = false
var kb_symbols: bool = false
var kb_mode: String = "wifi"   # o que o OK do teclado faz: wifi | net_entrar | net_amigo | net_vincular | net_msg

# Fase 10: SkyNetwork
var net_amigo: String = ""     # id do amigo aberto (submenu de mensagens); "" = tela principal
var net_msg: String = ""       # resultado da última ação: continua na tela depois de recarregar a lista
var net_conta_id: String = ""  # Fase 10.5: ID digitado, esperando a senha (criar/entrar na conta)
var net_rpcn_senha: String = ""  # Fase 11.5: senha RPCN digitada, esperando o token
var kb_mascara: bool = false   # teclado mostra • no lugar do texto (senhas)

# Grade de ícones de perfil (como no site): 16 ícones, A escolhe, B volta
var grade_open: bool = false
var grade_sel: int = 0
var grade_lista: Array = []    # [{"id", "nome", "cor"}]
var grade_tex: Dictionary = {}
var grade_atual: String = ""
var acao_pendente: String = ""  # o launcher pediu para abrir direto numa ação (ex.: adicionar amigo)
var net_perfil_alvo: String = ""  # 13.21: login do Jogador 2 (o perfil dele, não o perfil em uso)
var net_alvo_dupla: bool = true    # 13.24: false = só ligar a conta ao usuário (tela Usuários)
var usr_sel: String = ""           # 13.24: usuário aberto na tela Usuários ("" = a lista)
var grade_usr: String = ""         # 13.24: a grade de ícones está escolhendo o ícone deste usuário
var usr_sel_nome: String = ""

var cmd_queue: Array = []
var joy_prev: Dictionary = {}
var joy_hold: Dictionary = {}
var threads: Array = []
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(start_section: int = -1) -> void:
	visible = true
	_tema()
	dlg = {}
	rolagem = 0.0
	column = 0
	direto = false
	if start_section >= 0 and start_section < SECTIONS.size():
		section = start_section
		# como no PS3: o item do menu abre direto a tela dele, e ○ volta ao menu
		column = 1
		direto = true
	kb_open = false
	net_amigo = ""
	net_msg = ""
	net_perfil_alvo = ""
	net_alvo_dupla = true
	usr_sel = ""
	grade_usr = ""
	cmd_queue.clear()
	joy_prev = _joy_buttons()  # o "A" que abriu esta tela não pode valer aqui
	_load_section()


func abrir_acao(acao: String) -> void:
	# chamado pelo launcher logo depois de open(4): vai direto ao que o jogador escolheu na
	# categoria SkyNetwork do menu (adicionar amigo, criar/entrar na conta, trocar o ícone…)
	column = 1
	acao_pendente = ""
	if acao.begins_with("usr_abrir:"):   # 13.24: o launcher abre direto num usuário (ex.: recém-criado)
		usr_sel = acao.substr(10)
		_load_section()
		column = 1
		if acao_pendente == "" and usr_sel != "":
			_kb_start("Nome do usuário", "")
			kb_mode = "usr_nome"
		return
	if acao.begins_with("net_conta_entrar_j2:"):   # 13.21: "Quem vai jogar?" → Jogador 2 entra com o ID dele
		net_perfil_alvo = acao.substr(20)
		net_alvo_dupla = true
		_kb_start("Jogador 2: o seu ID SkyNetwork", "")
		kb_mode = "net_conta_id_entrar"
		return
	match acao:
		"net_add", "net_conta_criar", "net_conta_entrar", "net_entrar", "net_conta_senha", "ps3_rpcn":
			_activate_acao({"action": acao})
		"net_icones", "ps3_rpcn_opcoes":
			acao_pendente = acao   # a grade precisa do ícone atual: abre quando o estado chegar


func abrir_amigo(id: String) -> void:
	# chamado pelo launcher logo depois de open(4): abre direto as mensagens daquele amigo
	net_amigo = id
	column = 1


func _close() -> void:
	visible = false
	closed.emit()


# ---------------------------------------------------------------- entrada

func _joy_buttons() -> Dictionary:
	var st := {"up": false, "down": false, "left": false, "right": false,
		"a": false, "b": false, "x": false, "y": false, "start": false,
		"l1": false, "r1": false, "l2": false, "r2": false}
	for dev in Input.get_connected_joypads():
		var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		var ay := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		st["up"] = st["up"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP) or ay < -0.6
		st["down"] = st["down"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN) or ay > 0.6
		st["left"] = st["left"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT) or ax < -0.6
		st["right"] = st["right"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT) or ax > 0.6
		st["a"] = st["a"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_A)
		st["b"] = st["b"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_B)
		st["x"] = st["x"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_X)
		st["y"] = st["y"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_Y)
		st["start"] = st["start"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_START)
		st["l1"] = st["l1"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_LEFT_SHOULDER)
		st["r1"] = st["r1"] or Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER)
		st["l2"] = st["l2"] or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.5
		st["r2"] = st["r2"] or Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	return st


func _poll_joy(delta: float) -> void:
	var st := _joy_buttons()
	for k in st:
		var down: bool = st[k]
		var was: bool = joy_prev.get(k, false)
		if down and not was:
			cmd_queue.append(k)
			joy_hold[k] = 0.35
		elif down and k in ["up", "down", "left", "right"]:
			joy_hold[k] = joy_hold.get(k, 0.35) - delta
			if joy_hold[k] <= 0.0:
				joy_hold[k] = 0.1
				cmd_queue.append(k)
		joy_prev[k] = down


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not (event is InputEventKey) or not event.is_pressed():
		return
	var k := event as InputEventKey
	var c := ""
	match k.keycode:
		KEY_UP:
			c = "up"
		KEY_DOWN:
			c = "down"
		KEY_LEFT:
			c = "left"
		KEY_RIGHT:
			c = "right"
		KEY_ENTER, KEY_KP_ENTER:
			c = "start" if kb_open else "a"
		KEY_ESCAPE:
			c = "b"
		KEY_BACKSPACE:
			c = "x" if kb_open else "b"
		KEY_Y:
			if not kb_open:
				c = "y"
		KEY_Q:   # 11/dez: Q/E = L1/R1 no teclado, como no menu
			if not kb_open:
				c = "l1"
		KEY_E:
			if not kb_open:
				c = "r1"
		_:
			if kb_open and k.unicode >= 32:
				c = "char:" + String.chr(k.unicode)
			elif not kb_open and k.keycode == KEY_SPACE:
				c = "a"
	if c != "":
		cmd_queue.append(c)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_poll_joy(delta)
	while not cmd_queue.is_empty():
		var c: String = cmd_queue.pop_front()
		if not dlg.is_empty():
			_dlg_command(c)
		elif kb_open:
			_kb_command(c)
		elif grade_open:
			_grade_command(c)
		else:
			_command(c)
	# a seleção nunca fica numa linha só de leitura (o nome, a versão…)
	if column == 1 and not items.is_empty() and str(items[clampi(item, 0, items.size() - 1)]["action"]) == "info":
		var prox := _passo(item, 1)
		item = prox if prox != item else _passo(item, -1)
	queue_redraw()


func _command(c: String) -> void:
	if column == 0:
		# a tela inicial: cartões em 3 × 2
		var pos: int = maxi(0, SECOES_GRADE.find(section))
		var n := SECOES_GRADE.size()
		match c:
			"left":
				pos = maxi(0, pos - 1)
			"right":
				pos = mini(n - 1, pos + 1)
			"up":
				if pos >= 3:
					pos -= 3
			"down":
				pos = mini(n - 1, pos + 3)
			"a":
				column = 1
				return
			"b":
				_close()
				return
		if SECOES_GRADE[pos] != section:
			section = SECOES_GRADE[pos]
			_load_section()
		return
	if c == "up":
		item = _passo(item, -1)
	elif c == "down":
		item = _passo(item, 1)
	elif (c == "l1" or c == "r1") and not _sub_tela():
		# design 2.0: L1/R1 trocam de aba (Wi-Fi, Bluetooth, SkyNetwork…), como as categorias do menu
		var pos: int = maxi(0, SECOES_GRADE.find(section))
		section = SECOES_GRADE[wrapi(pos + (1 if c == "r1" else -1), 0, SECOES_GRADE.size())]
		rolagem = 0.0
		_load_section()
	elif c == "a":
		_activate()
	elif c == "y" and not items.is_empty() and items[item]["action"] == "bt_dev":
		var opts: Dictionary = items[item].duplicate()
		opts["action"] = "bt_opts"
		items[item] = opts
		_activate()
	elif c == "b":
		if section == SECAO_USUARIOS and usr_sel != "":
			usr_sel = ""
			_load_section()
		elif net_amigo != "":
			_activate_acao({"action": "net_voltar"})
		elif not items.is_empty() and items[0]["action"] == "bt_back":
			_load_section()   # sub-tela (opções do aparelho, online do PS3): volta à lista da seção
		elif not direto:
			column = 0
		else:
			_close()


func _passo(de: int, d: int) -> int:
	# próxima linha escolhível (pula as linhas só de leitura)
	var i := de + d
	while i >= 0 and i < items.size():
		if str(items[i]["action"]) != "info":
			return i
		i += d
	return de


func _dlg_command(c: String) -> void:
	match c:
		"left", "up":
			dlg_sel = 0
		"right", "down":
			dlg_sel = 1
		"a", "start":
			var it: Dictionary = dlg.get("it", {})
			var sim := dlg_sel == 1
			dlg = {}
			if sim and not it.is_empty():
				it["confirm"] = true
				_activate_acao(it)
		"b":
			dlg = {}


func _dlg_abrir(it: Dictionary) -> void:
	var rot := _rotulo(it)
	dlg = {"it": it, "titulo": str(it.get("confirma_titulo", str(rot[0]) + "?")),
		"texto": str(it.get("confirma_texto", "Tem certeza?")), "sim": str(it.get("confirma_sim", "Confirmar")),
		"icon": str(it.get("icon", "info")), "perigo": true}
	dlg_sel = 0


# ---------------------------------------------------------------- seções

func _load_section() -> void:
	items = []
	item = 0
	status = ""
	match section:
		0:
			items = [{"text": "Procurar redes", "label": "Procurar redes", "icon": "refresh", "action": "wifi_scan", "grupo": "Ações"}]
			status = "Procurando redes…"
			_async(["wifi", "list"], _on_wifi.bind(0))
		1:
			items = [_bt_procurar()]
			_async(["bt", "list"], _on_bt.bind(1))
		2:
			_build_sound_items()
			_async(["volume", "get"], _on_volume.bind(2))
		3:
			status = "Lendo informações…"
			_async(["info"], _on_info.bind(3))
		4:
			status = "Consultando a SkyNetwork…"
			_async_net(["estado"], _on_net.bind(4))
		SECAO_USUARIOS:
			_usr_itens()


func _activate() -> void:
	if items.is_empty():
		return
	_activate_acao(items[item])


func _activate_acao(it: Dictionary) -> void:
	if str(it["action"]) in CONFIRMA and not it.get("confirm", false):
		_dlg_abrir(it)   # ações sem volta pedem confirmação num diálogo por cima da janela
		return
	if str(it["action"]).begins_with("usr_") and _usr_acao(it):
		return
	match it["action"]:
		"wifi_scan":
			status = "Procurando redes…"
			_async(["wifi", "list"], _on_wifi.bind(section))
		"wifi_join":
			var n: Dictionary = it["arg"]
			if n["secure"]:
				_kb_start("Senha da rede \"%s\"" % n["ssid"], n["ssid"])
			else:
				_wifi_connect(n["ssid"], "")
		"bt_scan":
			status = "Procurando… deixe o controle em modo de pareamento"
			_async(["bt", "scan"], _on_bt.bind(section))
		"bt_pair":
			status = "Pareando %s…" % it["text"]
			_async(["bt", "pair", it["arg"]], _on_result.bind(section))
		"bt_dev":
			# 8.1.3: A num aparelho pareado = conectar/desconectar direto; opções ficam no Triângulo (Y)
			status = ("Desconectando %s…" if it["connected"] else "Conectando %s… (ligue o aparelho)") % it["name"]
			_async(["bt", "disconnect" if it["connected"] else "connect", it["arg"]], _on_result.bind(section))
		"bt_opts":
			var mac: String = it["arg"]
			var nm: String = it["name"]
			items = [
				{"text": "Voltar à lista", "label": "Voltar à lista", "icon": "bt", "action": "bt_back", "titulo": nm, "subtitulo": mac},
				{"text": "Desconectar" if it["connected"] else "Conectar", "label": "Desconectar" if it["connected"] else "Conectar",
					"sub": "Ligar ou desligar " + nm + " deste console", "icon": "link",
					"action": "bt_cmd", "arg": ["disconnect" if it["connected"] else "connect", mac]},
				{"text": "Esquecer este aparelho", "label": "Esquecer este aparelho", "sub": "Para usar de novo, será preciso parear",
					"icon": "trash", "perigo": true, "action": "bt_forget", "arg": mac, "name": nm,
					"confirma_titulo": "Esquecer " + nm + "?", "confirma_texto": "O aparelho sai da lista. Para usar de novo, coloque-o em modo de pareamento e procure outra vez.",
					"confirma_sim": "Esquecer"},
			]
			item = 1
			status = nm + "  (" + mac + ")"
		"bt_back":
			_load_section()
		"bt_cmd":
			status = "Aguarde…"
			_async(["bt"] + it["arg"], _on_result.bind(section))
		"bt_forget":
			# confirmação: o mesmo item pede um segundo A
			if it.get("confirm", false):
				status = "Esquecendo %s…" % it["name"]
				_async(["bt", "remove", it["arg"]], _on_result.bind(section))
			else:
				it["confirm"] = true
				it["text"] = "Confirmar: esquecer %s?  (confirme de novo)" % it["name"]
		"vol_up":
			_set_volume(volume + 10)
		"vol_down":
			_set_volume(volume - 10)
		"vol_mute":
			_async(["volume", "mute"], _on_volume.bind(section))
		"net_entrar":
			_kb_start("Código de convite da SkyNetwork", "")
			kb_mode = "net_entrar"
			kb_shift = true
		"net_add":
			_kb_start("ID SkyNetwork do amigo (ou o código de amigo dele)", "")
			kb_mode = "net_amigo"
		"net_icones":
			_grade_abrir()
		"ps3_rpcn":
			# Fase 11.5: a conta RPCN é criada uma vez no RPCS3 com interface (ele manda o token por
			# e-mail); aqui só digitamos ID, senha e token, nessa ordem
			_kb_start("ID da sua conta RPCN (criada no RPCS3: Configuração > RPCN)", "")
			kb_mode = "rpcn_id"
		"ps3_rpcn_opcoes":
			items = [
				{"text": "Voltar", "label": "Voltar", "icon": "ps3", "action": "bt_back", "titulo": "Online do PS3", "subtitulo": "Conta RPCN usada nas partidas online do RPCS3"},
				{"text": "Trocar a conta RPCN", "label": "Trocar a conta RPCN", "sub": "Digitar outro ID, senha e token", "icon": "refresh", "seta": true, "action": "ps3_rpcn"},
				{"text": "Desligar o online do PS3", "label": "Desligar o online do PS3", "sub": "Neste console", "icon": "exit", "perigo": true,
					"action": "ps3_rpcn_sair", "confirma_titulo": "Desligar o online do PS3?",
					"confirma_texto": "Os jogos de PS3 deixam de entrar nas partidas online até você ligar a conta RPCN de novo.", "confirma_sim": "Desligar"},
			]
			item = 1
			status = "Online do PS3 (RPCN)"
			column = 1
		"ps3_rpcn_sair":
			if it.get("confirm", false):
				status = "Desligando…"
				_async_net(["rpcn-sair"], _on_net_result.bind(section), "", SKY_PS3)
			else:
				it["confirm"] = true
				it["text"] = "Confirmar: desligar o online do PS3?  (confirme de novo)"
		"net_conta_criar", "net_conta_entrar":
			_kb_start(("Escolha o seu ID SkyNetwork: 3 a 16 letras minúsculas, números ou _" if it["action"] == "net_conta_criar"
				else "O seu ID SkyNetwork"), "")
			kb_mode = "net_conta_id_criar" if it["action"] == "net_conta_criar" else "net_conta_id_entrar"
		"net_conta_senha":
			_kb_start("Senha nova da conta (mínimo 6 caracteres)", "")
			kb_mode = "net_conta_senha"
			kb_mascara = true
		"net_vincular":
			_kb_start("Código gerado no outro console (8 letras ou números)", "")
			kb_mode = "net_vincular"
			kb_shift = true
		"net_escrever":
			_kb_start("Mensagem para " + str(it["name"]), str(it["arg"]))
			kb_mode = "net_msg"
		"net_amigo":
			net_amigo = str(it["arg"])
			net_msg = ""
			_load_section()
			column = 1
		"net_voltar":
			net_amigo = ""
			net_msg = ""
			_load_section()
			column = 1
		"net_cmd":
			status = "Aguarde…"
			_async_net(it["arg"], _on_net_result.bind(section))
		"net_confirmar":
			# ações sem volta pedem um segundo A no mesmo item
			if it.get("confirm", false):
				status = "Aguarde…"
				if it.get("voltar", false):
					net_amigo = ""
				_async_net(it["arg"], _on_net_result.bind(section))
			else:
				it["confirm"] = true
				it["text"] = "Confirmar: " + str(it["text"]) + "?  (confirme de novo)"


func _on_wifi(data: Dictionary, sec: int) -> void:
	if sec != section:
		return
	items = [{"text": "Procurar redes de novo", "label": "Procurar redes de novo", "icon": "refresh", "action": "wifi_scan", "grupo": "Ações"}]
	if not data.get("ok", false):
		status = str(data.get("error", "erro"))
		return
	for n in data["networks"]:
		var sub := "Conectada" if n["active"] else ("Protegida por senha" if n["secure"] else "Aberta, sem senha")
		items.append({"text": str(n["ssid"]), "label": str(n["ssid"]), "sub": sub, "value": "%d%%" % int(n["signal"]),
			"icon": "check" if n["active"] else ("lock" if n["secure"] else "wifi"), "grupo": "Redes encontradas",
			"action": "wifi_join", "arg": n})
	status = "%d rede(s) encontrada(s)" % (items.size() - 1)
	item = clamp(item, 0, items.size() - 1)


func _wifi_connect(ssid: String, password: String) -> void:
	status = "Conectando a %s…" % ssid
	_async(["wifi", "connect", ssid, password], _on_result.bind(section))


func _on_bt(data: Dictionary, sec: int) -> void:
	if sec != section:
		return
	items = [_bt_procurar()]
	if not data.get("ok", false):
		status = str(data.get("error", "erro"))
		return
	for d in data["devices"]:
		var nm := str(d["name"])
		var lig: bool = d.get("connected", false)
		var sub := "Conectado" if lig else ("Pareado" if d["paired"] else "Novo: escolha para parear")
		var low := nm.to_lower()
		var ic := "pad"
		if low.contains("fone") or low.contains("bud") or low.contains("head") or low.contains("airpod") or low.contains("jbl") or low.contains("som"):
			ic = "speaker"
		# Fase 8.1: aparelho já pareado abre as opções (desconectar, esquecer…); novo vai direto parear
		items.append({"text": nm, "label": nm, "sub": sub, "icon": ic, "value": "Conectado" if lig else "",
			"cor_valor": c_ok, "grupo": "Aparelhos pareados" if d["paired"] else "Aparelhos por perto",
			"action": "bt_dev" if d["paired"] else "bt_pair", "arg": d["mac"], "name": nm, "connected": lig})
	status = "%d dispositivo(s)" % (items.size() - 1)
	item = clamp(item, 0, items.size() - 1)


func _bt_procurar() -> Dictionary:
	return {"text": "Procurar controles", "label": "Procurar controles e fones", "sub": "Deixe o aparelho em modo de pareamento (8 s)",
		"icon": "search", "action": "bt_scan", "grupo": "Ações"}


func _on_result(data: Dictionary, sec: int) -> void:
	if data.get("ok", false):
		status = str(data.get("message", "Pronto"))
		if sec == section:
			_load_section()
			status = str(data.get("message", "Pronto"))
	else:
		status = str(data.get("error", "Falhou"))


func _set_volume(v: int) -> void:
	_async(["volume", "set", str(clamp(v, 0, 100))], _on_volume.bind(section))


func _on_volume(data: Dictionary, sec: int) -> void:
	if not data.get("ok", false):
		status = str(data.get("error", "erro"))
		return
	volume = int(data["volume"])
	muted = bool(data["muted"])
	if sec == section:
		_build_sound_items()


func _build_sound_items() -> void:
	var cur := "Volume: %d%%" % volume if volume >= 0 else "Volume: lendo…"
	if muted:
		cur += "   (mudo)"
	var keep := item
	items = [
		{"text": cur, "label": "Volume agora", "value": ("%d%%" % volume if volume >= 0 else "lendo…") + ("  (mudo)" if muted else ""), "icon": "sound", "action": "info"},
		{"text": "Aumentar", "label": "Aumentar", "value": "+10%", "icon": "speaker", "action": "vol_up"},
		{"text": "Diminuir", "label": "Diminuir", "value": "−10%", "icon": "sound", "action": "vol_down"},
		{"text": "Mudo", "label": "Mudo", "toggle": muted, "icon": "x", "action": "vol_mute"},
	]
	item = clamp(keep, 0, items.size() - 1)


# ---------------------------------------------------------------- Fase 10: SkyNetwork

# 11/dez: perfis com o nome padrão ("Jogador 2") mostram o ID da conta (@camis) no lugar do nome
func _apelido(p) -> String:
	if typeof(p) != TYPE_DICTIONARY:
		return ""
	var ap := _nulo(p.get("apelido"))
	var us := _nulo(p.get("usuario"))
	if us != "" and (ap == "" or (ap.begins_with("Jogador ") and ap.length() <= 10)):
		return "@" + us
	return ap


func _nulo(v) -> String:
	return "" if v == null else str(v)


func _on_net(data: Dictionary, sec: int) -> void:
	if sec != section:
		return
	items = []
	status = net_msg
	net_dados = data if data.get("ok", false) else {}
	if acao_pendente == "ps3_rpcn_opcoes":   # vale com ou sem SkyNetwork: o RPCN é outra rede
		acao_pendente = ""
		_activate_acao({"action": "ps3_rpcn_opcoes"})
		return
	if not data.get("ok", false):
		status = str(data.get("error", "Não consegui consultar a SkyNetwork"))
		return
	if not data.get("conectado", false):
		net_amigo = ""
		items.append({"text": "Entrar na SkyNetwork", "label": "Entrar na SkyNetwork", "sub": "Digitar o código de convite",
			"icon": "skynet", "seta": true, "action": "net_entrar", "grupo": "Começar"})
		if status == "":
			status = str(data.get("error", "Peça o código de convite a quem cuida da rede"))
		return
	var eu: Dictionary = data.get("eu", {})
	var amigos: Array = data.get("amigos", [])
	if net_amigo != "":
		for a in amigos:
			if str(a.get("id", "")) == net_amigo:
				_net_itens_amigo(a)
				return
		net_amigo = ""   # deixou de ser amigo: volta para a tela principal
	var conta: String = _nulo(eu.get("usuario"))
	grade_atual = _nulo(eu.get("avatar"))
	# 11/dez: opções em grupos, com ícone e chave liga/desliga; o nome, o @ID e os números ficam no cartão
	var G := "Pedidos e avisos"
	for c in data.get("conflitos", []):
		var chave: String = str(c.get("chave", ""))
		var tit := _nulo(c.get("titulo"))
		items.append({"text": "Conflito em " + tit, "label": "Ficar com o save da nuvem", "sub": "%s  ·  salvo em %s" % [tit, _nulo(c.get("console"))],
			"icon": "cloud", "action": "net_cmd", "arg": ["resolver", chave, "nuvem"], "grupo": G})
		items.append({"text": "Conflito em " + tit, "label": "Ficar com o save deste console", "sub": tit,
			"icon": "drive", "action": "net_cmd", "arg": ["resolver", chave, "console"], "grupo": G})
	for p in data.get("pedidos", []):
		var quem: String = _apelido(p.get("de", {}))
		items.append({"text": "Aceitar " + quem, "label": "Aceitar " + quem, "sub": "Pedido de amizade", "icon": "check",
			"action": "net_cmd", "arg": ["aceitar", str(p.get("amizadeId", ""))], "grupo": G})
		items.append({"text": "Recusar " + quem, "label": "Recusar " + quem, "icon": "x", "perigo": true,
			"action": "net_cmd", "arg": ["recusar", str(p.get("amizadeId", ""))], "grupo": G})
	G = "Conta"
	if not data.get("online", false):
		items.append({"text": "Sem conexão com a SkyNetwork agora", "label": "Sem conexão com a SkyNetwork agora", "action": "info", "icon": "wifi", "grupo": G})
	items.append({"text": "Ícone do perfil", "label": "Ícone do perfil", "value": _nome_avatar(grade_atual),
		"icon": "avatar:" + grade_atual, "seta": true, "action": "net_icones", "grupo": G})
	if conta == "":
		items.append({"text": "Criar conta SkyNetwork", "label": "Criar conta SkyNetwork", "sub": "ID e senha para o site e para outros consoles",
			"icon": "plus", "seta": true, "action": "net_conta_criar", "grupo": G})
		items.append({"text": "Já tenho conta", "label": "Já tenho conta", "sub": "Entrar com o meu ID e senha",
			"icon": "user", "seta": true, "action": "net_conta_entrar", "grupo": G})
	else:
		items.append({"text": "Trocar a senha", "label": "Trocar a senha", "sub": "Da conta @" + conta, "icon": "lock", "seta": true,
			"action": "net_conta_senha", "grupo": G})
	G = "Privacidade e nuvem"
	var inv: bool = eu.get("invisivel", false)
	items.append({"text": "Ficar invisível", "label": "Ficar invisível", "sub": "Os amigos veem você offline", "toggle": inv,
		"icon": "eye", "action": "net_cmd", "arg": ["invisivel", "off" if inv else "on"], "grupo": G})
	var nuvem: bool = data.get("nuvem", true)
	var pend: int = int(data.get("pendentes", 0))
	items.append({"text": "Saves na nuvem", "label": "Saves na nuvem",
		"sub": ("%d save(s) esperando a internet para subir" % pend) if pend > 0 else "Guarda e sincroniza os saves entre consoles",
		"toggle": nuvem, "icon": "cloud", "action": "net_cmd", "arg": ["nuvem", "off" if nuvem else "on"], "grupo": G})
	G = "Amigos"
	items.append({"text": "Adicionar amigo", "label": "Adicionar amigo", "sub": "Pelo ID SkyNetwork ou o código de amigo",
		"icon": "plus", "seta": true, "action": "net_add", "grupo": G})
	for a in amigos:
		var sit: String = _nulo(a.get("status"))
		var txt: String = "Offline"
		var cor := c_mudo
		if sit == "jogando":
			txt = "Jogando " + _nulo(a.get("jogo"))
			cor = c_acc
		elif sit == "online":
			txt = "Online"
			cor = c_ok
		elif sit == "ausente":
			txt = "Ausente"
		items.append({"text": _apelido(a), "label": _apelido(a), "sub": txt, "icon": "avatar:" + _nulo(a.get("avatar")),
			"seta": true, "action": "net_amigo", "arg": str(a.get("id", "")), "grupo": G})
	for p in data.get("enviados", []):
		items.append({"text": "Pedido enviado", "label": "Pedido para " + _apelido(p.get("para", {})), "value": "aguardando",
			"icon": "clock", "action": "info", "grupo": G})
	G = "Outros consoles"
	if data.get("vinculado", false):
		items.append({"text": "Desvincular", "label": "Desvincular este perfil", "sub": "Ele volta a ser só deste console",
			"icon": "link", "perigo": true, "action": "net_confirmar", "arg": ["desvincular"], "grupo": G,
			"confirma_titulo": "Desvincular este perfil?", "confirma_texto": "O perfil continua neste console, mas deixa de ser o mesmo do outro console.",
			"confirma_sim": "Desvincular"})
	else:
		items.append({"text": "Usar este perfil em outro console", "label": "Usar este perfil em outro console", "sub": "Gera um código para digitar lá",
			"icon": "link", "action": "net_cmd", "arg": ["codigo-vinculo"], "grupo": G})
		items.append({"text": "Já tenho perfil em outro console", "label": "Já tenho perfil em outro console", "sub": "Digitar o código gerado lá",
			"icon": "download", "seta": true, "action": "net_vincular", "grupo": G})
	items.append({"text": "Sair da SkyNetwork", "label": "Sair da SkyNetwork neste console", "icon": "exit", "perigo": true,
		"action": "net_confirmar", "arg": ["sair"], "grupo": "Sessão",
		"confirma_titulo": "Sair da SkyNetwork?", "confirma_texto": "Os amigos e as mensagens somem deste console até você entrar de novo. Os saves continuam aqui.",
		"confirma_sim": "Sair"})
	item = clamp(item, 0, items.size() - 1)
	if acao_pendente == "net_icones":
		acao_pendente = ""
		_grade_abrir()


func _net_itens_amigo(a: Dictionary) -> void:
	var id: String = str(a.get("id", ""))
	var nome: String = _apelido(a)
	net_amigo_nome = nome
	net_amigo_avatar = _nulo(a.get("avatar"))
	items = []
	for m in NET_RAPIDAS:
		items.append({"text": m, "label": m, "icon": "chat", "value": "enviar", "action": "net_cmd", "arg": ["mensagem", id, m], "grupo": "Mensagens rápidas"})
	items.append({"text": "Escrever mensagem…", "label": "Escrever mensagem…", "sub": "Com o teclado", "icon": "chat", "seta": true,
		"action": "net_escrever", "arg": id, "name": nome, "grupo": "Mensagens rápidas"})
	items.append({"text": "Desfazer a amizade", "label": "Desfazer a amizade com " + nome, "icon": "trash", "perigo": true,
		"action": "net_confirmar", "voltar": true, "arg": ["recusar", str(a.get("amizadeId", ""))], "grupo": "Amizade",
		"confirma_titulo": "Desfazer a amizade com %s?" % nome, "confirma_texto": "Vocês deixam de ver o que o outro está jogando e de trocar mensagens.",
		"confirma_sim": "Desfazer"})
	item = clamp(item, 0, items.size() - 1)
	# as mensagens que ele mandou (o sky-net guarda as recentes no net.json) aparecem na linha de baixo
	var recebidas: PackedStringArray = PackedStringArray()
	var arq: String = OS.get_environment("XDG_RUNTIME_DIR") + "/skystation/net.json"
	var net = JSON.parse_string(FileAccess.get_file_as_string(arq)) if FileAccess.file_exists(arq) else null
	if typeof(net) == TYPE_DICTIONARY:
		for m in net.get("mensagens", []):
			if typeof(m) == TYPE_DICTIONARY and str(m.get("de", {}).get("id", "")) == id:
				recebidas.append(_nulo(m.get("texto")))
	if status == "":
		if recebidas.is_empty():
			status = "Conversa com " + nome
		else:
			status = nome + ":  " + "   |   ".join(recebidas.slice(max(0, recebidas.size() - 3)))
			_async_net(["lidas", id], _on_net_quieto)


func _nome_avatar(id: String) -> String:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("/opt/skystation/avatares/avatares.json")) \
		if FileAccess.file_exists("/opt/skystation/avatares/avatares.json") else null
	if typeof(lista) == TYPE_ARRAY:
		for a in lista:
			if typeof(a) == TYPE_DICTIONARY and str(a.get("id", "")) == id:
				return str(a.get("nome", id))
	return id if id != "" else "Estrela cadente"


func _on_net_quieto(_data: Dictionary) -> void:
	pass


func _on_net_result(data: Dictionary, sec: int) -> void:
	net_msg = str(data.get("message", "Pronto")) if data.get("ok", false) else str(data.get("error", "Falhou"))
	status = net_msg
	if sec == section:
		var onde := item
		_load_section()
		item = onde
		status = net_msg


func _async_net(args: Array, cb: Callable, senha: String = "", prog: String = SKY_CLOUD, env: Array = []) -> void:
	var th := Thread.new()
	threads.append(th)
	th.start(_worker_net.bind(args, cb, th, senha, prog, env))


func _worker_net(args: Array, cb: Callable, th: Thread, senha: String = "", prog: String = SKY_CLOUD, env: Array = []) -> void:
	var output := []
	var code: int
	if senha != "" or not env.is_empty():
		# a senha vai por variável de ambiente (na linha de comando qualquer programa a veria)
		var pre: Array = env.duplicate()
		if senha != "":
			pre.append("SKY_SENHA=" + senha)
		code = OS.execute("/usr/bin/env", PackedStringArray(pre + [prog] + args), output, false)
	else:
		code = OS.execute(prog, PackedStringArray(args), output, false)
	var data = null
	if output.size() > 0:
		var linhas: PackedStringArray = str(output[0]).strip_edges().split("\n")
		data = JSON.parse_string(linhas[linhas.size() - 1])
	if typeof(data) != TYPE_DICTIONARY:
		data = {"ok": false, "error": "a SkyNetwork não respondeu (código %d)" % code}
	call_deferred("_finish", th, cb, data)


func _on_info(data: Dictionary, sec: int) -> void:
	if sec != section:
		return
	items = []
	if not data.get("ok", false):
		status = str(data.get("error", "erro"))
		return
	for pair in data["items"]:
		items.append({"text": "%s: %s" % [pair[0], pair[1]], "label": str(pair[0]), "value": str(pair[1]), "action": "info"})
	status = ""


# ---------------------------------------------------------------- threads

func _async(args: Array, cb: Callable) -> void:
	var th := Thread.new()
	threads.append(th)
	th.start(_worker.bind(args, cb, th))


func _worker(args: Array, cb: Callable, th: Thread) -> void:
	var output := []
	var code := OS.execute(SKY_CONFIG, PackedStringArray(args), output, false)
	var text := ""
	if output.size() > 0:
		text = str(output[0])
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		data = {"ok": false, "error": "resposta inválida do sistema (código %d)" % code}
	call_deferred("_finish", th, cb, data)


func _finish(th: Thread, cb: Callable, data: Dictionary) -> void:
	th.wait_to_finish()
	threads.erase(th)
	cb.call(data)


# ---------------------------------------------------------------- grade de ícones de perfil

func _grade_abrir() -> void:
	var lista = JSON.parse_string(FileAccess.get_file_as_string("/opt/skystation/avatares/avatares.json")) \
		if FileAccess.file_exists("/opt/skystation/avatares/avatares.json") else null
	grade_lista = lista if typeof(lista) == TYPE_ARRAY else []
	if grade_lista.is_empty():
		status = "Não achei os ícones de perfil (atualize o SkyStation)"
		return
	grade_sel = 0
	for i in grade_lista.size():
		if str(grade_lista[i].get("id", "")) == grade_atual:
			grade_sel = i
	grade_open = true


func _grade_tex(id: String) -> Texture2D:
	if not grade_tex.has(id):
		var tex: Texture2D = null
		var path := "/opt/skystation/avatares/%s.png" % id
		if id.is_valid_identifier() and FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
		grade_tex[id] = tex
	return grade_tex[id]


const GRADE_COLS := 8


func _grade_command(c: String) -> void:
	var n := grade_lista.size()
	match c:
		"left":
			grade_sel = max(0, grade_sel - 1)
		"right":
			grade_sel = min(n - 1, grade_sel + 1)
		"up":
			if grade_sel >= GRADE_COLS:
				grade_sel -= GRADE_COLS
		"down":
			grade_sel = min(n - 1, grade_sel + GRADE_COLS)
		"a", "start":
			var id := str(grade_lista[grade_sel].get("id", ""))
			grade_open = false
			if grade_usr != "":   # 13.24: ícone de um usuário (e da conta SkyNetwork dele, se tiver)
				var alvo := grade_usr
				grade_usr = ""
				if id != "":
					var d := _usr_cmd(["icone", alvo, id], "Ícone trocado")
					for p in d.get("perfis", []):
						if str(p.get("id", "")) == alvo and _nulo(p.get("usuario")) != "":
							_async_net(["icone", id], _on_usr_result.bind(section), "", SKY_CLOUD, ["SKY_PERFIL=" + alvo])
				return
			if id != "" and id != grade_atual:
				grade_atual = id
				status = "Trocando o ícone…"
				_async_net(["icone", id], _on_net_result.bind(section))
		"b", "y":
			grade_open = false
			grade_usr = ""


# ---------------------------------------------------------------- teclado virtual

func _kb_start(title: String, ssid: String) -> void:
	kb_open = true
	kb_text = ""
	kb_title = title
	kb_ssid = ssid
	kb_mode = "wifi"
	kb_mascara = false
	kb_row = 1
	kb_col = 0
	kb_shift = false
	kb_symbols = false


func _kb_rows() -> Array:
	return KB_SYMBOLS if kb_symbols else KB_LETTERS


func _kb_command(c: String) -> void:
	if c.begins_with("char:"):
		kb_text += c.substr(5)
		return
	match c:
		"up":
			if kb_row == 4:
				kb_row = 3
				kb_col = min(9, kb_col * 2)
			elif kb_row > 0:
				kb_row -= 1
		"down":
			if kb_row == 3:
				kb_row = 4
				kb_col = min(4, int(kb_col / 2.0))
			elif kb_row < 3:
				kb_row += 1
		"left":
			kb_col = max(0, kb_col - 1)
		"right":
			kb_col = min(9 if kb_row < 4 else 4, kb_col + 1)
		# como no PS4/PS5: ✕ digita, □ apaga, △ símbolos, ○ cancela, R2 (ou Options) conclui,
		# L2 maiúsculas, R1 espaço
		"a":
			_kb_press()
		"x", "l1":
			kb_text = kb_text.substr(0, max(0, kb_text.length() - 1))
		"y":
			kb_symbols = not kb_symbols
		"l2":
			kb_shift = not kb_shift
		"r1":
			kb_text += " "
		"start", "r2":
			_kb_ok()
		"b":
			kb_open = false
			status = "Cancelado"


func _kb_press() -> void:
	if kb_row < 4:
		var ch: String = _kb_rows()[kb_row][kb_col]
		if kb_shift and not kb_symbols:
			ch = ch.to_upper()
		kb_text += ch
		return
	match kb_col:
		0:
			kb_shift = not kb_shift
		1:
			kb_symbols = not kb_symbols
		2:
			kb_text += " "
		3:
			kb_text = kb_text.substr(0, max(0, kb_text.length() - 1))
		4:
			_kb_ok()


func _kb_ok() -> void:
	kb_open = false
	var modo: String = kb_mode
	var texto: String = kb_text.strip_edges()
	match modo:
		"net_entrar":
			status = "Entrando na SkyNetwork…"
			_async_net(["entrar", texto], _on_net_result.bind(section))
		"net_amigo":
			status = "Procurando o jogador…"
			_async_net(["amigo", texto], _on_net_result.bind(section))
		"net_vincular":
			status = "Vinculando o perfil…"
			_async_net(["vincular", texto], _on_net_result.bind(section))
		"net_msg":
			if texto != "":
				status = "Enviando…"
				_async_net(["mensagem", kb_ssid, texto], _on_net_result.bind(section))
		"net_conta_id_criar", "net_conta_id_entrar":
			if texto == "":
				return
			net_conta_id = texto.to_lower()
			var criar: bool = modo == "net_conta_id_criar"
			_kb_start(("Crie uma senha para @%s (mínimo 6 caracteres)" if criar else "Senha da conta @%s") % net_conta_id, "")
			kb_mode = "net_conta_criar" if criar else "net_conta_entrar"
			kb_mascara = true
		"net_conta_criar", "net_conta_entrar":
			status = "Criando a conta…" if modo == "net_conta_criar" else "Entrando na conta…"
			var extra: Array = []
			if net_perfil_alvo != "" and modo == "net_conta_entrar":
				extra = ["SKY_PERFIL=" + net_perfil_alvo]
				if net_alvo_dupla:
					extra.append("SKY_DUPLA=1")
			_async_net(["conta-criar" if modo == "net_conta_criar" else "conta-entrar", net_conta_id],
				_on_net_result.bind(section), kb_text, SKY_CLOUD, extra)
		"rpcn_id":
			if texto == "":
				return
			net_conta_id = texto
			_kb_start("Senha da conta RPCN %s" % texto, "")
			kb_mode = "rpcn_senha"
			kb_mascara = true
		"rpcn_senha":
			if kb_text == "":
				return
			net_rpcn_senha = kb_text
			_kb_start("Token da conta RPCN (16 letras e números que chegaram por e-mail)", "")
			kb_mode = "rpcn_token"
			kb_shift = true
		"rpcn_token":
			status = "Ligando o online do PS3…"
			_async_net(["rpcn-entrar", net_conta_id, texto], _on_net_result.bind(section), net_rpcn_senha, SKY_PS3)
			net_rpcn_senha = ""
		"net_conta_senha":
			status = "Trocando a senha…"
			_async_net(["conta-senha"], _on_net_result.bind(section), kb_text)
		"usr_nome":
			if texto != "" and usr_sel != "":
				_usr_cmd(["renomear", usr_sel, texto.substr(0, 20)], "Nome trocado")
		"usr_criar":
			var d := _usr_cmd(["criar", texto.substr(0, 20)], "Usuário criado")
			var lst: Array = d.get("perfis", [])
			if d.get("ok", false) and not lst.is_empty():
				usr_sel = str(lst[lst.size() - 1].get("id", ""))
				_usr_itens()
		_:
			_wifi_connect(kb_ssid, kb_text)


# ---------------------------------------------------------------- desenho: janelas (11/dez)
# As Configurações deixaram a lista vertical do PS3. Agora tudo abre numa janela no centro da tela:
# barra de título com ícone, abas de ícones (L1/R1), linhas com ícone, chave liga/desliga e valor,
# confirmações num diálogo por cima e o teclado/ícones dentro da própria janela. As cores seguem o
# tema escolhido (Névoa clara, Neon, Terminal, Holo…), e os ícones são os mesmos do menu (main._icon).

const SECOES_GRADE := [4, 5, 0, 1, 2, 3]
const SEC_NOME := ["Wi-Fi", "Bluetooth", "Som", "Informações", "SkyNetwork", "Usuários"]
const SEC_ICONE := ["wifi", "bt", "sound", "info", "skynet", "friends"]
const CONFIRMA := ["net_confirmar", "bt_forget", "ps3_rpcn_sair", "usr_excluir"]

var fontb: Font
var c_veu := Color(0, 0, 0, 0.55)
var c_jan := Color("10151f")
var c_barra := Color("171e2c")
var c_tinta := Color("f2f6ff")
var c_mudo := Color("9aa6c4")
var c_linha := Color(1, 1, 1, 0.10)
var c_acc := Color("4fd1ff")
var c_sobre_acc := Color("10151f")   # ícone/texto em cima de um fundo na cor de destaque
var c_perigo := Color("ff5d6c")
var c_ok := Color("3ccf8e")
var raio: int = 18
var claro: bool = false
var rolagem: float = 0.0
var sb_cache: Dictionary = {}
var net_dados: Dictionary = {}       # o último "sky-cloud estado" (cartão do perfil)
var net_amigo_nome: String = ""
var net_amigo_avatar: String = ""
var dlg: Dictionary = {}             # diálogo de confirmação aberto ({} = nenhum)
var dlg_sel: int = 0                 # 0 = Cancelar, 1 = Confirmar


func _tema() -> void:
	var m := get_parent()
	var est := "nevoa"
	if m != null and m.get("estilo") != null:
		est = str(m.get("estilo"))
	fontb = font
	if m != null and m.get("font_bold") is Font:
		fontb = m.get("font_bold")
	c_acc = CYAN
	claro = false
	c_perigo = Color("ff5d6c")
	c_ok = Color("3ccf8e")
	match est:
		"nevoa":
			claro = true
			c_veu = Color(0.86, 0.89, 0.93, 0.80)
			c_jan = Color("fbfcfd")
			c_barra = Color("eef1f5")
			c_tinta = Color("10151c")
			c_mudo = Color("5b6573")
			c_linha = Color("dde3ea")
			c_perigo = Color("d43c4c")
			c_ok = Color("1f9e66")
			raio = 26
			if CYAN.get_luminance() > 0.45:
				c_acc = CYAN.darkened(0.4)
		"terminal":
			c_acc = Color("7dff9a")
			c_veu = Color(0, 0.02, 0, 0.86)
			c_jan = Color("040b06")
			c_barra = Color("0b1a0e")
			c_tinta = Color("b8ffc8")
			c_mudo = Color("5fa870")
			c_linha = Color(c_acc, 0.35)
			c_perigo = Color("ff6b5e")
			raio = 0
		"neon":
			c_veu = Color(0.03, 0.0, 0.08, 0.72)
			c_jan = Color("150c2c")
			c_barra = Color("21143f")
			c_tinta = Color("f6f0ff")
			c_mudo = Color("ab9ed8")
			c_linha = Color(c_acc, 0.45)
			raio = 22
		"holo":
			c_veu = Color(0.0, 0.03, 0.06, 0.74)
			c_jan = Color("07141e")
			c_barra = Color("0c2130")
			c_tinta = Color("e2f7ff")
			c_mudo = Color("7ea7bd")
			c_linha = Color(c_acc, 0.40)
			raio = 6
		_:
			c_veu = Color(0, 0, 0, 0.62)
			c_jan = Color("11161f")
			c_barra = Color("1a2130")
			c_tinta = Color("f2f6ff")
			c_mudo = Color("9aa6c4")
			c_linha = Color(1, 1, 1, 0.10)
			raio = 18
	c_sobre_acc = Color.WHITE if c_acc.get_luminance() < 0.5 else Color("0b0f16")


func _caixa(r: Rect2, col: Color, rr: int, borda: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	var k := "%s|%d|%s|%d" % [col.to_html(), rr, borda.to_html(), bw]
	var s: StyleBoxFlat = sb_cache.get(k)
	if s == null:
		s = StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(maxi(0, rr))
		s.anti_aliasing = true
		s.corner_detail = 10
		if bw > 0:
			s.border_color = borda
			s.set_border_width_all(bw)
		if sb_cache.size() > 300:
			sb_cache.clear()
		sb_cache[k] = s
	draw_style_box(s, r)


func _t(s: String, pos: Vector2, fs: int, col: Color, bold: bool = false, larg: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := fontb if bold else font
	if larg > 0.0:
		draw_string(f, pos, s, align, larg, fs, col, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO,
			TextServer.ORIENTATION_HORIZONTAL)
	else:
		draw_string(f, pos, s, align, -1, fs, col)


func _tw(s: String, fs: int, bold: bool = false) -> float:
	return (fontb if bold else font).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


func _fit(s: String, fs: int, larg: float, bold: bool = false) -> String:
	if larg <= 0.0 or _tw(s, fs, bold) <= larg:
		return s
	var out := s
	while out.length() > 1 and _tw(out + "…", fs, bold) > larg:
		out = out.substr(0, out.length() - 1)
	return out.strip_edges() + "…"


func _multi(s: String, pos: Vector2, larg: float, fs: int, linhas: int, col: Color,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_multiline_string(font, pos, s, align, larg, fs, linhas, col)


func _ico(kind: String, c: Vector2, s: float, col: Color) -> void:
	var m := get_parent()
	if m != null and m.has_method("icone_em"):
		m.icone_em(self, kind, c, s, col)
	else:
		draw_arc(c, s * 0.3, 0, TAU, 24, col, 2.0, true)


func _text(t: String, pos: Vector2, fsize: int, color: Color, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_t(t, pos, fsize, color, false, width, align)


func _jan() -> Rect2:
	var w := minf(size.x - 96.0, 1280.0)
	var h := minf(size.y - 72.0, 790.0)
	return Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))


func _sub_tela() -> bool:
	# dentro de um amigo, de um usuário ou das opções de um aparelho: L1/R1 não trocam de aba
	return net_amigo != "" or usr_sel != "" or (not items.is_empty() and str(items[0]["action"]) == "bt_back")


func _cabecalho() -> Array:
	# [ícone, título, subtítulo]
	if kb_open:
		return [SEC_ICONE[section] if column == 1 else "gear", "Digitar", kb_title]
	if grade_open:
		var nome := str(grade_lista[grade_sel].get("nome", "")) if grade_sel < grade_lista.size() else ""
		return ["palette", "Ícone do perfil", nome]
	if column == 0:
		return ["gear", "Configurações", "Escolha o que você quer ajustar"]
	if section == 4 and net_amigo != "":
		return ["avatar:" + net_amigo_avatar if net_amigo_avatar != "" else "chat", net_amigo_nome, "Mensagens rápidas e amizade"]
	if section == SECAO_USUARIOS and usr_sel != "":
		return ["user", usr_sel_nome, "Opções deste usuário"]
	if not items.is_empty() and str(items[0]["action"]) == "bt_back":
		return [SEC_ICONE[section], str(items[0].get("titulo", SEC_NOME[section])), str(items[0].get("subtitulo", ""))]
	return [SEC_ICONE[section], SEC_NOME[section], SECTION_DESC[section]]


func _dicas_atuais() -> Array:
	if not dlg.is_empty():
		return [["cruz", "Escolher"], ["bola", "Cancelar"]]
	if kb_open:
		return [["cruz", "Digitar"], ["quadrado", "Apagar"], ["triangulo", "Símbolos"], ["L2", "Maiúsc."],
			["R1", "Espaço"], ["R2", "Concluir"], ["bola", "Cancelar"]]
	if grade_open:
		return [["cruz", "Usar este ícone"], ["bola", "Voltar"]]
	if column == 0:
		return [["cruz", "Abrir"], ["bola", "Fechar"]]
	var out: Array = []
	if not items.is_empty() and item < items.size():
		var it: Dictionary = items[item]
		if str(it["action"]) != "info":
			out.append(["cruz", "Ligar / desligar" if it.has("toggle") else "Escolher"])
		if str(it["action"]) == "bt_dev":
			out.append(["triangulo", "Opções"])
	out.append(["bola", "Voltar" if (not direto or _sub_tela()) else "Fechar"])
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), c_veu)
	var J := _jan()
	_caixa(Rect2(J.position + Vector2(0, 18), J.size), Color(0, 0, 0, 0.10 if claro else 0.40), raio + 8)
	_caixa(J, c_jan, raio, c_linha, 1)
	if not claro and raio > 0:   # brilho fino da cor do tema no alto da janela
		draw_line(J.position + Vector2(raio + 20, 1), Vector2(J.end.x - raio - 20, J.position.y + 1), Color(c_acc, 0.55), 2.0, true)

	# barra de título
	var cab := _cabecalho()
	var ic := Rect2(J.position + Vector2(28, 22), Vector2(48, 48))
	_caixa(ic, c_acc, mini(14, raio))
	_ico(str(cab[0]), ic.get_center(), 30, c_sobre_acc)
	var tx := ic.end.x + 18
	var abas_x := J.end.x - 28
	if column == 1 and not kb_open and not grade_open and not _sub_tela():
		abas_x = _draw_abas(Vector2(J.end.x - 28, ic.get_center().y))
	_t(_fit(str(cab[1]), 26, abas_x - tx - 24, true), Vector2(tx, ic.position.y + 22), 26, c_tinta, true)
	_t(_fit(str(cab[2]), 15, abas_x - tx - 24), Vector2(tx, ic.position.y + 46), 15, c_mudo)
	draw_line(Vector2(J.position.x, J.position.y + 92), Vector2(J.end.x, J.position.y + 92), c_linha, 1.0)

	# rodapé: o que está acontecendo à esquerda, os botões do controle à direita
	var fy := J.end.y - 66
	draw_line(Vector2(J.position.x, fy), Vector2(J.end.x, fy), c_linha, 1.0)
	var xd := _draw_dicas(Vector2(J.end.x - 28, fy + 34))
	var st := status
	if section == 4 and net_amigo != "" and column == 1 and not kb_open:
		st = status
	if not threads.is_empty():
		_draw_girando(Vector2(J.position.x + 40, fy + 33))
		st = (st if st != "" else "Aguarde…")
		_t(_fit(st, 15, xd - J.position.x - 90), Vector2(J.position.x + 60, fy + 39), 15, c_mudo)
	elif st != "":
		_t(_fit(st, 15, xd - J.position.x - 70), Vector2(J.position.x + 28, fy + 39), 15, c_mudo)

	var corpo := Rect2(J.position.x + 28, J.position.y + 110, J.size.x - 56, fy - J.position.y - 124)
	if kb_open:
		_draw_keyboard(corpo)
	elif grade_open:
		_draw_grade(corpo)
	elif column == 0:
		_draw_secoes(corpo)
	elif section == 4 and net_amigo == "":
		var larg_c := clampf(corpo.size.x * 0.30, 280.0, 360.0)
		_draw_cartao(Rect2(corpo.position, Vector2(larg_c, corpo.size.y)))
		_draw_lista(Rect2(corpo.position.x + larg_c + 24, corpo.position.y, corpo.size.x - larg_c - 24, corpo.size.y))
	else:
		_draw_lista(corpo)
	if not dlg.is_empty():
		_draw_dialogo()


func _draw_girando(c: Vector2) -> void:
	var a := fmod(Time.get_ticks_msec() / 1000.0 * 5.0, TAU)
	draw_arc(c, 9, 0, TAU, 24, Color(c_mudo, 0.3), 2.5, true)
	draw_arc(c, 9, a, a + 1.9, 16, c_acc, 2.5, true)


func _draw_abas(dir: Vector2) -> float:
	# abas de ícones da direita para a esquerda; a aberta mostra o nome. L1/R1 nas pontas.
	var x := dir.x
	var y := dir.y
	var chip := func(txt: String, xr: float) -> float:
		var w := _tw(txt, 13, true) + 18
		var r := Rect2(xr - w, y - 14, w, 28)
		_caixa(r, Color(0, 0, 0, 0), 8, c_linha, 1)
		_t(txt, Vector2(r.position.x, y + 5), 13, c_mudo, true, w, HORIZONTAL_ALIGNMENT_CENTER)
		return r.position.x
	x = chip.call("R1", x) - 10
	for k in range(SECOES_GRADE.size() - 1, -1, -1):
		var s: int = SECOES_GRADE[k]
		var on := s == section
		var w := 48.0
		if on:
			w = 58.0 + _tw(SEC_NOME[s], 15, true)
		var r := Rect2(x - w, y - 22, w, 44)
		if on:
			_caixa(r, Color(c_acc, 0.16), 22 if raio > 8 else raio)
			_ico(SEC_ICONE[s], Vector2(r.position.x + 25, y), 24, c_acc)
			_t(SEC_NOME[s], Vector2(r.position.x + 44, y + 6), 15, c_acc, true)
		else:
			_ico(SEC_ICONE[s], Vector2(r.position.x + 24, y), 24, Color(c_mudo, 0.85))
		x = r.position.x - 4
	return chip.call("L1", x - 6)


func _draw_dicas(dir: Vector2) -> float:
	var x := dir.x
	var dicas := _dicas_atuais()
	for i in range(dicas.size() - 1, -1, -1):
		var d: Array = dicas[i]
		var tw := _tw(str(d[1]), 15)
		x -= tw
		_t(str(d[1]), Vector2(x, dir.y + 5), 15, c_tinta)
		x -= 8
		var bw := 26.0 if str(d[0]).length() > 2 or str(d[0]) in ["cruz", "bola", "quadrado", "triangulo"] else _tw(str(d[0]), 12, true) + 14
		if not str(d[0]) in ["cruz", "bola", "quadrado", "triangulo"]:
			bw = _tw(str(d[0]), 12, true) + 14
		var r := Rect2(x - bw, dir.y - 13, bw, 26)
		_caixa(r, c_barra, 13, c_linha, 1)
		_botao(str(d[0]), r.get_center())
		x = r.position.x - 22
	return x


func _botao(qual: String, c: Vector2) -> void:
	# os símbolos do controle desenhados à mão (a fonte padrão não tem ✕ ○ □ △)
	var cor := c_tinta
	match qual:
		"cruz":
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), Color("5aa9ff") if not claro else Color("2f6fd6"), 2.2, true)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), Color("5aa9ff") if not claro else Color("2f6fd6"), 2.2, true)
		"bola":
			draw_arc(c, 5.5, 0, TAU, 24, Color("ff6b7a") if not claro else Color("d43c4c"), 2.2, true)
		"quadrado":
			draw_rect(Rect2(c - Vector2(5, 5), Vector2(10, 10)), Color("e58ad6") if not claro else Color("b0479f"), false, 2.2)
		"triangulo":
			var tc := Color("4fe0b0") if not claro else Color("17936c")
			draw_polyline(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 5), c + Vector2(-6, 5), c + Vector2(0, -6)]), tc, 2.2, true)
		_:
			_t(qual, c + Vector2(-20, 5), 12, cor, true, 40, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_secoes(r: Rect2) -> void:
	# a tela inicial das Configurações: 6 cartões grandes com ícone (3 × 2)
	var cols := 3
	var gap := 20.0
	var cw := (r.size.x - gap * (cols - 1)) / cols
	var ch := minf((r.size.y - gap) / 2.0, 250.0)
	var y0 := r.position.y + (r.size.y - (ch * 2 + gap)) / 2.0
	for k in SECOES_GRADE.size():
		var s: int = SECOES_GRADE[k]
		var on := s == section
		var t := Rect2(r.position.x + (k % cols) * (cw + gap), y0 + int(k / cols) * (ch + gap), cw, ch)
		if on:
			_caixa(t.grow(4), Color(c_acc, 0.18), raio + 4)
			_caixa(t, c_barra, raio, c_acc, 3)
		else:
			_caixa(t, c_barra, raio)
		var q := Rect2(t.position + Vector2(26, 26), Vector2(68, 68))
		_caixa(q, c_acc if on else Color(c_acc, 0.14), mini(18, raio))
		_ico(SEC_ICONE[s], q.get_center(), 44, c_sobre_acc if on else c_acc)
		_t(SEC_NOME[s], Vector2(t.position.x + 26, q.end.y + 44), 24, c_tinta, true, t.size.x - 52)
		_multi(SECTION_DESC[s], Vector2(t.position.x + 26, q.end.y + 72), t.size.x - 52, 15, 2, c_mudo)


func _layout_lista() -> Array:
	var ent: Array = []   # [tipo, valor, y, altura]
	var y := 0.0
	var g := ""
	for i in items.size():
		var it: Dictionary = items[i]
		var gg := str(it.get("grupo", ""))
		if gg != "" and gg != g:
			ent.append(["g", gg, y + (10.0 if i > 0 else 0.0), 34.0 + (10.0 if i > 0 else 0.0)])
			y += 34.0 + (10.0 if i > 0 else 0.0)
		g = gg
		var hh := 48.0 if str(it["action"]) == "info" else (70.0 if str(it.get("sub", "")) != "" else 60.0)
		ent.append(["i", i, y, hh])
		y += hh
	return ent


func _draw_lista(r: Rect2) -> void:
	if items.is_empty():
		var msg := "Aguarde…" if not threads.is_empty() else "Nada por aqui"
		_t(msg, Vector2(r.position.x, r.get_center().y), 18, c_mudo, false, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var ent := _layout_lista()
	var total: float = 0.0
	if not ent.is_empty():
		total = float(ent[-1][2]) + float(ent[-1][3])
	var alvo := 0.0
	for e in ent:
		if e[0] == "i" and int(e[1]) == item:
			alvo = float(e[2]) + float(e[3]) / 2.0 - r.size.y / 2.0
	alvo = clampf(alvo, 0.0, maxf(0.0, total - r.size.y))
	rolagem = alvo if absf(rolagem - alvo) < 0.5 else lerpf(rolagem, alvo, 0.3)
	for e in ent:
		var yy: float = r.position.y + float(e[2]) - rolagem
		var hh: float = e[3]
		if yy < r.position.y - 1.0 or yy + hh > r.end.y + 1.0:
			continue
		if e[0] == "g":
			_t(str(e[1]).to_upper(), Vector2(r.position.x + 8, yy + hh - 12), 12, c_mudo, true)
		else:
			_linha(Rect2(r.position.x, yy, r.size.x, hh - 6), items[int(e[1])], int(e[1]) == item)
	if total > r.size.y + 1.0:   # barrinha de rolagem
		var bh := maxf(40.0, r.size.y * r.size.y / total)
		var by := r.position.y + (r.size.y - bh) * (rolagem / (total - r.size.y))
		_caixa(Rect2(r.end.x + 8, by, 4, bh), Color(c_mudo, 0.5), 2)


func _rotulo(it: Dictionary) -> Array:
	# [rótulo, valor]: itens antigos com "Nome: valor" viram duas colunas
	if it.has("label"):
		return [str(it["label"]), str(it.get("value", ""))]
	var txt := str(it.get("text", ""))
	var dois := txt.find(": ")
	if dois > 0 and dois < 34 and not txt.contains("http"):
		return [txt.substr(0, dois), txt.substr(dois + 2).strip_edges()]
	return [txt, ""]


func _linha(r: Rect2, it: Dictionary, on: bool) -> void:
	var info := str(it["action"]) == "info"
	var perigo: bool = it.get("perigo", false)
	var cor_ic := c_perigo if perigo else c_acc
	var rr := mini(14, raio)
	var cy := r.get_center().y
	if on and not info:
		_caixa(r, Color(c_acc, 0.12 if claro else 0.17), rr)
		_caixa(Rect2(r.position.x, r.position.y + 12, 4, r.size.y - 24), c_acc, 2)
	var rot := _rotulo(it)
	var x := r.position.x + 18
	var icone := str(it.get("icon", ""))
	if icone != "":
		var q := Rect2(x, cy - 20, 40, 40)
		if not info:
			_caixa(q, Color(cor_ic, 0.13), mini(11, raio))
		_ico(icone, q.get_center(), 26.0 if not info else 22.0, cor_ic if not info else c_mudo)
		x += 56
	var xr := r.end.x - 20
	if it.has("toggle"):
		var lig: bool = it["toggle"]
		var sw := Rect2(xr - 54, cy - 15, 54, 30)
		_caixa(sw, c_acc if lig else Color(c_mudo, 0.35), 15 if raio > 2 else 2)
		var kx := sw.end.x - 15 if lig else sw.position.x + 15
		draw_circle(Vector2(kx, cy), 11.0, Color.WHITE if (lig or not claro) else Color("fbfcfd"), true, -1.0, true)
		xr -= 70
	elif it.get("seta", false):
		var cor_s := Color(c_tinta if on else c_mudo, 0.8)
		draw_polyline(PackedVector2Array([Vector2(xr - 8, cy - 7), Vector2(xr - 1, cy), Vector2(xr - 8, cy + 7)]), cor_s, 2.2, true)
		xr -= 26
	var valor := str(rot[1])
	if valor != "":
		var fs := 16
		var vw := minf(_tw(valor, fs, info), (xr - x) * 0.55)
		var vcor := c_tinta if info else (c_acc if on else c_mudo)
		if it.has("cor_valor"):
			vcor = it["cor_valor"]
		_t(_fit(valor, fs, vw, info), Vector2(xr - vw, cy + 6), fs, vcor, info, vw, HORIZONTAL_ALIGNMENT_RIGHT)
		xr -= vw + 18
	var cor_t := c_perigo if perigo else c_tinta
	if info:
		_t(_fit(str(rot[0]), 16, xr - x), Vector2(x, cy + 6), 16, c_mudo)
		return
	var sub := str(it.get("sub", ""))
	if sub != "":
		_t(_fit(str(rot[0]), 18, xr - x, true), Vector2(x, cy - 3), 18, cor_t, true)
		_t(_fit(sub, 14, xr - x), Vector2(x, cy + 19), 14, c_mudo)
	else:
		_t(_fit(str(rot[0]), 18, xr - x, on), Vector2(x, cy + 7), 18, cor_t, on)


func _draw_cartao(r: Rect2) -> void:
	# o cartão do perfil na janela da SkyNetwork: ícone, nome, @ID, situação e números
	_caixa(r, c_barra, maxi(0, raio - 6))
	var cx := r.get_center().x
	if not net_dados.get("conectado", false):
		var q := Rect2(cx - 52, r.position.y + 40, 104, 104)
		_caixa(q, Color(c_acc, 0.15), mini(30, raio + 6))
		_ico("skynet", q.get_center(), 70, c_acc)
		_t("SkyNetwork", Vector2(r.position.x, q.end.y + 44), 24, c_tinta, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_multi("Com a rede você vê o que os amigos estão jogando, troca mensagens e guarda os saves na nuvem.\n\nPeça o código de convite a quem cuida da rede.",
			Vector2(r.position.x + 24, q.end.y + 80), r.size.x - 48, 15, 8, c_mudo, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var eu: Dictionary = net_dados.get("eu", {})
	var av := Rect2(cx - 56, r.position.y + 30, 112, 112)
	_caixa(av.grow(5), Color(0, 0, 0, 0), mini(36, raio + 10), c_acc, 3)
	_caixa(av, Color(c_acc, 0.18), mini(32, raio + 6))
	_ico("avatar:" + _nulo(eu.get("avatar")), av.get_center(), 106, c_acc)
	var y := av.end.y + 44
	_t(_fit(_apelido(eu), 24, r.size.x - 32, true), Vector2(r.position.x, y), 24, c_tinta, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var conta := _nulo(eu.get("usuario"))
	y += 28
	if conta != "":
		_t("@" + conta, Vector2(r.position.x, y), 16, c_acc, true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_t("Código de amigo: " + _nulo(eu.get("codigo")), Vector2(r.position.x, y), 15, c_mudo, false, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# situação: pílula com a bolinha colorida
	y += 22
	var sit := "Online"
	var cor_sit := c_ok
	if not net_dados.get("online", false):
		sit = "Sem conexão"
		cor_sit = c_mudo
	elif eu.get("invisivel", false):
		sit = "Invisível"
		cor_sit = c_mudo
	var pw := _tw(sit, 14, true) + 40
	var pill := Rect2(cx - pw / 2.0, y, pw, 30)
	_caixa(pill, Color(cor_sit, 0.15), 15 if raio > 2 else 0)
	draw_circle(Vector2(pill.position.x + 16, pill.get_center().y), 5, cor_sit, true, -1.0, true)
	_t(sit, Vector2(pill.position.x + 28, pill.position.y + 20), 14, cor_sit.darkened(0.1) if claro else cor_sit, true)
	# números em 2 × 2
	y = pill.end.y + 24
	var amigos: Array = net_dados.get("amigos", [])
	var on_n := 0
	for a in amigos:
		if _nulo(a.get("status")) in ["online", "jogando"]:
			on_n += 1
	var nums := [
		["friends", str(amigos.size()), "amigos" if amigos.size() != 1 else "amigo"],
		["skynet", str(on_n), "online agora"],
		["bell", str(net_dados.get("pedidos", []).size()), "pedidos"],
		["cloud", "%d" % int(net_dados.get("pendentes", 0)) if net_dados.get("nuvem", true) else "off",
			"saves na fila" if net_dados.get("nuvem", true) else "nuvem desligada"],
	]
	var gap := 10.0
	var tw := (r.size.x - 32 - gap) / 2.0
	var fim := r.end.y - (40.0 if conta != "" else 16.0)
	var th := clampf((fim - y - gap) / 2.0, 50.0, 66.0)
	for k in 4:
		var t := Rect2(r.position.x + 16 + (k % 2) * (tw + gap), y + int(k / 2) * (th + gap), tw, th)
		_caixa(t, c_jan, mini(14, raio), c_linha, 1)
		_ico(str(nums[k][0]), Vector2(t.position.x + 26, t.get_center().y), 24, c_acc)
		_t(str(nums[k][1]), Vector2(t.position.x + 50, t.get_center().y - 2), 20, c_tinta, true)
		_t(_fit(str(nums[k][2]), 12, t.size.x - 58), Vector2(t.position.x + 50, t.get_center().y + 16), 12, c_mudo)
	if conta != "":
		var url := "%s/u/%s" % [str(net_dados.get("url", "")).replace("https://", ""), conta]
		_t(_fit(url, 13, r.size.x - 32), Vector2(r.position.x, r.end.y - 16), 13, c_mudo, false, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_dialogo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.25 if claro else 0.45))
	var w := 600.0
	var h := 270.0
	var r := Rect2((size - Vector2(w, h)) / 2.0, Vector2(w, h))
	_caixa(Rect2(r.position + Vector2(0, 14), r.size), Color(0, 0, 0, 0.15 if claro else 0.45), raio + 6)
	_caixa(r, c_jan, raio, c_linha, 1)
	var perigo: bool = dlg.get("perigo", true)
	var cor := c_perigo if perigo else c_acc
	var q := Rect2(r.position + Vector2(30, 30), Vector2(46, 46))
	_caixa(q, Color(cor, 0.15), mini(13, raio))
	_ico(str(dlg.get("icon", "info")), q.get_center(), 28, cor)
	_t(_fit(str(dlg.get("titulo", "")), 22, w - 130, true), Vector2(q.end.x + 18, q.position.y + 30), 22, c_tinta, true)
	_multi(str(dlg.get("texto", "")), Vector2(r.position.x + 30, q.end.y + 34), w - 60, 16, 3, c_mudo)
	var bw := (w - 60 - 16) / 2.0
	var nomes := ["Cancelar", str(dlg.get("sim", "Confirmar"))]
	for k in 2:
		var b := Rect2(r.position.x + 30 + k * (bw + 16), r.end.y - 30 - 54, bw, 54)
		var on := dlg_sel == k
		var cb := cor if k == 1 else c_tinta
		if on:
			_caixa(b, cb, mini(14, raio))
			_t(nomes[k], Vector2(b.position.x, b.position.y + 34), 17, c_jan if k == 0 or claro or cb.get_luminance() > 0.5 else Color.WHITE, true, bw, HORIZONTAL_ALIGNMENT_CENTER)
		else:
			_caixa(b, c_barra, mini(14, raio), c_linha, 1)
			_t(nomes[k], Vector2(b.position.x, b.position.y + 34), 17, c_tinta, false, bw, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_keyboard(r: Rect2) -> void:
	var gap := 10.0
	var kw := minf(84.0, (r.size.x - 9 * gap) / 10.0)
	var kh := minf(58.0, (r.size.y - 110 - 4 * gap) / 5.0)
	var total_w := 10 * kw + 9 * gap
	var x0 := r.position.x + (r.size.x - total_w) / 2.0
	var campo := Rect2(x0, r.position.y + 4, total_w, 64)
	_caixa(campo, c_barra, mini(14, raio), c_acc, 2)
	var mostra := ("•".repeat(kb_text.length()) if kb_mascara else kb_text)
	var piscar := "|" if int(Time.get_ticks_msec() / 500) % 2 == 0 else " "
	_t(mostra + piscar, campo.position + Vector2(22, 42), 26, c_tinta, false, total_w - 44)
	var y0 := campo.end.y + 26
	var rows := _kb_rows()
	for rr in 4:
		for c in 10:
			var rect := Rect2(x0 + c * (kw + gap), y0 + rr * (kh + gap), kw, kh)
			var on := kb_row == rr and kb_col == c
			_tecla(rect, on)
			var ch: String = rows[rr][c]
			if kb_shift and not kb_symbols:
				ch = ch.to_upper()
			_t(ch, rect.position + Vector2(0, kh * 0.66), 22, c_sobre_acc if on else c_tinta, on, kw, HORIZONTAL_ALIGNMENT_CENTER)
	for c in 5:
		var rect := Rect2(x0 + c * (2 * kw + 2 * gap), y0 + 4 * (kh + gap), 2 * kw + gap, kh)
		var on := kb_row == 4 and kb_col == c
		var label: String = KB_SPECIAL[c]
		if c == 0 and kb_shift:
			label = "MAIÚSC"
		if c == 1 and kb_symbols:
			label = "Letras"
		_tecla(rect, on, c == 4)
		_t(label, rect.position + Vector2(0, kh * 0.64), 18, c_sobre_acc if (on or c == 4) else c_tinta, true, rect.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)


func _tecla(r: Rect2, on: bool, destaque: bool = false) -> void:
	var rr := mini(10, raio)
	if on:
		_caixa(r.grow(3), Color(c_acc, 0.3), rr + 3)
		_caixa(r, c_acc, rr)
	elif destaque:
		_caixa(r, Color(c_acc, 0.75), rr)
	else:
		_caixa(r, c_barra, rr, c_linha, 1)


func _draw_grade(r: Rect2) -> void:
	var cols := GRADE_COLS
	var rows := int(ceil(grade_lista.size() / float(cols)))
	var gap := 18.0
	var cel: float = minf((r.size.x - (cols - 1) * gap) / cols, (r.size.y - 20 - (rows - 1) * gap) / maxi(1, rows))
	cel = minf(cel, 124.0)
	var gw := cols * cel + (cols - 1) * gap
	var x0 := r.position.x + (r.size.x - gw) / 2.0
	var y0 := r.position.y + (r.size.y - (rows * cel + (rows - 1) * gap)) / 2.0
	for i in grade_lista.size():
		var q := Rect2(x0 + (i % cols) * (cel + gap), y0 + int(i / cols) * (cel + gap), cel, cel)
		var id := str(grade_lista[i].get("id", ""))
		var on := i == grade_sel
		if on:
			_caixa(q.grow(7), Color(c_acc, 0.25), mini(22, raio + 6), c_acc, 3)
		elif id == grade_atual:
			_caixa(q.grow(4), Color(0, 0, 0, 0), mini(18, raio + 4), Color(c_mudo, 0.7), 2)
		var tex := _grade_tex(id)
		if tex != null:
			draw_texture_rect(tex, q, false)
		else:
			_caixa(q, Color.from_string(str(grade_lista[i].get("cor", "#4fd1ff")), CYAN), mini(14, raio))


# ---------------------------------------------------------------- 13.24: Usuários (como no PS4)

func _usr_cmd(args: Array, ok_msg: String = "") -> Dictionary:
	var out := []
	OS.execute(SKY_PERFIS, PackedStringArray(args), out)
	var d = JSON.parse_string(str(out[0]).strip_edges()) if not out.is_empty() and str(out[0]).begins_with("{") else null
	if typeof(d) != TYPE_DICTIONARY:
		status = "Não consegui ler os usuários"
		return {}
	if d.has("error"):
		status = str(d["error"])
	elif ok_msg != "":
		status = ok_msg
	if section == SECAO_USUARIOS and column == 1:
		var onde := item
		_usr_itens(d)
		item = clampi(onde, 0, maxi(0, items.size() - 1))
	return d


func _on_usr_result(data: Dictionary, sec: int) -> void:
	status = str(data.get("message", "Pronto")) if data.get("ok", false) else str(data.get("error", "Falhou"))
	if sec == SECAO_USUARIOS and section == SECAO_USUARIOS:
		var onde := item
		_usr_itens()
		item = clampi(onde, 0, maxi(0, items.size() - 1))


func _usr_itens(d: Dictionary = {}) -> void:
	if d.is_empty() or not d.has("perfis"):
		var out := []
		OS.execute(SKY_PERFIS, PackedStringArray(["listar"]), out)
		var lido = JSON.parse_string(str(out[0]).strip_edges()) if not out.is_empty() and str(out[0]).begins_with("{") else null
		d = lido if typeof(lido) == TYPE_DICTIONARY else {}
	items = []
	var atual := _nulo(d.get("atual"))
	var auto := _nulo(d.get("auto"))
	var lst: Array = d.get("perfis", [])
	var p: Dictionary = {}
	for x in lst:
		if str(x.get("id", "")) == usr_sel:
			p = x
	if usr_sel == "" or p.is_empty():
		usr_sel = ""
		for x in lst:
			var u := _nulo(x.get("usuario"))
			var desc := "jogando agora" if str(x["id"]) == atual else ("@" + u if u != "" else "usuário deste console")
			if u != "" and str(x["id"]) == atual:
				desc = "@" + u + "  ·  jogando agora"
			var avx := _nulo(x.get("avatar"))
			items.append({"text": str(x.get("nome", "")), "label": str(x.get("nome", "")), "sub": desc,
				"icon": "avatar:" + avx if avx != "" else "user", "seta": true, "value": "Jogador 1" if str(x["id"]) == atual else "",
				"action": "usr_abrir", "arg": str(x["id"]), "grupo": "Usuários deste console"})
		if lst.size() < 4:
			items.append({"text": "Criar usuário", "label": "Criar usuário", "sub": "Até 4, cada um com saves e troféus próprios",
				"icon": "plus", "seta": true, "action": "usr_criar", "grupo": "Usuários deste console"})
		items.append({"text": "Entrar automaticamente ao ligar", "label": "Entrar automaticamente ao ligar",
			"value": _usr_nome(lst, auto, "Não, perguntar"), "icon": "power", "action": "info", "grupo": "Ao ligar"})
		if atual == "convidado":
			items.append({"text": "Jogando como convidado agora", "label": "Jogando como convidado agora", "icon": "user", "action": "info", "grupo": "Ao ligar"})
		status = "Escolha um usuário para ver as opções. Até 4 usuários, cada um com saves e troféus próprios."
		return
	var u := _nulo(p.get("usuario"))
	var eu := str(p["id"]) == atual
	usr_sel_nome = str(p.get("nome", ""))
	var avp := _nulo(p.get("avatar"))
	if not eu:
		items.append({"text": "Usar como Jogador 1", "label": "Usar como Jogador 1", "icon": "pad", "action": "usr_usar", "arg": usr_sel, "grupo": "Perfil"})
	items.append({"text": "Nome", "label": "Nome", "value": str(p.get("nome", "")), "icon": "user", "seta": true, "action": "usr_renomear", "grupo": "Perfil"})
	items.append({"text": "Ícone", "label": "Ícone", "value": _nome_avatar(avp) if avp != "" else "inicial do nome",
		"icon": "avatar:" + avp if avp != "" else "palette", "seta": true, "action": "usr_icone", "grupo": "Perfil"})
	if u == "":
		items.append({"text": "ID SkyNetwork", "label": "ID SkyNetwork", "sub": "Entrar com ID e senha", "icon": "skynet", "seta": true,
			"action": "usr_conta", "grupo": "SkyNetwork"})
	else:
		items.append({"text": "ID SkyNetwork", "label": "ID SkyNetwork", "value": "@" + u, "icon": "skynet", "action": "info", "grupo": "SkyNetwork"})
	items.append({"text": "Entrar automaticamente ao ligar", "label": "Entrar automaticamente ao ligar", "toggle": auto == usr_sel,
		"icon": "power", "action": "usr_auto", "grupo": "Ao ligar"})
	if not eu:
		items.append({"text": "Excluir usuário", "label": "Excluir usuário", "sub": "Os saves ficam guardados numa pasta à parte",
			"icon": "trash", "perigo": true, "action": "usr_excluir", "grupo": "Ao ligar",
			"confirma_titulo": "Excluir %s?" % usr_sel_nome, "confirma_texto": "O usuário some do console. Os saves e troféus ficam guardados em perfis/.excluidos.",
			"confirma_sim": "Excluir"})
	status = ("Em uso agora como Jogador 1" if eu else "Usuário deste console") + \
		("  ·  conta @" + u if u != "" else "")


func _usr_nome(lst: Array, id: String, padrao: String) -> String:
	for x in lst:
		if str(x.get("id", "")) == id:
			return str(x.get("nome", id))
	return padrao


func _usr_acao(it: Dictionary) -> bool:
	match str(it["action"]):
		"usr_abrir":
			usr_sel = str(it["arg"])
			item = 0
			_usr_itens()
		"usr_criar":
			_kb_start("Nome do novo usuário", "")
			kb_mode = "usr_criar"
			kb_shift = true
		"usr_usar":
			_usr_cmd(["usar", str(it["arg"])], "Agora o Jogador 1 é este usuário")
		"usr_renomear":
			_kb_start("Nome do usuário", "")
			kb_mode = "usr_nome"
			kb_shift = true
		"usr_icone":
			grade_usr = usr_sel
			_grade_abrir()
		"usr_conta":
			net_perfil_alvo = usr_sel
			net_alvo_dupla = false
			_kb_start("ID SkyNetwork deste usuário", "")
			kb_mode = "net_conta_id_entrar"
		"usr_auto":
			var d := _usr_cmd(["listar"])
			var ligar: bool = _nulo(d.get("auto")) != usr_sel
			_usr_cmd(["auto", usr_sel if ligar else "nenhum"],
				"Ao ligar, entra direto com este usuário" if ligar else "Ao ligar, o console pergunta quem vai jogar")
		"usr_excluir":
			if it.get("confirm", false):
				var alvo := usr_sel
				usr_sel = ""
				_usr_cmd(["excluir", alvo], "Usuário excluído (os saves ficaram guardados em perfis/.excluidos)")
			else:
				it["confirm"] = true
				it["text"] = "Confirmar: excluir este usuário?  (confirme de novo)"
		_:
			return false
	return true
