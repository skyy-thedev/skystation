extends SceneTree
## Quadros da intro da marca (precisa de tela: xvfb-run). Para cada estilo de INTRO_ESTILOS grava os
## quadros da intro inteira (INTRO_FPS por segundo) em INTRO_DIR/<estilo>/0000.png…; com INTRO_TEMPOS
## ("0.4,0.7,1.3") grava só esses instantes. Vídeo: ffmpeg -framerate 30 -i <estilo>/%04d.png intro.mp4
##   cp console/tests/launcher/intro.gd console/launcher/zz_intro.gd
##   INTRO_DIR=/tmp/intro INTRO_ESTILOS="nevoa,neon" xvfb-run -a -s "-screen 0 1280x720x24" godot --path console/launcher --script res://zz_intro.gd
var m
var f := 0
var fila: Array = []
var tempos: Array = []
var k := 0
var q := 0
var fps := 30.0
const JOGO := {"id": "teste", "title": "God of War III", "exec": "true", "dir": "/tmp", "type": "rom", "sys": "ps3"}

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for e in OS.get_environment("INTRO_ESTILOS").split(","):
		fila.append(e)
	if OS.get_environment("INTRO_FPS") != "":
		fps = float(OS.get_environment("INTRO_FPS"))
	var ts := OS.get_environment("INTRO_TEMPOS")
	if ts != "":
		for x in ts.split(","):
			tempos.append(float(x))

func _n() -> int:
	return tempos.size() if not tempos.is_empty() else int(ceil(m.Marca.DURACAO * fps)) + 1

func _tempo(i: int) -> float:
	return tempos[i] if not tempos.is_empty() else float(i) / fps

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
	var est: String = fila[k]
	var dir := OS.get_environment("INTRO_DIR") + "/" + est
	if q == 0:
		DirAccess.make_dir_recursive_absolute(dir)
		m.estilo = est
		m._apply_theme(true)
		m.set_process(false)       # o teste manda no relógio da intro
		m.tr_g = JOGO
		m.tr_kind = "intro"
	# a textura da tela mostra o que foi desenhado no quadro anterior
	if q > 0:
		root.get_texture().get_image().save_png(dir + "/%04d.png" % (q - 1))
	var i := q
	if i < _n():
		m.intro_jogo_t = _tempo(i)
		m.queue_redraw()
	q += 1
	if q > _n():
		m.tr_kind = ""
		m.set_process(true)
		q = 0
		k += 1
	return false
