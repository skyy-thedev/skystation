extends SceneTree
## Fotos dos estilos da tela inicial (precisa de tela: xvfb-run). Cada item de CAP_ESTILOS é
## estilo[:categoria[:entrada do painel do Mosaico]]. Põe PC e SkyStore de mentira para mostrar os ícones.
##   cp console/tests/launcher/capturas.gd console/launcher/zz_cap.gd
##   CAP_DIR=/tmp/fotos CAP_ESTILOS="neon:ps2,mosaico:ps2:0" xvfb-run -a godot --path console/launcher --script res://zz_cap.gd
## CAP_STATUS=1 finge 2 controles com bateria, temperatura e o HD de jogos. As prévias da aba Temas
## (console/launcher/previas/<estilo>.webp, 960x540) saem daqui, com CAP_ESTILOS="nevoa:ps2,cinema:ps2,…".
var m
var f := 0
var fila: Array = []
func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for e in OS.get_environment("CAP_ESTILOS").split(","):
		fila.append(e)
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
	var spec: String = fila[k]   # estilo[:cat[:painel]]
	var p := spec.split(":")
	if fase == 0 and k == 0:
		var i0: int = m.cats.size() - 3
		m.cats.insert(i0, {"id": "pc", "title": "PC", "icon": "pc", "items": [m._act("Hades", "PC", "", "pc")]})
		m.cats.insert(i0 + 1, {"id": "skystore", "title": "SkyStore", "icon": "store", "items": [m._act("Vitrine", "Loja", "", "store")]})
	if fase == 0:
		m.estilo = p[0]
		m.painel_sel = -1
		m._apply_theme(true)
		if p.size() > 1:
			for i in m.cats.size():
				if m.cats[i]["id"] == p[1]:
					m.cat = i
					m.cat_smooth = float(i)
		if p.size() > 2:
			m.painel_sel = int(p[2])
	if OS.get_environment("CAP_STATUS") != "":   # controles, bateria e sensores de mentira
		m.pads = 2
		m.pad_bats = [[72, true], [14, false]]
		m.temp_c = 54
		m.skyroms_present = true
	if fase == 45:
		root.get_texture().get_image().save_png(OS.get_environment("CAP_DIR") + "/" + spec.replace(":", "_") + ".png")
	return false
