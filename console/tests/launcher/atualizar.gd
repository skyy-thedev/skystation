extends SceneTree
## 13.56: Sistema → Atualizar o SkyStation confere a versão antes (na mais nova só avisa) e o Y força.
## Roda sem tela:
##   cp console/tests/launcher/atualizar.gd console/launcher/zz_upd.gd
##   godot --headless --path console/launcher --script res://zz_upd.gd
var m
var f := 0
var falhas := 0


func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)


func _ok(cond: bool, txt: String) -> void:
	print(("ok    " if cond else "FALHA ") + txt)
	if not cond:
		falhas += 1


func _ir(acao: String) -> void:
	for i in m.cats.size():
		if m.cats[i]["id"] == "sistema":
			m.cat = i
	m._sys_entrar("sobre")
	var its: Array = m.cats[m.cat]["items"]
	for j in its.size():
		if str(its[j].get("action", "")) == acao:
			m.item_sel["sistema"] = j


func _process(_d: float) -> bool:
	f += 1
	if f < 30:
		return false
	m.intro_t = 999.0
	m.version_txt = "2026.12.11 (a1c0005)\n"
	_ok(m._commit_atual() == "a1c0005", "lê o commit da versão instalada")
	m._refresh_sys_items()
	_ir("update")
	_ok(m._forcar_no_y(), "Y em cima de Atualizar força a reinstalação")
	_ok(m._rotulo_y() == "Forçar atualização", "a dica do Y muda para Forçar atualização")
	_ok(m._update_txt().contains("Y/Triângulo"), "o item mostra a dica do Y/Triângulo")
	_ir("settings:3")
	_ok(not m._forcar_no_y() and m._rotulo_y() == "Opções", "nos outros itens o Y continua sendo Opções")
	m.update_sha = "b2c3d4e"
	m._on_verificado("a1c0005", "a1c0005")
	_ok(m.busy_thread == null and m.busy_msg == "", "na versão mais nova não atualiza nada")
	_ok(m.toast_msg.begins_with("Você já tem a versão mais nova"), "avisa que já tem a versão mais nova")
	_ok(m.update_sha == "", "apaga o aviso de versão nova")
	m._on_verificado("", "a1c0005")
	_ok(m.busy_thread == null and m.toast_msg.contains("internet"), "sem internet só avisa")
	print("%d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)
	return true
