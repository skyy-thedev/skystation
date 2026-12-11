extends SceneTree
## 11/dez: navegação dos estilos de fileira (L1/R1 trocam de categoria, ◀ ▶ andam nos itens) e o painel
## da direita do Mosaico. Roda sem tela:
##   cp console/tests/launcher/navegacao.gd console/launcher/zz_nav.gd
##   godot --headless --path console/launcher --script res://zz_nav.gd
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
func _process(_d: float) -> bool:
	f += 1
	if f < 5:
		return false
	m.estilo = "neon"
	for i in m.cats.size():
		if m.cats[i]["id"] == "sistema":   # sempre existe e tem vários itens, com ou sem jogos
			m.cat = i
	var c0: int = m.cat
	m.item_sel[m.cats[c0]["id"]] = 0
	m._move(Vector2i(0, 1))
	_ok(m.cat == c0, "neon: ▼ não troca mais de categoria")
	m._move(Vector2i(1, 0))
	_ok(m._cur_item() == 1, "neon: ▶ anda nos itens")
	m._trocar_cat(1)
	_ok(m.cat == c0 + 1, "neon: R1 vai para a categoria seguinte")
	m._trocar_cat(-1)
	_ok(m.cat == c0, "neon: L1 volta")
	m.estilo = "mosaico"
	m.cat = m.cats.size() - 1
	m._trocar_cat(1)
	_ok(m.painel_sel == 0, "mosaico: R1 na última categoria entra no painel")
	_ok(str(m._cur().get("title", "")) != "", "mosaico: o item em foco é o do painel: " + str(m._cur().get("title", "")))
	m._move(Vector2i(0, 1))
	_ok(m.painel_sel == 1, "mosaico: ▼ desce no painel")
	m._move(Vector2i(-1, 0))
	_ok(m.painel_sel == -1, "mosaico: ◀ volta à biblioteca")
	m.cat = c0
	m.item_sel[m.cats[c0]["id"]] = m.cats[c0]["items"].size() - 1
	m._move(Vector2i(1, 0))
	_ok(m.painel_sel == 0, "mosaico: ▶ depois da última capa entra no painel")
	var p: Array = m._painel_itens()
	m.painel_sel = p.size() - 1
	m._activate()
	_ok(m.painel_sel == -1 and m.cats[m.cat]["id"] == "sistema", "mosaico: A em Sistema abre a categoria Sistema")
	# Sistema em grupos: A entra, B sai e o foco volta ao grupo
	for i in m.cats.size():
		if m.cats[i]["id"] == "sistema":
			m.cat = i
	var grupos: Array = m.cats[m.cat]["items"]
	_ok(grupos.size() <= 9 and str(grupos[0].get("action", "")) == "grupo:perfis", "sistema: mostra os grupos (%d itens)" % grupos.size())
	m.item_sel["sistema"] = 1
	m._activate()
	_ok(m.sys_grupo == "conect" and str(m._cur().get("title", "")) == "Wi-Fi", "sistema: A em Conectividade abre Wi-Fi, Bluetooth…")
	m._sys_entrar("")
	_ok(m.sys_grupo == "" and m._cur_item() == 1, "sistema: sair volta o foco para Conectividade")
	m.estilo = "terminal"
	m.cat = c0
	m._move(Vector2i(1, 0))
	_ok(m.cat == c0 + 1, "terminal: ◀ ▶ continuam trocando de categoria")
	print("RESULTADO: tudo certo" if falhas == 0 else "RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
	return true
