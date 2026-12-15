extends SceneTree
## Quadros das animações da marca (precisa de tela: xvfb-run). ANIM_CENAS é uma lista de cenas:
##   ligar        o menu abrindo depois da tela de boot (símbolo parado → clique, balanço, SKYSTATION)
##   carregando   a tela de abertura do jogo enquanto o emulador carrega
##   desligar / reiniciar   a tela de "Desligando…" / "Reiniciando…"
##   controle / nuvem / ola  os avisos com o símbolo animado
## Grava ANIM_DIR/<cena>/0000.png… a 30 quadros por segundo durante ANIM_SEG segundos (padrão 3).
##   cp console/tests/launcher/animacoes.gd console/launcher/zz_anim.gd
##   ANIM_DIR=/tmp/anim ANIM_CENAS="ligar,desligar" xvfb-run -a -s "-screen 0 1280x720x24" godot --path console/launcher --script res://zz_anim.gd
var m
var f := 0
var fila: Array = []
var k := 0
var q := 0
var seg := 3.0
const JOGO := {"id": "teste", "title": "God of War III", "exec": "true", "dir": "/tmp", "type": "rom", "sys": "ps3"}

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for e in OS.get_environment("ANIM_CENAS").split(","):
		fila.append(e)
	if OS.get_environment("ANIM_SEG") != "":
		seg = float(OS.get_environment("ANIM_SEG"))

func _process(_d: float) -> bool:
	f += 1
	if f < 200:
		if f > 60:
			m.intro_t = 999.0
			m.quem_open = false
			m.quem_pendente = false
		return false
	if k >= fila.size():
		return true
	var cena: String = fila[k]
	var dir := OS.get_environment("ANIM_DIR") + "/" + cena
	var n := int(seg * 30.0)
	if q == 0:
		DirAccess.make_dir_recursive_absolute(dir)
		m.set_process(false)
		if OS.get_environment("ANIM_ESTILO") != "":
			m.estilo = OS.get_environment("ANIM_ESTILO")
			m._apply_theme(true)
	if q > 0:
		root.get_texture().get_image().save_png(dir + "/%04d.png" % (q - 1))
	var tt := float(q) / 30.0
	m.t = 100.0 + tt
	match cena:
		"ligar":
			m.intro_t = tt
			m.ui_alpha = clampf((tt - 2.2) / 0.8, 0.0, 1.0)
		"carregando":
			m.tr_g = JOGO
			m.running_pid = 999999
			m.launch_t = 100.0
		"desligar", "reiniciar":
			m.busy_msg = "Desligando…" if cena == "desligar" else "Reiniciando…"
			m.energia_t0 = 100.0
		"controle", "nuvem", "ola":
			if q == 0:
				var txt: String = {"controle": "Controle 1 conectado", "nuvem": "Save enviado para a nuvem", "ola": "Olá, Sky!"}[cena]
				var ic: String = {"controle": "marca-rumble", "nuvem": "marca-nuvem", "ola": "marca"}[cena]
				m._toast(txt, 99.0, ic)
			m.toast_t = 99.0
	m.queue_redraw()
	q += 1
	if q > n:
		m.running_pid = -1
		m.busy_msg = ""
		m.toast_t = 0.0
		m.intro_t = 999.0
		m.ui_alpha = 1.0
		m.set_process(true)
		q = 0
		k += 1
	return false
