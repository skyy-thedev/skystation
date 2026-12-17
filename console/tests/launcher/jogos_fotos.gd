extends SceneTree
## 11/dez: fotos de Jogos por empresa, do desfoque e da tela "quem está usando" (precisa de tela).
## Cada item de CAP é estilo:categoria[:sistema[:item|quem|painel|busca]]. Sistema também aceita explorar,
## busca e franquia/Nome, genero/Nome, tipo/portateis.
##   cp console/tests/launcher/jogos_fotos.gd console/launcher/zz_jf.gd
##   CAP_DIR=/tmp/fotos CAP="nevoa:jogos::4,nevoa:jogos:ps2,nevoa:jogos::quem" SKY_VISUAL=alto xvfb-run -a godot --path console/launcher --script res://zz_jf.gd
var m
var f := 0
var fila: Array = []
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	fila = Array(OS.get_environment("CAP").split(","))
func _process(_d: float) -> bool:
	f += 1
	if f < 200:
		if f > 60:
			m.intro_t = 999.0
			if f == 61:
				m.quem_open = false
				m.quem_pendente = false
		return false
	var k := (f - 200) / 60
	var fase := (f - 200) % 60
	if k >= fila.size():
		return true
	var p: Array = Array(fila[k].split(":"))   # estilo:cat:sys:extra
	if fase == 0:
		m.estilo = p[0]
		m._apply_theme(true)
		m.quem_open = false
		m.picker = {}
		m.panel_open = false
		m.busca_open = false
		m.busca_t = 0.0
		m.storage_data = {}
		if m.jogos_sys != "":
			m._jogos_entrar("")
		for i in m.cats.size():
			if m.cats[i]["id"] == p[1]:
				m.cat = i
				m.cat_smooth = float(i)
		if p.size() > 2 and p[2] != "":
			m._jogos_entrar(str(p[2]).replace("/", ":"))   # 17/dez: franquia/Resident Evil -> franquia:Resident Evil
		if p.size() > 3:
			match p[3]:
				"quem":
					m._quem_abrir()
				"painel":
					m._toggle_panel()
				"busca":   # 17/dez: teclado da busca aberto com "gran" digitado
					m.busca_txt = "GRAN"
					m.busca_open = true
					m.busca_sel = Vector2i(3, 2)
				"arm", "armconf", "armpasta":   # 17/dez: Armazenamento detalhado, dados do sky-jogos detalhe do repositório
					var out: Array = []
					OS.execute("python3", [ProjectSettings.globalize_path("res://../bin/sky-jogos"), "detalhe"], out)
					m.storage_data = JSON.parse_string(out[0])
					m.storage_data["apps"] = [{"nome": "Steam", "tamanho": 4.2e9, "removivel": false, "slug": ""},
						{"nome": "Doom (SkyStore)", "tamanho": 3.1e8, "removivel": true, "slug": "doom"}]
					m.st_abertos = {"ps2": true}
					m.st_sel = 4
					m.st_conf = {}
					m.st_pasta = ""
					if p[3] == "armconf":
						m._st_pedir_exclusao(m._st_linhas()[4])
						m.st_conf_sel = 1
					elif p[3] == "armpasta":
						m.st_pasta = m.home_dir.path_join("skystation/roms/ps2")
						m._st_pasta_ler()
				_:
					m.item_sel[m.cats[m.cat]["id"]] = int(p[3])
		m.item_smooth = float(m._cur_item())
	if fase == 54 and m.busca_open:
		m.busca_t = 1.0
	if fase == 55:
		root.get_texture().get_image().save_png(OS.get_environment("CAP_DIR") + "/" + fila[k].replace(":", "_") + ".png")
	return false
