extends Control
## SkyStation Launcher — interface "barra cruzada" (Fase 5.5 + 5.6)
##
## Categorias na horizontal (Sistema, Jogos, PS1, PS2, Apps, Energia) e itens na vertical,
## sobre um fundo de ondas animado por shader. Tudo é desenhado em _draw (leve: um nó só
## para a interface inteira) e os sons são sintetizados na hora (nenhum arquivo de áudio).
##
## Jogos: /opt/skystation/games e ~/skystation/games (uma pasta por jogo, com game.json).
## ROMs:  ~/skystation/roms/<sistema>, /mnt/skystation/roms/<sistema> (VM) e
##        /mnt/skyroms/<sistema> (pendrive de jogos com o rótulo SKYROMS, ou a pasta SKYROMS
##        do HD/SSD do PC — Fase 7.6, montada pelo skystation-skyroms-hd).
##
## Fase 5.6: bateria (console e controles), avisos do sky-notify, brilho e volume, saída de som,
## descanso de tela, capas automáticas, tempo de jogo + Recentes, Capturas, aviso de nova versão,
## música ambiente e modo econômico na bateria.

# ---------------------------------------------------------------- constantes

const WHITE := Color("f2f6ff")
const MUTED := Color("a9b6d8")
const DIM := Color("6d7ba3")

const TYPE_NAMES := {
	"autoral": "Original SkyStation", "retro": "Retrô", "windows": "Jogo de PC (Windows)",
	"linux": "Jogo para Linux", "ferramenta": "Ferramenta", "app": "Aplicativo",
}
const ROM_SYSTEMS := {
	"ps1": {"badge": "PS1", "name": "PlayStation", "color": "#8b7cf6",
		"exts": ["cue", "chd", "pbp", "m3u", "iso", "img", "bin"]},
	"ps2": {"badge": "PS2", "name": "PlayStation 2", "color": "#4f8cff",
		"exts": ["iso", "chd", "cso", "gz"]},
	"ps3": {"badge": "PS3", "name": "PlayStation 3", "color": "#e8eefc", "exts": []},   # lista vem do sky-ps3
	"psp": {"badge": "PSP", "name": "PlayStation Portable", "color": "#9aa7c7",
		"exts": ["iso", "cso"]},
	"snes": {"badge": "SNES", "name": "Super Nintendo", "color": "#b06cf0",
		"exts": ["sfc", "smc"]},
	"n64": {"badge": "N64", "name": "Nintendo 64", "color": "#3fbf6b",
		"exts": ["z64", "n64", "v64"]},
	# Fase 7.1
	"gc": {"badge": "GC", "name": "GameCube", "color": "#7b68ee", "icon": "discG", "exts": ["iso", "gcm", "rvz", "gcz", "ciso"]},
	"wii": {"badge": "Wii", "name": "Nintendo Wii", "color": "#7fd4ff", "icon": "discW", "exts": ["iso", "wbfs", "rvz", "gcz", "ciso", "wad"]},
	"x360": {"badge": "360", "name": "Xbox 360", "color": "#8fd14f", "icon": "discX", "exts": ["iso", "zar", "xex"]},
	"nds": {"badge": "DS", "name": "Nintendo DS", "color": "#c9d2e6", "icon": "cartD", "exts": ["nds", "dsi"]},
	"3ds": {"badge": "3DS", "name": "Nintendo 3DS", "color": "#ff6b6b", "icon": "cart3", "exts": ["3ds", "cci", "cxi", "3dsx"]},
	"gba": {"badge": "GBA", "name": "Game Boy Advance", "color": "#9d7bff", "icon": "cartA", "exts": ["gba"]},
	"gb": {"badge": "GB", "name": "Game Boy / Color", "color": "#9bbc0f", "icon": "cartB", "exts": ["gb", "gbc"]},
	"nes": {"badge": "NES", "name": "Nintendinho (NES)", "color": "#e0483e", "icon": "cartN", "exts": ["nes"]},
	"md": {"badge": "MD", "name": "Mega Drive", "color": "#4a90d9", "icon": "cartM", "exts": ["md", "gen", "smd", "bin"]},
	# Fase 13 (PS4 e Wii U também em pasta: _scan_dirs)
	"ps4": {"badge": "PS4", "name": "PlayStation 4", "color": "#5b8cff", "icon": "disc4", "exts": []},
	"switch": {"badge": "NX", "name": "Nintendo Switch", "color": "#ff5a5a", "icon": "cartNX", "exts": ["nsp", "xci"]},
	"wiiu": {"badge": "Wii U", "name": "Nintendo Wii U", "color": "#3fb7e8", "icon": "discU", "exts": ["wua", "wud", "wux", "rpx"]},
	"vita": {"badge": "Vita", "name": "PS Vita", "color": "#4f7cff", "icon": "vita", "exts": ["vpk", "zip"]},
	"xbox": {"badge": "Xbox", "name": "Xbox", "color": "#6ccf3f", "icon": "discXB", "exts": ["iso", "xiso"]},
	"dc": {"badge": "DC", "name": "Dreamcast", "color": "#ff8a3d", "icon": "discD", "exts": ["chd", "gdi", "cdi", "cue"]},
	"saturn": {"badge": "SAT", "name": "Sega Saturn", "color": "#a0a8ff", "icon": "discS", "exts": ["chd", "cue", "ccd", "m3u"]},
}
const EXTRA_SYS := ["gc", "wii", "x360", "nds", "3ds", "gba", "gb", "nes", "md",
	"ps4", "switch", "wiiu", "vita", "xbox", "dc", "saturn"]
const DIR_SYS := ["ps4", "wiiu"]  # Fase 13: o jogo pode ser uma pasta (PS4: eboot.bin; Wii U: code/*.rpx)
const ROM_BASES := ["/mnt/skyroms", "/mnt/skystation/roms"]  # + ~/skystation/roms

# Paletas do fundo: [topo, base, cor da onda, destaque]
const THEMES := {
	"noite": ["Noite", Color("040817"), Color("0d1a4a"), Color("6fc8ff"), Color("4fd1ff")],
	"oceano": ["Oceano", Color("021320"), Color("0b4a78"), Color("7fe3ff"), Color("5fdcff")],
	"aurora": ["Aurora", Color("02140f"), Color("0b4f45"), Color("8dffd2"), Color("54f0b8")],
	"crepusculo": ["Crepúsculo", Color("120518"), Color("4a1650"), Color("ffa4e0"), Color("ff7ad0")],
	"brasa": ["Brasa", Color("160604"), Color("5a1a0c"), Color("ffb27a"), Color("ff9a52")],
	"grafite": ["Grafite", Color("0a0b0e"), Color("2c3039"), Color("dfe6f5"), Color("cfd8ea")],
}
const THEME_ORDER := ["auto", "noite", "oceano", "aurora", "crepusculo", "brasa", "grafite"]

const INTRO_LEN := 3.4
const LOGO_BOOT_LARG := 300.0   # largura em pixels reais do símbolo na tela de boot (= system/plymouth/skystation/logo.png)
const MONTHS := ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]
const WEEKDAYS := ["dom", "seg", "ter", "qua", "qui", "sex", "sáb"]

const BG_SHADER := """
shader_type canvas_item;
uniform vec3 col_top : source_color = vec3(0.016, 0.031, 0.09);
uniform vec3 col_bot : source_color = vec3(0.05, 0.10, 0.29);
uniform vec3 wave_col : source_color = vec3(0.44, 0.78, 1.0);
uniform float intensity = 1.0;
uniform float sparkle = 1.0;
uniform int strands = 9;
uniform float aspect = 1.7778;
uniform float res_scale = 1.0;   // fração da resolução da tela em que as ondas são desenhadas

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Altura da onda em x (0..1): duas senoides lentas que se cruzam.
float wave_y(float x, float t, float k) {
	return 0.60
		+ 0.075 * sin(x * 4.1 + t * 0.55 + k * 0.9)
		+ 0.035 * sin(x * 9.3 - t * 0.83 + k * 2.1)
		+ 0.020 * sin(x * 17.0 + t * 1.30 - k * 1.3);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 col = mix(col_top, col_bot, smoothstep(0.0, 1.0, uv.y));

	// brilho difuso atrás da onda
	float base = wave_y(uv.x, t * 0.7, 0.0);
	col += wave_col * 0.10 * exp(-pow((uv.y - base) * 4.0, 2.0)) * intensity;
	// "lençol": área macia entre dois fios da onda
	float a = wave_y(uv.x, t, 0.0);
	float b = wave_y(uv.x, t * 0.9, 3.0) + 0.05;
	float lo = min(a, b);
	float hi = max(a, b);
	float sheet = smoothstep(lo - 0.004, lo + 0.03, uv.y) * (1.0 - smoothstep(hi - 0.03, hi + 0.004, uv.y));
	col += wave_col * 0.10 * sheet * intensity;

	// fios: cada um é uma interpolação torcida entre as duas bordas
	float lines = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i >= strands) { break; }
		float f = float(i) / max(float(strands - 1), 1.0);
		float twist = 0.5 + 0.5 * sin(uv.x * 3.0 + t * 0.4 + f * 6.2831);
		float y = mix(a, b, mix(f, twist, 0.55));
		float d = abs(uv.y - y) * 720.0;          // distância em "pixels" (720p)
		lines += exp(-d * d * 0.35) * (0.55 + 0.45 * sin(uv.x * 6.0 + f * 9.0 - t));
	}
	col += wave_col * lines * 0.20 * intensity;

	// partículas subindo devagar
	vec2 g = vec2(uv.x * aspect, uv.y + t * 0.012) * vec2(26.0, 26.0);
	vec2 id = floor(g);
	float h = hash(id);
	vec2 c = fract(g) - vec2(0.5) - (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.6;
	float sp = step(0.93, h) * exp(-dot(c, c) * 140.0) * (0.45 + 0.55 * sin(t * 1.7 + h * 50.0));
	// em resolução reduzida o ponto ocupa um pixel inteiro e cresce ao ampliar: mais discreto para compensar
	col += mix(vec3(1.0), wave_col, 0.4) * sp * 0.65 * sparkle * mix(0.45, 1.0, res_scale);

	// vinheta
	vec2 v = (uv - 0.5) * vec2(1.15, 1.0);
	col *= mix(0.62, 1.0, smoothstep(0.95, 0.25, length(v)));
	COLOR = vec4(col, 1.0);
}
"""

# ---------------------------------------------------------------- estado

var cats: Array = []          # [{id, title, icon, items: [...]}]
var cat: int = 1
var cat_smooth: float = 1.0
var item_sel: Dictionary = {}     # id da categoria -> item selecionado
var item_smooth: float = 0.0

var games: Array = []
var running_pid: int = -1
var running_title: String = ""
var cooldown: float = 0.0
var hold_dir: Vector2i = Vector2i.ZERO
var hold_t: float = 0.0

var panel_open: bool = false
var panel_t: float = 0.0
var panel_sel: int = 0
var panel_items: Array = []
# 13.39: seletor estilo PlayStation — uma opção com vários valores abre uma lista (▲▼ escolhe, X confirma,
# O volta) em vez de trocar a cada aperto. {title, opts: [[rótulo, valor]], sel, cur, cb}
var picker: Dictionary = {}
var picker_t: float = 0.0

var settings: Control = null
var home_dir: String = OS.get_environment("HOME")
var conf_dir: String = home_dir + "/.config/skystation"
var run_dir: String = OS.get_environment("XDG_RUNTIME_DIR") + "/skystation"
# 11.7: com a Medição de desempenho ligada, o menu anota o próprio FPS a cada segundo (sky-sysmon lê)
var bench_menu: bool = false
var bench_quadros: int = 0
var bench_t: float = 0.0
var bench_pior: float = 0.0
var net: Dictionary = {}        # Fase 10: o que o sky-net sabe da SkyNetwork (net.json)
var net_sig: String = ""        # para só refazer o menu quando algo mudou de verdade
var pc_sig: String = ""         # 13.27: jogos de PC (Steam/Epic do HD) — refaz quando as bibliotecas mudam
var pc_sync := false
var avatar_cache: Dictionary = {}   # Fase 10.5: id do ícone de perfil -> textura (ou null se não existe)

var t: float = 0.0
var intro_t: float = 0.0
var ui_alpha: float = 0.0
var toast_msg: String = ""
var toast_t: float = 0.0
var busy_msg: String = ""
var busy_thread: Thread = null
# Fase 13.1: instalação de jogos compactados (sky-instalar), com a tela "Instalando" no estilo do PS
var inst: Dictionary = {}          # o que o sky-instalar escreveu em instalando.json
# Fase 12 (etapa 2): SkyStore no console (sky-store listar/instalar/remover)
var loja: Dictionary = {}          # última resposta do "sky-store listar"
var loja_at: float = 4.0           # quando buscar a vitrine de novo
var loja_busy: bool = false
var job_tool: String = "sky-jogos"
var inst_pid: int = -1
var inst_open: bool = false        # tela cheia aberta (B/A manda para segundo plano)
var inst_poll_at: float = 0.0
var inst_scan_at: float = 20.0     # procura compactados novos de tempos em tempos (cópia que terminou depois)
var inst_shown: float = 0.0        # para a barra andar suave
var quit_at: float = -1.0

var theme_key: String = "auto"
# Design 2.0 (dez/2026): o estilo da tela inicial (estilos.gd). "ps3" é a XMB original, guardada como tema.
const Estilos = preload("res://estilos.gd")
const Marca = preload("res://marca.gd")   # 15/dez: marca do SkyStation e intro antes de abrir jogo
# 11/dez: desfoque gaussiano atrás das janelas por cima do menu ("quem está usando", Y, avisos, troféus…).
# Um ColorRect lê o que já foi desenhado na tela e borra; a camada de cima desenha a janela nítida.
const DESFOQUE_SHADER := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float forca = 0.0;     // 0 = nítido, 1 = desfoque inteiro
uniform float raio = 9.0;      // em pixels (tela 1280x720)
uniform vec4 tinta : source_color = vec4(0.02, 0.03, 0.08, 0.45);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * raio * forca;
	float lod = 1.6 * forca;
	vec3 soma = textureLod(tela, SCREEN_UV, lod).rgb * 0.16;
	float peso = 0.16;
	// dois anéis de 8 amostras: pesos de uma gaussiana (sigma ~ raio/2)
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.785398 + 0.3927;
		vec2 d = vec2(cos(ang), sin(ang));
		soma += textureLod(tela, SCREEN_UV + d * px, lod).rgb * 0.075;
		soma += textureLod(tela, SCREEN_UV + d * px * 2.1, lod).rgb * 0.03;
		peso += 0.105;
	}
	vec3 cor = soma / peso;
	COLOR = vec4(mix(cor, tinta.rgb, tinta.a * forca), forca);
}
"""
const CORES := [["Padrão do estilo", ""], ["Céu SkyStation", "4fd3ff"], ["Pulso SkyStation", "3d2bff"], ["Ciano", "22d3ee"], ["Âmbar", "ffb020"], ["Lima", "c6f432"],
	["Magenta", "ff4fd8"], ["Violeta", "8b5cf6"], ["Laranja", "ff7a1a"], ["Vermelho", "e8361f"], ["Branco", "f2f6ff"]]
var estilo: String = Estilos.PADRAO
var _cv: CanvasItem = self   # onde _icon/_rrect/_text desenham (outra tela pode emprestar os ícones)
var cor_key: String = ""         # cor de destaque escolhida ("" = a do estilo)
var est = null
var palette: Array = []
var accent: Color = Color("4fd1ff")
var sounds_on: bool = true
var low_gfx: bool = false
# 13.45: modo leve — ondas paradas, sem brilhos, sem sons/música, papel de parede animado parado, 30 FPS
# e as texturas da SkyStore soltas durante o jogo: mais CPU, GPU e RAM para o jogo.
var modo_leve: bool = false

var bg: TextureRect        # o fundo de ondas, já ampliado para a tela
var bg_vp: SubViewport     # onde as ondas são desenhadas, em resolução reduzida (desempenho)
# 13.40: papel de parede (imagem ou vídeo das pastas "wallpapers" do HD) no lugar das ondas
var fundo: Dictionary = {}            # {arquivo, pronto, tipo: imagem|video}; vazio = ondas
var fundo_video: VideoStreamPlayer = null
var bg_escala: float = 0.5
var bg_quadro: int = 0
# Transição de abrir/fechar jogo (estilo PS5): a capa cresce até o centro, a tela escurece com a arte do jogo,
# o jogo abre; ao fechar, a capa volta para o lugar dela e o menu reaparece.
const TR_ABRIR := 0.55
const TR_FECHAR := 0.65
var abrindo: Dictionary = {}       # 13.16: o que o sky-emu diz que está fazendo (abrindo.json)
var abrindo_at: float = 0.0
const LOJA_ICONES := ["sun", "pad", "apps", "gauge", "pc", "check"]   # 17/dez: ícone de cada aba da SkyStore
const SPLASH_ANIMADO := 25.0    # teto: segundos de abertura animada se a janela do jogo nunca tomar o foco
# 17/dez: a abertura fica animada até a janela do jogo aparecer por cima (o launcher perde o foco). Depois de
# FOCO_DORME segundos sem foco o menu dorme; quando o foco volta (jogo fechado, Home) ele acorda na hora.
const FOCO_DORME := 0.8
const INTRO_CARREGA := 0.35   # segundos de intro antes de o jogo começar a carregar
var sem_foco_t: float = -1.0
var tr_kind: String = ""        # "abrir" | "fechar" | "intro"
var marca                       # marca.gd: intro animada com o símbolo S·S (o controle)
var energia_t0: float = 0.0     # quando "Desligando…"/"Reiniciando…" começou (animação do símbolo)
var intro_jogo_t: float = -1.0  # tempo da intro em curso (-1 = nenhuma); continua depois que o jogo começa a abrir
var tr_t: float = 0.0
var tr_g: Dictionary = {}
var tr_from: Rect2 = Rect2()
var tr_art: Texture2D = null
var sel_rect: Rect2 = Rect2()   # onde a capa do item selecionado foi desenhada no último quadro
var launch_t: float = 0.0
var splash_dormindo: bool = false
# SkyStore em tela cheia (vitrine estilo loja de console)
const LOJA_ABAS := ["Destaques", "Jogos", "Apps", "Emuladores", "PC", "Instalados"]   # 13.18: Emuladores; 13.32: PC
const LOJA_CORES := {"app": "2b6cb0", "jogo": "9b2c2c", "tema": "6b46c1", "emulador": "2f855a", "pc": "1f3b57"}
const LOJA_TIPOS := {"app": "App", "jogo": "Jogo", "tema": "Tema", "emulador": "Emulador", "pc": "PC"}
var store_open: bool = false
var store_t: float = 0.0
var store_tab: int = 0
var store_row: int = 0          # Destaques: 0 = banner, 1 = fileira de baixo
var store_sel: int = 0
var store_hero: int = 0
var store_hero_t: float = 0.0
var store_det: String = ""      # slug aberto na página do item ("" = vitrine)
var store_det_ult: String = ""  # o último aberto (para a página sumir suavemente)
var store_det_t: float = 0.0
var store_btn: int = 0
var store_confirm: bool = false
var store_scroll: float = 0.0
var store_hold: Vector2i = Vector2i.ZERO
var store_hold_t: float = 0.0
var store_tex: Dictionary = {}  # caminho da capa → textura
var store_job: String = ""      # slug baixando agora
var job_p: float = -1.0
var store_quieto_t: float = 0.0   # há quanto tempo nada muda na loja (parada = não redesenha)
var store_economia: bool = false
var menu_economia: bool = false   # 13.51: modo leve com o menu parado: só redesenha 1x por segundo
var leve_quieto_t: float = 0.0
var leve_redraw_t: float = 0.0
var bg_mat: ShaderMaterial
var font: Font
var font_bold: Font
var players: Dictionary = {}
var sfx: Dictionary = {}
var styles: Dictionary = {}
var glow_tex: GradientTexture2D
var side_tex: GradientTexture2D

var status_t: float = 0.0
var wifi_q: int = -1
var pads: int = 0
var disk_txt: String = ""
var version_txt: String = ""
var skyroms_present: bool = false
var skyroms_nome: String = "pendrive SKYROMS"   # Fase 7.6: ou "HD (pasta SKYROMS)"
var skyroms_rw: bool = true                     # HD do Windows hibernado: só leitura
var skyroms_hd: bool = false

# Fase 5.6
const SKY_BIN := "/opt/skystation/bin"
const IDLE_DIM := 300.0          # 5 min parado no menu: escurece
const IDLE_OFF_BAT := 1200.0     # 20 min na bateria: desliga
const IDLE_OFF_AC := 3600.0      # 60 min na tomada: desliga
var sounds_dir: String = ""
var bat_cap: int = -1
var bat_charging: bool = false
var on_battery: bool = false
var pad_bats: Array = []         # [[capacidade, carregando]]
var temp_c: int = -1
var events_pos: int = -1
var reload_at: float = -1.0
var covers_at: float = 6.0
var covers_busy: bool = false
# Fase 9.1: ficha e arte de fundo do jogo (sky-fichas baixa; aparecem ao parar num jogo, como no PS4)
var fichas_dir: String = home_dir + "/.cache/skystation/fichas/"
var fichas_busy: bool = false
var fichas_at: float = -1.0
var ficha_cache: Dictionary = {}     # id do jogo -> ficha (Dictionary; vazio = sem ficha)
var hover_id: String = ""
var hover_t: float = 0.0
var art_tex: Texture2D = null        # arte que está entrando
var art_a: float = 0.0
var art_prev: Texture2D = null       # arte que está saindo
var art_prev_a: float = 0.0
var art_for: String = ""
var art_is_cover: bool = false
var ficha_on: Dictionary = {}
var ficha_on_game: Dictionary = {}
var ficha_a: float = 0.0
var shade_h: GradientTexture2D
var shade_v: GradientTexture2D
var arq_re: RegEx = null
const ARTE_ESPERA := 1.0             # segundos parado num jogo até a arte entrar
var playtime: Dictionary = {}
var shots: Array = []            # caminhos das capturas (mais nova primeiro)
var viewer_open: bool = false
var viewer_idx: int = 0
var viewer_tex: Texture2D = null
var shot_trof: Dictionary = {}   # 11/dez: captura (nome do arquivo) -> troféus ganhos naquela hora
var trof_open: bool = false      # 11/dez: janela Troféus (nível, estrelas, ranking, fotos)
var trof_t: float = 0.0
var trof_sel: int = 0            # foto em foco na faixa de baixo
var trof_thumbs: Dictionary = {}
var slider_kind: String = ""     # "", "volume", "brilho"
var slider_val: int = 0
var slider_t: float = 0.0
var idle_t: float = 0.0
var dimmed: bool = false
var dim_t: float = 0.0
var saved_brightness: int = -1
var off_countdown: float = -1.0
var music: AudioStreamPlayer = null
var music_on: bool = true
var audio_out_txt: String = ""
var update_sha: String = ""
var upd_pct: float = -1.0    # 13.56: andamento da atualização (0–100) vindo do script; -1 = sem barra
var upd_bar: float = 0.0     # o que a barra mostra (anda suave até upd_pct)
var update_check_at: float = 20.0
var bg_threads: Array = []
var toast_icon: String = ""
var toast_ini: float = 0.0     # quando o aviso apareceu (o símbolo animado dos avisos "marca-*" usa)

# Fase 5.7
var disk_detail: String = ""
var recv_open: bool = false      # tela "Central web" aberta (o serviço roda em segundo plano, Fase 7.0)
var recv_poll: float = 0.0
var central: Dictionary = {}     # estado do serviço: ip, pin, qr, recebendo, log
var central_on: bool = false
var storage_data: Dictionary = {}   # tela Armazenamento (vazio = fechada)
# 17/dez: Armazenamento detalhado, como "Adicionar ou remover programas": plataformas abrem a lista dos jogos
var st_sel: int = 0
var st_rol: float = 0.0
var st_abertos: Dictionary = {}     # id da plataforma (ou "apps") -> aberta
var st_conf: Dictionary = {}        # confirmação de exclusão aberta: {nome, tamanho, tipo, alvo}
var st_conf_sel: int = 0            # 0 = Cancelar (padrão), 1 = Apagar
var st_pasta: String = ""           # janela de pasta: "" = fechada, "*" = lista das pastas de jogos
var st_pasta_itens: Array = []
var st_pasta_sel: int = 0
var job_thread: Thread = null
var job_cancel_hint: bool = false
var confirm_delete: bool = false
# Fase 8.1: central de notificações (touchpad de cima para baixo, como no Android)
var notif_open: bool = false
var notif_t: float = 0.0
var notif_sel: int = 0
var notif_list: Array = []
var notif_scroll: float = 0.0
const NOTIF_ICONS := {"central": "download", "controle": "pad", "usb": "usb", "pendrive": "drive", "jogo": "disc",
	"disco": "disc", "tv": "monitor", "trofeu": "trophy", "bateria": "battery", "energia": "battery", "calor": "thermo"}


# ---------------------------------------------------------------- ciclo de vida

func _ready() -> void:
	get_window().focus_exited.connect(_on_foco_saiu)
	get_window().focus_entered.connect(_on_foco_voltou)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN   # console: o ponteiro só aparece nos apps que usam mouse
	bench_menu = _fps_on()
	_setup_actions()
	font = ThemeDB.fallback_font
	var fv := FontVariation.new()
	fv.base_font = font
	fv.variation_embolden = 0.6
	font_bold = fv

	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	modo_leve = FileAccess.file_exists(conf_dir + "/modo-leve")
	low_gfx = OS.get_environment("LIBGL_ALWAYS_SOFTWARE") == "1" or adapter.contains("llvmpipe") \
		or adapter.contains("softpipe") or FileAccess.file_exists(conf_dir + "/visual.leve") or modo_leve
	if OS.get_environment("SKY_VISUAL") == "alto":
		low_gfx = false
	if low_gfx:
		Engine.max_fps = 30

	# 20/nov: o fundo de ondas custava ~75% de cada quadro (16 FPS com ele, 65 sem, no teste em software).
	# Agora ele é desenhado numa tela interna com metade da resolução (1/4 dos pixels) e esticado com
	# filtro suave: as ondas são macias, então a diferença não aparece, e a placa de vídeo folga.
	var sh := Shader.new()
	sh.code = BG_SHADER
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = sh
	bg_escala = 0.4 if low_gfx else 0.5
	if OS.get_environment("SKY_FUNDO_ESCALA") != "":
		bg_escala = clampf(OS.get_environment("SKY_FUNDO_ESCALA").to_float(), 0.2, 1.0)
	bg_vp = SubViewport.new()
	bg_vp.disable_3d = true
	bg_vp.transparent_bg = false
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ondas := ColorRect.new()
	ondas.set_anchors_preset(Control.PRESET_FULL_RECT)
	ondas.material = bg_mat
	bg_vp.add_child(ondas)
	add_child(bg_vp)
	bg = TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true  # a interface (desenhada em _draw) fica por cima do fundo
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.texture = bg_vp.get_texture()
	add_child(bg)
	_ajusta_fundo()
	get_viewport().size_changed.connect(_ajusta_fundo)
	var fj = JSON.parse_string(_read_text(conf_dir + "/fundo", "{}"))
	if typeof(fj) == TYPE_DICTIONARY and str(fj.get("pronto", "")) != "":
		_fundo_aplicar(fj)
	bg_mat.set_shader_parameter("strands", 5 if low_gfx else 11)
	bg_mat.set_shader_parameter("sparkle", 0.0 if low_gfx else 1.0)

	_cria_desfoque()

	sounds_on = not FileAccess.file_exists(conf_dir + "/sons.off")
	theme_key = _read_text(conf_dir + "/tema", "auto")
	if not THEME_ORDER.has(theme_key):
		theme_key = "auto"
	estilo = _read_text(conf_dir + "/estilo", Estilos.PADRAO).strip_edges()
	if estilo == "linha":
		estilo = "cinema"   # 11/dez: o Linha virou o Cinema (o Pôster saiu e cai no padrão)
	if not Estilos.LISTA.has(estilo):
		estilo = Estilos.PADRAO
	cor_key = _read_text(conf_dir + "/cor", "").strip_edges()
	est = Estilos.new(self)
	marca = Marca.new(self)
	_apply_theme(true)
	_apply_tv_scale()
	_make_glow()
	sounds_dir = ProjectSettings.globalize_path("res://").path_join("../sounds").simplify_path()
	_make_sounds()
	_make_music()
	_load_state()
	_sky_json("sky-perfis", ["inicio"])   # 13.21: o Jogador 2 é escolhido de novo a cada vez que liga
	quem_pendente = true
	Input.joy_connection_changed.connect(_on_joy_mudou)   # 13.24: 2º controle ligado → "quem está usando?"
	_reload_games()
	_refresh_status()
	version_txt = _read_text("/opt/skystation/VERSION", "")
	_bg(_run_json.bind(SKY_BIN + "/sky-config", ["audio", "list"]), _on_audio)
	if FileAccess.file_exists(conf_dir + "/intro.off"):
		intro_t = INTRO_LEN
	else:
		_play("chime")


var desfoque: ColorRect = null
var desfoque_mat: ShaderMaterial = null
var camada: Control = null   # as janelas por cima do desfoque


func _cria_desfoque() -> void:
	var sh := Shader.new()
	sh.code = DESFOQUE_SHADER
	desfoque_mat = ShaderMaterial.new()
	desfoque_mat.shader = sh
	desfoque = ColorRect.new()
	desfoque.set_anchors_preset(Control.PRESET_FULL_RECT)
	desfoque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desfoque.material = desfoque_mat
	desfoque.visible = false
	add_child(desfoque)
	camada = Control.new()
	camada.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.draw.connect(_draw_camada)
	add_child(camada)


func _janela_t() -> float:
	# o quanto há de janela aberta por cima do menu (0 a 1): é o quanto o fundo borra
	if running_pid != -1 or ui_alpha <= 0.0:
		return 0.0
	var v: float = maxf(maxf(quem_t, picker_t if not picker.is_empty() else 0.0), maxf(notif_t, trof_t))
	v = maxf(v, panel_t)
	if busy_msg != "" and not (store_open and job_tool == "sky-store"):
		v = 1.0
	return clampf(v, 0.0, 1.0)


func _draw_camada() -> void:
	var w := size.x
	var h := size.y
	if running_pid != -1 or ui_alpha <= 0.0:
		return
	if (settings != null and settings.visible) or (hub != null and hub.visible):
		return
	_cv = camada
	if not (viewer_open or recv_open or not storage_data.is_empty()):
		if store_t < 1.0:
			if panel_t > 0.0:
				_draw_panel(w, h)
			if picker_t > 0.0 and not picker.is_empty():
				_draw_picker(w, h)
		if trof_t > 0.0:
			_draw_trof(w, h)
	if notif_t > 0.0:
		_draw_notifs(w, h)
	if quem_t > 0.0:
		_draw_quem(w, h)
	if busy_msg != "" and not (store_open and job_tool == "sky-store"):
		_draw_busy(w, h)
	_cv = self


func _ajusta_fundo() -> void:
	# a tela interna acompanha a janela (TV 1080p → ondas em 960x540)
	if bg_vp == null:
		return
	var real := Vector2(DisplayServer.window_get_size())
	if real.x < 2.0:
		real = size
	bg_vp.size = Vector2i(maxi(64, int(real.x * bg_escala)), maxi(36, int(real.y * bg_escala)))
	bg_mat.set_shader_parameter("res_scale", bg_escala)


func _exit_tree() -> void:
	update_stop = true
	if busy_thread != null and busy_thread.is_started():
		busy_thread.wait_to_finish()
	for th in bg_threads + [job_thread]:
		if th != null and th.is_started():
			th.wait_to_finish()


func _process(delta: float) -> void:
	t += delta
	if bench_menu and running_pid == -1:
		bench_quadros += 1
		bench_t += delta
		bench_pior = max(bench_pior, delta)
		if bench_t >= 1.0:
			_write_text(run_dir + "/menu.fps", "%.1f %.1f" % [bench_quadros / bench_t, bench_pior * 1000.0])
			bench_quadros = 0
			bench_t = 0.0
			bench_pior = 0.0
	if running_pid != -1:
		# 13.16: instalação/preparação na 1ª abertura (Vita etc.): enquanto o sky-emu der notícias, a tela de
		# abertura fica acordada mostrando a etapa e a barra, para ninguém fechar achando que travou.
		if t >= abrindo_at:
			abrindo_at = t + 0.5
			var txt := _read_text(run_dir + "/abrindo.json", "")
			var d = JSON.parse_string(txt) if txt.begins_with("{") else null
			var fresco := typeof(d) == TYPE_DICTIONARY and Time.get_unix_time_from_system() - float(d.get("t", 0)) < 20.0
			abrindo = d if fresco else {}
			if fresco and splash_dormindo:
				splash_dormindo = false
				OS.low_processor_usage_mode = false
				Engine.max_fps = 30
		if intro_jogo_t >= 0.0:
			intro_jogo_t += delta
			if intro_jogo_t >= Marca.DURACAO:
				intro_jogo_t = -1.0
		if not OS.is_process_running(running_pid):
			intro_jogo_t = -1.0
			_on_game_closed()
		elif tr_kind == "abrir":
			# 17/dez: o jogo já está carregando enquanto a capa cresce até o centro (sem esperar a animação)
			tr_t += delta
			queue_redraw()
			if tr_t >= TR_ABRIR or modo_leve:
				tr_kind = ""
				_esconder_menu_atras()
		elif not splash_dormindo:
			var coberto := sem_foco_t >= 0.0 and t - sem_foco_t >= FOCO_DORME and abrindo.is_empty()
			if not coberto and (t - launch_t < (2.0 if modo_leve else SPLASH_ANIMADO) or not abrindo.is_empty()):   # 13.51: leve dorme logo
				queue_redraw()   # abertura animada enquanto o emulador carrega
			else:
				splash_dormindo = true
				OS.low_processor_usage_mode = true
				Engine.max_fps = 4
		return  # enquanto o jogo roda, o launcher praticamente dorme

	if quit_at > 0.0 and t >= quit_at:
		get_tree().quit()  # sessão termina com código 0: o login automático reabre o console
		return

	intro_t += delta
	ui_alpha = clamp((intro_t - 2.2) / 0.8, 0.0, 1.0)
	if intro_t < 2.0:   # depois da abertura esses valores não mudam: não reenviar a cada quadro
		bg_mat.set_shader_parameter("intensity", clamp(intro_t / 1.6, 0.0, 1.0))
		bg_mat.set_shader_parameter("aspect", size.x / max(size.y, 1.0))
	# As ondas andam devagar: recalculadas em quadros alternados (30 vezes por segundo), enquanto o menu
	# segue a 60. Quadro sem recálculo reaproveita a imagem anterior da tela interna.
	bg_quadro += 1
	# Design 2.0: os estilos novos cobrem as ondas com o próprio fundo; elas só andam atrás das telas
	# que ainda usam as ondas (Configurações, SkyNetwork) e na abertura
	var ondas_vis := estilo == "ps3" or ui_alpha < 1.0 or (settings != null and settings.visible) or (hub != null and hub.visible)
	var modo := SubViewport.UPDATE_ONCE if bg_quadro % 2 == 0 and store_t < 1.0 and fundo.is_empty() and not modo_leve \
		and ondas_vis else SubViewport.UPDATE_DISABLED   # com a SkyStore cobrindo a tela (ou papel de parede), as ondas param
	if modo != SubViewport.UPDATE_DISABLED or bg_vp.render_target_update_mode != modo:
		bg_vp.render_target_update_mode = modo   # reatribuir o mesmo valor também pede um quadro novo

	status_t -= delta
	if status_t <= 0.0:
		_refresh_status()
	_poll_events()
	if reload_at > 0.0 and t >= reload_at:
		reload_at = -1.0
		_reload_games()
	if covers_at > 0.0 and t >= covers_at:
		covers_at = -1.0
		_fetch_covers()
	if fichas_at > 0.0 and t >= fichas_at and not covers_busy:
		fichas_at = -1.0
		_fetch_fichas()
	_tick_art(delta)
	if update_check_at > 0.0 and t >= update_check_at:
		update_check_at = t + 6.0 * 3600.0
		_check_update()
	_tick_music(delta)
	_tick_idle(delta)
	slider_t = move_toward(slider_t, 1.0 if slider_kind != "" else 0.0, delta * (999.0 if modo_leve else 8.0))

	if toast_t > 0.0:
		toast_t -= delta
	_tick_install(delta)
	if t >= loja_at and not loja_busy and running_pid == -1:
		_loja_refresh()
	_store_economia()
	_menu_economia(delta)
	if not store_economia and not menu_economia:
		queue_redraw()
	elif menu_economia:
		leve_redraw_t += delta
		if leve_redraw_t >= 1.0:       # relógio, avisos e downloads continuam atualizando
			leve_redraw_t = 0.0
			queue_redraw()
	if tr_kind != "":
		tr_t += delta
		if tr_kind == "intro":
			intro_jogo_t = tr_t
			# A ou B pula direto para o momento em que o jogo abre
			if tr_t > 0.2 and (Input.is_action_just_pressed("sky_accept") or Input.is_action_just_pressed("sky_back")):
				tr_t = Marca.LANCA
				intro_jogo_t = maxf(intro_jogo_t, 2.15)   # e já começa a sair
			# 17/dez: o jogo começa a carregar logo que o fundo da intro cobre a tela (antes: em Marca.LANCA);
			# a marca continua por cima enquanto ele carrega
			if tr_t >= minf(Marca.LANCA, INTRO_CARREGA):
				_launch_now(tr_g)
		elif tr_kind == "fechar" and (tr_t >= TR_FECHAR or modo_leve):
			tr_kind = ""
		return   # sem controle durante a transição

	if settings != null and settings.visible:
		return
	if hub != null and hub.visible:
		return   # 13.25: a SkyNetwork em tela cheia cuida dos próprios botões
	cooldown = max(0.0, cooldown - delta)
	if busy_thread != null and upd_pct >= 0.0:
		# 13.56: a barra anda suave até o último marco e segue devagar entre um marco e outro (nunca parece travada)
		var alvo := minf(upd_pct + 7.0, 99.0) if upd_pct < 100.0 else 100.0
		upd_bar = move_toward(upd_bar, upd_pct, delta * 40.0) if upd_bar < upd_pct else move_toward(upd_bar, alvo, delta * 0.35)
	quem_t = move_toward(quem_t, 1.0 if quem_open else 0.0, delta * (999.0 if modo_leve else 6.0))
	if quem_pendente and intro_t >= INTRO_LEN:
		quem_pendente = false
		_quem_ao_ligar()
	if intro_t < INTRO_LEN:
		if Input.is_action_just_pressed("sky_accept") or Input.is_action_just_pressed("sky_back") \
				or Input.is_action_just_pressed("sky_menu"):
			intro_t = INTRO_LEN
			cooldown = 0.25
		return
	if job_thread != null and job_cancel_hint and Input.is_action_just_pressed("sky_back") and busy_msg != "Cancelando…":
		_write_text(run_dir + "/cancelar-job", "1")   # B cancela copiar disco / compactar
		busy_msg = "Cancelando…"
		queue_redraw()
	if inst_open and busy_msg == "":
		if Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_accept"):
			inst_open = false
			cooldown = 0.25
			_play("back")
			_toast("A instalação continua em segundo plano", 2.5, "download")
	elif (busy_msg == "" or (store_open and job_tool == "sky-store")) and not dimmed:
		_handle_input(delta)
	# 13.51: no modo leve nada desliza: tudo vai direto para o lugar (menu estático, menos quadros para desenhar)
	var vel := 999.0 if modo_leve else 1.0
	var k := 1.0 if modo_leve else 1.0 - exp(-delta * 11.0)
	cat_smooth = lerp(cat_smooth, float(cat), k)
	item_smooth = lerp(item_smooth, float(_cur_item()), k)
	panel_t = move_toward(panel_t, 1.0 if panel_open else 0.0, delta * 6.0 * vel)
	picker_t = move_toward(picker_t, 0.0 if picker.is_empty() else 1.0, delta * 8.0 * vel)
	notif_t = move_toward(notif_t, 1.0 if notif_open else 0.0, delta * 6.5 * vel)
	trof_t = move_toward(trof_t, 1.0 if trof_open else 0.0, delta * 6.5 * vel)
	busca_t = move_toward(busca_t, 1.0 if busca_open else 0.0, delta * 8.0 * vel)
	_tick_store(delta)
	notif_scroll = lerp(notif_scroll, float(notif_sel), 1.0 if modo_leve else 1.0 - exp(-delta * 12.0))


# ---------------------------------------------------------------- entradas

func _add_action(action: String, keys: Array, buttons: Array, axis: int = -1, axis_dir: float = 0.0) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action, 0.5)
	for kc in keys:
		var e := InputEventKey.new()
		e.physical_keycode = kc
		InputMap.action_add_event(action, e)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(action, jb)
	if axis >= 0:
		var ja := InputEventJoypadMotion.new()
		ja.axis = axis
		ja.axis_value = axis_dir
		InputMap.action_add_event(action, ja)


func _setup_actions() -> void:
	_add_action("sky_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_add_action("sky_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_add_action("sky_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_add_action("sky_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_add_action("sky_accept", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A])
	_add_action("sky_back", [KEY_BACKSPACE, KEY_ESCAPE], [JOY_BUTTON_B])
	_add_action("sky_menu", [KEY_M, KEY_TAB], [JOY_BUTTON_START, JOY_BUTTON_Y])
	_add_action("sky_x", [KEY_X, KEY_DELETE], [JOY_BUTTON_X])            # Quadrado no DS4: apagar
	# notificações: N no teclado ou CLIQUE no touchpad do controle (além do deslize, que vem do sky-notify)
	_add_action("sky_notif", [KEY_N], [JOY_BUTTON_TOUCHPAD])
	# L1/R1 trocam as abas da SkyStore (Q/E no teclado)
	_add_action("sky_l1", [KEY_Q, KEY_PAGEUP], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("sky_r1", [KEY_E, KEY_PAGEDOWN], [JOY_BUTTON_RIGHT_SHOULDER])


func _nav_dir() -> Vector2i:
	var d := Vector2i.ZERO
	if Input.is_action_pressed("sky_left"):
		d.x -= 1
	if Input.is_action_pressed("sky_right"):
		d.x += 1
	if Input.is_action_pressed("sky_up"):
		d.y -= 1
	if Input.is_action_pressed("sky_down"):
		d.y += 1
	return d


func _input(event: InputEvent) -> void:
	# qualquer botão/tecla "acorda" o console (e não faz mais nada se a tela estava escura)
	var real := event is InputEventKey or event is InputEventJoypadButton \
		or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	if not real or not event.is_pressed() and not event is InputEventJoypadMotion:
		return
	idle_t = 0.0
	leve_quieto_t = 0.0
	off_countdown = -1.0
	if dimmed:
		_wake()
		cooldown = 0.4
		get_viewport().set_input_as_handled()
		return
	if busca_open and event is InputEventKey and _busca_tecla(event):
		busca_kb_quadro = Engine.get_process_frames()   # teclado físico: o botão "igual" não conta neste quadro
		get_viewport().set_input_as_handled()


func _handle_input(delta: float) -> void:
	if cooldown > 0.0:
		return
	if quem_open:
		_quem_input(delta)
		return
	if busca_open:
		if Engine.get_process_frames() - busca_kb_quadro > 1:
			_busca_input()
		return
	if store_open:
		_store_input(delta)
		return
	if notif_open:
		_notif_input(delta)
		return
	if Input.is_action_just_pressed("sky_notif") and not recv_open and storage_data.is_empty() and not viewer_open \
			and not trof_open:
		_open_notifs()
		return
	if panel_open == false and not recv_open and storage_data.is_empty():
		_tick_secret(delta)
	if slider_kind != "":
		_slider_input(delta)
		return
	if viewer_open:
		_viewer_input()
		return
	if trof_open:
		_trof_input()
		return
	if recv_open:
		recv_poll -= delta
		if recv_poll <= 0.0:
			recv_poll = 0.5
			_read_central()
		if Input.is_action_just_pressed("sky_menu"):
			_central_off()
		elif Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_accept"):
			_close_receive()
		return
	if not storage_data.is_empty():
		_storage_input()
		return
	if not picker.is_empty():
		if Input.is_action_just_pressed("sky_accept"):
			_picker_pick()
			return
		if Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_menu"):
			picker = {}
			_play("back")
			return
	# 11/dez: L1/R1 (LB/RB, Q/E no teclado) trocam de categoria em todos os estilos
	if picker.is_empty() and not panel_open:
		if Input.is_action_just_pressed("sky_l1"):
			_trocar_cat(-1)
		elif Input.is_action_just_pressed("sky_r1"):
			_trocar_cat(1)
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		hold_t = 0.38
		if d != Vector2i.ZERO:
			_move(d)
	elif d != Vector2i.ZERO:
		hold_t -= delta
		if hold_t <= 0.0:
			hold_t = 0.11
			_move(d)

	if sys_grupo != "" and not cats.is_empty() and cats[cat]["id"] != "sistema":
		_sys_entrar("")   # saiu da categoria Sistema: na volta ela mostra os grupos
	if apps_grupo != "" and not cats.is_empty() and cats[cat]["id"] != "apps":
		_apps_entrar("")
	if Input.is_action_just_pressed("sky_menu"):
		if not panel_open and _forcar_no_y():
			_play("accept")
			_toast("Forçando a reinstalação do SkyStation", 2.5, "refresh")
			_start_update()   # 13.56: Y/Triângulo em cima de "Atualizar o SkyStation" reinstala mesmo na versão mais nova
		else:
			_toggle_panel()
	elif Input.is_action_just_pressed("sky_back"):
		if panel_open:
			_toggle_panel()
		elif sys_grupo != "" and not cats.is_empty() and cats[cat]["id"] == "sistema":
			_play("back")
			_sys_entrar("")
		elif jogos_sys != "" and not cats.is_empty() and cats[cat]["id"] == "jogos":
			_play("back")
			_jogos_entrar(_jogos_pai(jogos_sys))
		elif apps_grupo != "" and not cats.is_empty() and cats[cat]["id"] == "apps":
			_play("back")
			_apps_entrar("")
	elif Input.is_action_just_pressed("sky_accept"):
		if panel_open:
			_panel_choose()
		else:
			_activate()


func _move(d: Vector2i) -> void:
	if not picker.is_empty():
		if d.y != 0:
			picker["sel"] = wrapi(int(picker["sel"]) + d.y, 0, picker["opts"].size())
			_play("tick")
		return
	if panel_open:
		if d.y != 0 and not panel_items.is_empty():
			panel_sel = wrapi(panel_sel + d.y, 0, panel_items.size())
			_play("tick")
		return
	if Estilos.FILEIRA.has(estilo):
		# 11/dez: itens numa fileira: ◀ ▶ andam nos itens; a categoria troca com L1/R1 (_trocar_cat)
		if estilo == "mosaico" and painel_sel >= 0:
			_painel_mover(d)
			return
		if d.x == 0:
			return
		if estilo == "mosaico" and d.x > 0 and _cur_item() >= cats[cat]["items"].size() - 1:
			_painel_mover(Vector2i(1, 0))   # ▶ depois da última capa: entra no painel da direita
			return
		d = Vector2i(0, d.x)
	if d.x != 0:
		var n: int = clamp(cat + d.x, 0, cats.size() - 1)
		if n != cat:
			cat = n
			item_smooth = float(_cur_item())
			_play("swoosh")
			_save_state()
	elif d.y != 0:
		var items: Array = cats[cat]["items"]
		var n: int = clamp(_cur_item() + d.y, 0, max(0, items.size() - 1))
		if n != _cur_item():
			item_sel[cats[cat]["id"]] = n
			_play("tick")
			_save_state()


func _ombro_nomes() -> Array:
	# nomes dos botões que trocam de categoria, conforme o controle ligado
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return ["Q", "E"]
	var n := Input.get_joy_name(pads[0]).to_lower()
	if n.contains("xbox") or n.contains("x-box") or n.contains("xinput"):
		return ["LB", "RB"]
	return ["L1", "R1"]


func _trocar_cat(dir: int) -> void:
	# L1/R1: categoria anterior/seguinte. No Mosaico, R1 depois da última categoria entra no painel da
	# direita (Continuar, SkyNetwork, Sistema) e L1 sai dele.
	if cats.is_empty():
		return
	if estilo == "mosaico":
		if painel_sel >= 0:
			if dir < 0:
				painel_sel = -1
				_play("swoosh")
			else:
				_play("back")
			return
		if dir > 0 and cat >= cats.size() - 1:
			_painel_mover(Vector2i(1, 0))
			return
	var n: int = clamp(cat + dir, 0, cats.size() - 1)
	if n == cat:
		_play("back")
		return
	cat = n
	item_smooth = float(_cur_item())
	_play("swoosh")
	_save_state()


# 11/dez: painel da direita do Mosaico. painel_sel = -1: foco na biblioteca; 0+: entrada do painel.
var painel_sel: int = -1


func _painel_itens() -> Array:
	# o que dá para escolher no painel, na ordem de cima para baixo: [bloco, item]
	var out: Array = []
	for c in cats:
		if str(c.get("id", "")) == "recentes" and not c["items"].is_empty():
			out.append(["continuar", c["items"][0]])
	for c in cats:
		if str(c.get("id", "")) == "skynetwork":
			for ni in c["items"].slice(0, 3):
				out.append(["net", ni])
	out.append(["sistema", _act("Sistema", "Configurações, Wi-Fi, Bluetooth, usuários e mais", "goto:sistema", "gear")])
	return out


func _painel_mover(d: Vector2i) -> void:
	var p := _painel_itens()
	if painel_sel < 0:
		if d.x > 0:
			painel_sel = 0
			_play("swoosh")
		return
	if d.x < 0:
		painel_sel = -1
		_play("swoosh")
		return
	if d.y != 0:
		var n: int = clamp(painel_sel + d.y, 0, p.size() - 1)
		if n != painel_sel:
			painel_sel = n
			_play("tick")


func _cur_item() -> int:
	if cats.is_empty():
		return 0
	var items: Array = cats[cat]["items"]
	return clamp(int(item_sel.get(cats[cat]["id"], 0)), 0, max(0, items.size() - 1))


func _cur() -> Dictionary:
	if cats.is_empty():
		return {}
	if painel_sel >= 0:
		if estilo != "mosaico" or panel_open:
			painel_sel = -1
		else:
			var p := _painel_itens()
			painel_sel = mini(painel_sel, p.size() - 1)
			return p[painel_sel][1]
	var items: Array = cats[cat]["items"]
	if items.is_empty():
		return {}
	return items[_cur_item()]


# ---------------------------------------------------------------- jogos e categorias

# ---------------------------------------------------------------- perfis e troféus (Fase 6.3)
var profiles: Array = []
var profile_id: String = ""
var profile_name: String = ""
# 13.21: "Quem vai jogar?" (ao ligar e pelo Sistema): Jogador 1 = perfil em uso (ou convidado), Jogador 2 =
# perfil do 2º controle (troféus e tempo em dupla) ou ninguém.
var jogador2_id: String = ""
var jogador2_nome: String = ""
var quem_open: bool = false
var quem_pendente: bool = true     # abre depois da abertura animada
var quem_passo: int = 1            # 1 = Jogador 1, 2 = Jogador 2
var quem_sel: int = 0
var quem_t: float = 0.0
var quem_opcoes: Array = []
var profile_auto: String = ""      # 13.24: usuário que entra sozinho ao ligar (Configurações → Usuários)
var quem_j2_perguntado: bool = false   # 13.24: o 2º controle já foi perguntado (volta a perguntar se ele sair)
var trophies: Dictionary = {}


func _sky_json(tool: String, args: Array) -> Dictionary:
	var out: Array = []
	if not FileAccess.file_exists(SKY_BIN + "/" + tool):
		return {}
	OS.execute(SKY_BIN + "/" + tool, args, out)
	var d = JSON.parse_string(str(out[0]).strip_edges()) if not out.is_empty() and str(out[0]).begins_with("{") else null
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _load_profile(args: Array = ["listar"]) -> void:
	var d := _sky_json("sky-perfis", args)
	if d.has("perfis"):
		profiles = d["perfis"]
		profile_id = str(d.get("atual", ""))
		if profile_id == "convidado":
			profile_name = "Convidado"
		for p in profiles:
			if str(p["id"]) == profile_id:
				profile_name = str(p["nome"])
		jogador2_id = _nulo(d.get("jogador2"))
		profile_auto = _nulo(d.get("auto"))
		jogador2_nome = "Convidado" if jogador2_id == "convidado" else ""
		for p in profiles:
			if str(p["id"]) == jogador2_id:
				jogador2_nome = str(p["nome"])
	if d.has("error"):
		_toast(str(d["error"]), 3.5)
	trophies = _sky_json("sky-trofeus", ["listar"])


func _next_profile() -> void:
	if profiles.size() < 2:
		_toast("Só há um perfil. Use \"Novo perfil\" para criar outro", 3.5)
		return
	var i := 0
	for k in profiles.size():
		if str(profiles[k]["id"]) == profile_id:
			i = k
	_load_profile(["usar", str(profiles[(i + 1) % profiles.size()]["id"])])
	_reload_games()
	_toast("Perfil: " + profile_name, 2.5, "pad")


func _reload_games() -> void:
	if profile_id == "":
		_load_profile()
	else:
		trophies = _sky_json("sky-trofeus", ["listar"])
	var pt_txt := _read_text(home_dir + "/skystation/saves/tempo.json", "{}")
	var pt = JSON.parse_string(pt_txt) if pt_txt.begins_with("{") else {}
	playtime = pt if typeof(pt) == TYPE_DICTIONARY else {}
	shots.clear()
	var sd := DirAccess.open(home_dir + "/skystation/capturas")
	if sd != null:
		for f in sd.get_files():
			if f.get_extension().to_lower() == "png":
				shots.append(home_dir + "/skystation/capturas/" + f)
	shots.sort()
	shots.reverse()
	var stj = JSON.parse_string(_read_text(home_dir + "/skystation/capturas/trofeus.json", "{}"))
	shot_trof = stj if typeof(stj) == TYPE_DICTIONARY else {}
	trof_thumbs.clear()
	games.clear()
	_check_install()
	for base in ["/opt/skystation/games", home_dir + "/skystation/games"]:
		var da := DirAccess.open(base)
		if da == null:
			continue
		for sub in da.get_directories():
			if str(sub).begins_with("."):
				continue   # .loja-…: download da SkyStore em andamento
			var g = _read_game(base + "/" + sub, sub)
			if g != null:
				# Fase 12: a versão baixada da SkyStore (pasta do usuário) substitui a que veio com o sistema
				for k in games.size():
					if str(games[k].get("dir", "")).get_file() == str(sub) and str(games[k].get("dir", "")).begins_with("/opt/"):
						games.remove_at(k)
						break
				games.append(g)
	_scan_roms()
	_apply_fichas()
	games.sort_custom(_game_less)
	_build_cats()


func _ficha_arq(game_id: String) -> String:
	# o mesmo nome de arquivo que o sky-fichas usa
	if arq_re == null:
		arq_re = RegEx.new()
		arq_re.compile("[^A-Za-z0-9._-]")
	var n := arq_re.sub(game_id, "_", true).substr(0, 150)
	return n if n != "" else "jogo"


func _apply_fichas() -> void:
	# Fase 9.1: jogo sem capa própria usa a capa da ficha (Xbox 360, PS3 sem ícone, nomes fora do padrão).
	# E grava a lista da biblioteca para o sky-fichas baixar o que falta.
	ficha_cache.clear()
	art_for = ""
	var lista: Array = []
	for g in games:
		if str(g["sys"]) == "":
			continue
		if g["cover"] == null:
			g["cover"] = _load_tex(fichas_dir + _ficha_arq(str(g["id"])) + "-capa.png")
		lista.append({"id": g["id"], "sis": g["sys"], "titulo": g["title"]})
	DirAccess.make_dir_recursive_absolute(run_dir)
	_write_text(run_dir + "/biblioteca.json", JSON.stringify(lista))
	if not fichas_busy:
		fichas_at = t + (12.0 if t < 12.0 else 3.0)


func _ficha(g: Dictionary) -> Dictionary:
	var gid := str(g.get("id", ""))
	if ficha_cache.has(gid):
		return ficha_cache[gid]
	var f = JSON.parse_string(_read_text(fichas_dir + _ficha_arq(gid) + ".json", "{}"))
	var d: Dictionary = f if typeof(f) == TYPE_DICTIONARY and f.get("achou", false) else {}
	ficha_cache[gid] = d
	return d


func _fetch_fichas() -> void:
	if fichas_busy or not FileAccess.file_exists(SKY_BIN + "/sky-fichas") \
			or not FileAccess.file_exists(conf_dir + "/rede.json"):
		return
	fichas_busy = true
	_bg(_run_json.bind(SKY_BIN + "/sky-fichas", []), _on_fichas)


func _on_fichas(r: Dictionary) -> void:
	fichas_busy = false
	var n := int(r.get("novas", 0))
	if n > 0:
		_reload_games()
		_toast("%d jogo(s) com capa e ficha novas" % n, 3.0, "disc")
	fichas_at = t + (5.0 if int(r.get("tentadas", 0)) >= 40 else 1800.0)   # mais na fila? continua já


func _load_art(path: String, larg_max: int = 960) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	# fundo: menor e um pouco macio de propósito (pesa menos e parece desfocado). Jogos de PC e prévias de
	# tema pedem mais (11/dez: a arte de PC ficava borrada).
	if img.get_width() > larg_max:
		img.resize(larg_max, int(img.get_height() * float(larg_max) / img.get_width()), Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(img)


func _tick_art(delta: float) -> void:
	var it := _cur()
	var gid := ""
	if not it.is_empty() and it.get("kind", "") == "game" and not panel_open and not notif_open \
			and storage_data.is_empty() and not recv_open and not viewer_open:
		gid = str(it["game"]["id"])
	elif not it.is_empty() and str(it.get("previa", "")) != "" and not panel_open:
		gid = "previa:" + str(it["previa"])   # 11/dez: prévia do estilo na aba Temas
	elif not it.is_empty() and str(it.get("kind", "")) == "shot" and not panel_open and not viewer_open:
		gid = "shot:" + str(it.get("path", ""))   # 11/dez: a captura em foco vira o fundo/destaque (slide)
	if gid != hover_id:
		hover_id = gid
		hover_t = 0.0
	else:
		hover_t += delta
	var rapida := gid.begins_with("previa:") or gid.begins_with("shot:")
	var want: bool = gid != "" and (hover_t >= (0.15 if rapida else ARTE_ESPERA))
	if want and art_for != gid:
		var f := {} if rapida else _ficha(it["game"])
		var tex: Texture2D = null
		if gid.begins_with("previa:"):
			tex = _load_art(str(it["previa"]), 1280)
		elif gid.begins_with("shot:"):
			tex = _load_art(str(it.get("path", "")), 1280)
		elif f.has("arte") and f["arte"] != null:
			var pc := str(it["game"].get("type", "")) == "windows"
			tex = _load_art(fichas_dir + str(f["arte"]), 1920 if pc else 960)
		art_is_cover = tex == null
		if tex == null:
			tex = it["cover"]   # sem arte larga: a própria capa, bem escurecida, faz o papel
		art_prev = art_tex
		art_prev_a = art_a
		art_tex = tex
		art_a = 0.0
		art_for = gid
		ficha_on = f
		ficha_on_game = it.get("game", {})
	var on: bool = want and art_for == gid
	art_a = move_toward(art_a, 1.0 if on else 0.0, delta * 1.6)
	art_prev_a = move_toward(art_prev_a, 0.0, delta * 2.4)
	ficha_a = move_toward(ficha_a, 1.0 if on and not ficha_on.is_empty() else 0.0, delta * (2.5 if on else 6.0))


func _draw_game_art(w: float, h: float, a: float) -> void:
	var s: float = maxf(art_a, art_prev_a)
	if s <= 0.01:
		return
	var full := Rect2(0, 0, w, h)
	if art_prev != null and art_prev_a > 0.01:
		_draw_cover(art_prev, full, art_prev_a * 0.85 * a)
	if art_tex != null and art_a > 0.01:
		_draw_cover(art_tex, full, art_a * (0.45 if art_is_cover else 0.85) * a)
	_cv.draw_texture_rect(shade_h, full, false, Color(1, 1, 1, s * a))
	_cv.draw_texture_rect(shade_v, full, false, Color(1, 1, 1, s * a))


func _draw_ficha(w: float, h: float, a: float) -> void:
	if ficha_a <= 0.01 or ficha_on.is_empty():
		return
	var f := ficha_on
	var fa := ficha_a * a
	var x0 := w * 0.60
	var pw := w - x0 - 64.0
	var y := h * 0.30 + 66.0   # abaixo da barra de categorias
	var g := ficha_on_game
	var linha1: PackedStringArray = []
	if ROM_SYSTEMS.has(str(g.get("sys", ""))):
		linha1.append(ROM_SYSTEMS[str(g["sys"])]["name"])
	if f.get("ano") != null:
		linha1.append(str(int(f["ano"])))
	if _nulo(f.get("desenvolvedora")) != "":
		linha1.append(_nulo(f.get("desenvolvedora")))
	var resumo := _nulo(f.get("resumo"))
	var linhas_max := 6 if h < 800.0 else 9
	var rs := font.get_multiline_string_size(resumo, HORIZONTAL_ALIGNMENT_LEFT, pw, 17, linhas_max)
	var titulo := _nulo(f.get("nome")) if _nulo(f.get("nome")) != "" else str(g.get("title", ""))
	var ts := font_bold.get_multiline_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, pw, 30, 2)
	var generos_ok: bool = typeof(f.get("generos")) == TYPE_ARRAY and not f["generos"].is_empty()
	var alto := 30.0 + ts.y + 52.0 + (24.0 if generos_ok else 0.0) + rs.y + 76.0
	_rrect(Rect2(x0 - 28, y - 34, pw + 56, alto), Color(0, 0, 0, 0.42 * fa), 22, Color(1, 1, 1, 0.08 * fa), 1)
	_text("  ·  ".join(linha1).to_upper(), Vector2(x0, y), 14, Color(MUTED, fa), true, pw)
	y += 14.0
	_cv.draw_multiline_string(font_bold, Vector2(x0, y + 28), titulo, HORIZONTAL_ALIGNMENT_LEFT, pw, 30, 2, Color(WHITE, fa))
	y += ts.y + 18.0
	var bx := x0
	if f.get("nota") != null and int(f["nota"]) > 0:
		var nr := Rect2(bx, y, 52, 34)
		_rrect(nr, Color(Color("ffcd46"), fa), 9)
		_text(str(int(f["nota"])), Vector2(nr.position.x, nr.position.y + 24), 19, Color(Color("1a1300"), fa), true, 52,
			HORIZONTAL_ALIGNMENT_CENTER)
		bx += 64.0
	var sit := _nulo(f.get("situacao"))
	if sit != "":
		var cores := {"perfeito": Color("54f0b8"), "jogavel": Color("4fd1ff"), "com-falhas": Color("ffcd46")}
		var nomes := {"perfeito": "Perfeito", "jogavel": "Jogável", "com-falhas": "Com falhas"}
		var c: Color = cores.get(sit, accent)
		var txt := "Testado no SkyStation: " + str(nomes.get(sit, sit))
		var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 40.0
		_rrect(Rect2(bx, y, tw, 34), Color(0, 0, 0, 0.45 * fa), 17, Color(c, 0.7 * fa), 1)
		_cv.draw_circle(Vector2(bx + 17, y + 17), 5.0, Color(c, fa))
		_text(txt, Vector2(bx + 30, y + 23), 15, Color(WHITE, fa))
	var generos: Array = f.get("generos", []) if typeof(f.get("generos")) == TYPE_ARRAY else []
	y += 34.0 + 14.0
	if not generos.is_empty():
		_text("  ·  ".join(PackedStringArray(generos.map(func(x): return str(x)))), Vector2(x0, y + 14), 15,
			Color(accent.lightened(0.3), fa), false, pw)
		y += 24.0
	_cv.draw_multiline_string(font, Vector2(x0, y + 18), resumo, HORIZONTAL_ALIGNMENT_LEFT, pw, 17, linhas_max, Color(WHITE, 0.88 * fa))
	y += rs.y + 14.0
	var modos: Array = f.get("modos", []) if typeof(f.get("modos")) == TYPE_ARRAY else []
	var rodape: PackedStringArray = []
	if not modos.is_empty():
		rodape.append(" · ".join(PackedStringArray(modos.map(func(x): return str(x)))))
	if _nulo(f.get("nota_skystation")) != "":
		rodape.append(_nulo(f.get("nota_skystation")))
	if not rodape.is_empty():
		_cv.draw_multiline_string(font, Vector2(x0, y + 14), "   |   ".join(rodape), HORIZONTAL_ALIGNMENT_LEFT, pw, 14, 2,
			Color(DIM.lightened(0.25), fa))


func _game_less(a: Dictionary, b: Dictionary) -> bool:
	if a["order"] != b["order"]:
		return a["order"] < b["order"]
	return str(a["title"]).naturalnocasecmp_to(str(b["title"])) < 0


func _read_game(gdir: String, fallback_name: String):
	var jpath := gdir + "/game.json"
	if not FileAccess.file_exists(jpath):
		return null
	var data = JSON.parse_string(FileAccess.get_file_as_string(jpath))
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("SkyStation: game.json inválido em " + jpath)
		return null
	var cmd := str(data.get("exec", ""))
	if cmd == "":
		return null
	var g := {
		"id": fallback_name, "dir": gdir, "sys": "",
		"title": str(data.get("title", fallback_name)),
		"type": str(data.get("type", "linux")),
		"exec": cmd,
		"description": str(data.get("description", "")),
		"color": Color.from_string(str(data.get("color", "#4fd1ff")), Color("4fd1ff")),
		"order": int(data.get("order", 100)),
		"grupo": str(data.get("grupo", "")),
		"genero": str(data.get("genre", data.get("genero", ""))),
		"cover": null,
	}
	g["cover"] = _load_tex(gdir + "/" + str(data.get("cover", "cover.png")))
	return g


# Fase 7.6: o que está em /mnt/skyroms é o pendrive ou a pasta SKYROMS do HD do PC?
func _skyroms_check() -> void:
	var src := ""
	for line in _read_text("/proc/mounts", "").split("\n"):
		var p := line.split(" ", false)
		if p.size() > 1 and p[1] == "/mnt/skyroms":
			src = p[0]  # montagens repetidas: a última é a que aparece
	skyroms_present = src != ""
	var hd := {}
	for line in _read_text("/run/skystation/skyroms-hd", "").split("\n"):
		var i := line.find("=")
		if i > 0:
			hd[line.substr(0, i)] = line.substr(i + 1)
	skyroms_hd = skyroms_present and hd.get("estado", "") == "ok" and hd.get("dev", "") == src
	skyroms_nome = "HD (pasta SKYROMS)" if skyroms_hd else "pendrive SKYROMS"
	skyroms_rw = not (skyroms_hd and hd.get("modo", "") == "ro")


func _pc_check() -> void:
	# 13.27: o skystation-pcjogos (root) achou/montou as bibliotecas Steam/Epic do HD, ou a Steam/Heroic
	# foi instalada pela SkyStore: o sky-pc cria os game.json em ~/skystation/games/pc-* e o menu é refeito.
	if pc_sync:
		return
	var sig := ""
	for f in ["/run/skystation/pcjogos.mudou", "/run/skystation/pcjogos.json"]:
		sig += str(FileAccess.get_modified_time(f) if FileAccess.file_exists(f) else 0) + ","
	# entrou na conta Epic no Heroic (user.json) ou um jogo foi importado/instalado (installed.json)
	var leg := home_dir + "/.var/app/com.heroicgameslauncher.hgl/config/heroic/legendaryConfig/legendary/"
	for f in [leg + "user.json", leg + "installed.json"]:
		sig += str(FileAccess.get_modified_time(f) if FileAccess.file_exists(f) else 0) + ","
	for app in ["com.valvesoftware.Steam", "com.heroicgameslauncher.hgl"]:
		sig += "1," if DirAccess.dir_exists_absolute("/var/lib/flatpak/app/" + app) else "0,"
	if sig == pc_sig:
		return
	var primeira := pc_sig == ""
	pc_sig = sig
	if primeira and not FileAccess.file_exists("/run/skystation/pcjogos.json"):
		return
	pc_sync = true
	_bg(func():
		var out := []
		return OS.execute(SKY_BIN + "/sky-pc", ["sincronizar"], out, true),
		func(_r):
			pc_sync = false
			if not panel_open and not cats.is_empty() and cats[0].has("title"):
				_reload_games()
				_build_cats())


func _scan_roms() -> void:
	_skyroms_check()
	var tag_re := RegEx.new()
	tag_re.compile("\\s*[\\(\\[][^\\)\\]]*[\\)\\]]")  # tira "(USA)", "[SLUS-00594]" etc.
	var seen := {}
	for base in [home_dir + "/skystation/roms"] + ROM_BASES:
		for par in _sys_folders(base):
			var sys_id: String = par[0]
			var rdir: String = par[1]
			if sys_id == "ps3":
				continue  # PS3 vem do sky-ps3 (_scan_ps3)
			var da := DirAccess.open(rdir)
			if da == null:
				continue
			_add_rom_files(da.get_files(), rdir, rdir, sys_id, base, seen, tag_re)
			# Fase 13.1: jogo com pasta própria (Dreamcast .gdi + faixas, Saturn .cue + .bin…), como o
			# instalador de compactados deixa. PS4 e Wii U em pasta são outra coisa (_scan_dirs).
			if DIR_SYS.has(sys_id):
				continue
			for d in da.get_directories():
				var nome := str(d)
				if nome == "covers" or nome.begins_with("."):
					continue
				var sub := DirAccess.open(rdir + "/" + nome)
				if sub != null:
					_add_rom_files(sub.get_files(), rdir + "/" + nome, rdir, sys_id, base, seen, tag_re)
	_scan_dirs(tag_re, seen)
	_scan_ps3()
	_scan_disc(tag_re)



# Fase 13.1: nomes de pasta que as pessoas usam (SKYROMS/dreamcast). Mesma lista do sky-jogos.
const SYS_ALIASES := {"dreamcast": "dc", "sega dreamcast": "dc", "segasaturn": "saturn", "sega saturn": "saturn",
	"psvita": "vita", "ps vita": "vita", "xbox360": "x360", "xbox 360": "x360", "xboxoriginal": "xbox",
	"wii u": "wiiu", "nintendo switch": "switch", "megadrive": "md", "mega drive": "md", "genesis": "md",
	"gbc": "gb", "gamecube": "gc", "playstation": "ps1", "psx": "ps1", "playstation 2": "ps2",
	"playstation 3": "ps3", "playstation 4": "ps4", "n3ds": "3ds"}


func _sys_folders(base: String) -> Array:
	# [[sistema, pasta], …] das pastas de sistema que existem em base (pelo nome oficial ou apelido)
	var r: Array = []
	var da := DirAccess.open(base)
	if da == null:
		return r
	for d in da.get_directories():
		var nome := str(d)
		var low := nome.to_lower()
		var sid := low if ROM_SYSTEMS.has(low) else str(SYS_ALIASES.get(low, ""))
		if sid != "":
			r.append([sid, base + "/" + nome])
	return r


func _add_rom_files(files: PackedStringArray, folder: String, rdir: String, sys_id: String, base: String,
		seen: Dictionary, tag_re: RegEx) -> void:
	var info: Dictionary = ROM_SYSTEMS[sys_id]
	for f in files:
		var ext: String = f.get_extension().to_lower()
		if not info["exts"].has(ext):
			continue
		if ext == "bin" and (files.has(f.get_basename() + ".cue") or files.has(f.get_basename() + ".CUE")):
			continue
		var stem: String = f.get_basename()
		var key: String = sys_id + "/" + stem.to_lower()
		if seen.has(key):
			continue  # o mesmo jogo em duas pastas aparece uma vez só
		seen[key] = true
		var path: String = folder + "/" + f
		var title: String = tag_re.sub(stem, "", true).strip_edges()
		if title == "":
			title = stem
		var where := skyroms_nome if base == "/mnt/skyroms" else "armazenamento interno"
		var g := {
			"id": sys_id + "-" + stem.validate_filename().replace(" ", "_"),
			"dir": folder, "sys": sys_id,
			"title": title, "type": "retro",
			"exec": "sky-emu %s %s" % [sys_id, _shq(path)], "path": path,
			"description": "%s  ·  %s  ·  %s" % [info["name"], f.get_extension().to_upper(), where],
			"color": Color.from_string(info["color"], Color("4fd1ff")),
			"order": 50, "cover": null,
		}
		var pasta_nome := folder.get_file()
		for cpath in [rdir + "/covers/" + stem + ".png", rdir + "/covers/" + stem + ".jpg",
				folder + "/" + stem + ".png", rdir + "/covers/" + pasta_nome + ".png", rdir + "/covers/" + pasta_nome + ".jpg"]:
			var tex := _load_tex(cpath)
			if tex != null:
				g["cover"] = tex
				break
		games.append(g)


func _scan_dirs(tag_re: RegEx, seen: Dictionary) -> void:
	# Fase 13: jogos em pasta. PS4 = pasta com eboot.bin (CUSA00001); Wii U = pasta com code/*.rpx.
	for base in [home_dir + "/skystation/roms"] + ROM_BASES:
		for par in _sys_folders(base):
			var sys_id: String = par[0]
			if not DIR_SYS.has(sys_id):
				continue
			var info: Dictionary = ROM_SYSTEMS[sys_id]
			var rdir: String = par[1]
			var da := DirAccess.open(rdir)
			if da == null:
				continue
			for d in da.get_directories():
				var nome := str(d)
				if nome == "covers" or nome.begins_with("."):
					continue
				var gdir: String = rdir + "/" + nome
				var ok := false
				if sys_id == "ps4":
					ok = FileAccess.file_exists(gdir + "/eboot.bin")
				else:
					var cd := DirAccess.open(gdir + "/code")
					if cd != null:
						for f in cd.get_files():
							if str(f).get_extension().to_lower() == "rpx":
								ok = true
								break
				if not ok:
					continue
				var key: String = sys_id + "/" + nome.to_lower()
				if seen.has(key):
					continue
				seen[key] = true
				var title: String = tag_re.sub(nome, "", true).strip_edges()
				if title == "":
					title = nome
				var where := skyroms_nome if base == "/mnt/skyroms" else "armazenamento interno"
				var g := {
					"id": sys_id + "-" + nome.validate_filename().replace(" ", "_"),
					"dir": rdir, "sys": sys_id,
					"title": title, "type": "retro",
					"exec": "sky-emu %s %s" % [sys_id, _shq(gdir)], "path": gdir,
					"description": "%s  ·  pasta  ·  %s" % [info["name"], where],
					"color": Color.from_string(info["color"], Color("4fd1ff")),
					"order": 50, "cover": null,
				}
				for cpath in [rdir + "/covers/" + nome + ".png", rdir + "/covers/" + nome + ".jpg",
						gdir + "/sce_sys/icon0.png"]:
					var tex := _load_tex(cpath)
					if tex != null:
						g["cover"] = tex
						break
				games.append(g)


var ps3_info: Dictionary = {}
var running_id: String = ""


func _scan_ps3() -> void:
	# Fase 7.0: jogos de PS3 são pastas ou .iso; o sky-ps3 lê nome, código e ícone de dentro do jogo.
	ps3_info = _sky_json("sky-ps3", ["listar"])
	var info: Dictionary = ROM_SYSTEMS["ps3"]
	for j in ps3_info.get("jogos", []):
		var path := str(j.get("path", ""))
		var onde := str(j.get("onde", ""))
		var where: String = {"skyroms": skyroms_nome, "rpcs3": "instalado no RPCS3"}.get(onde, "armazenamento interno")
		var key := str(j.get("id", ""))
		if key == "":
			key = str(j.get("arquivo", "")).validate_filename().replace(" ", "_")
		games.append({
			"id": "ps3-" + key, "dir": path.get_base_dir(), "sys": "ps3",
			"title": str(j.get("titulo", "")), "type": "retro",
			"exec": "sky-emu ps3 %s" % _shq(path), "path": "" if onde == "rpcs3" else path,
			"description": "%s  ·  %s  ·  %s%s" % [info["name"], str(j.get("formato", "")), where,
				("  ·  " + str(j.get("id", ""))) if str(j.get("id", "")) != "" else ""],
			"color": Color.from_string(info["color"], Color("4fd1ff")),
			"order": 50, "cover": _load_tex(str(j.get("capa", ""))),
		})


func _scan_disc(tag_re: RegEx) -> void:
	# Fase 5.8: o sky-notify identifica o disco no leitor e escreve disco.json.
	var txt := _read_text(run_dir + "/disco.json", "")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else null
	if typeof(d) != TYPE_DICTIONARY or not d.get("disco", false):
		return
	var sys_id := str(d.get("sistema", ""))
	if not ROM_SYSTEMS.has(sys_id):
		return
	var info: Dictionary = ROM_SYSTEMS[sys_id]
	var serial := str(d.get("serial", "")).validate_filename()
	var title := tag_re.sub(str(d.get("titulo", "")), "", true).strip_edges()
	if title == "":
		title = "Disco de " + str(info["badge"])
	games.append({
		"id": sys_id + "-disco-" + (serial if serial != "" else "sem-codigo"),
		"dir": home_dir + "/skystation", "sys": sys_id,
		"title": title, "type": "retro", "disco": true,
		"exec": "sky-emu %s disco %s" % [sys_id, _shq(serial)], "path": "",
		"description": "%s  ·  Disco no leitor%s" % [info["name"], ("  ·  " + serial) if serial != "" else ""],
		"color": Color.from_string(info["color"], Color("4fd1ff")),
		"order": 0, "cover": _load_tex(str(d.get("capa", ""))),
	})


func _load_tex(path: String) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return null
	if img.get_height() > 512:  # capas grandes: reduz para poupar memória de vídeo
		img.resize(int(img.get_width() * 512.0 / img.get_height()), 512, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _shq(s: String) -> String:
	return "'" + s.replace("'", "'\\''") + "'"


func _game_item(g: Dictionary) -> Dictionary:
	var sub: String = TYPE_NAMES.get(g["type"], str(g["type"]))
	if g["sys"] != "":
		sub = ROM_SYSTEMS[g["sys"]]["name"]
	if g["sys"] == "ps2" and _ps2_speed(g["id"]) != "auto":
		sub += "  ·  Desempenho: " + SPEED_NAMES[_ps2_speed(g["id"])]
	if _fg_pode(g) and _fg_mult(str(g["id"])) >= 2:
		sub += "  ·  Geração de quadros " + str(_fg_mult(str(g["id"]))) + "x"
	var pt: Dictionary = playtime.get(g["id"], {})
	if not pt.is_empty():
		sub += "  ·  " + _fmt_time(int(pt.get("seconds", 0))) + " jogados  ·  " + _fmt_when(int(pt.get("last", 0)))
	var fav: bool = favs.has(g["id"])
	return {"title": ("★ " if fav else "") + str(g["title"]), "sub": sub, "desc": g["description"], "kind": "game",
		"game": g, "color": g["color"], "cover": g["cover"], "glyph": "", "fav": fav}


var favs: Array = []


func _load_favs() -> Array:
	var txt := _read_text(home_dir + "/skystation/saves/favoritos.json", "[]")
	var d = JSON.parse_string(txt) if txt.begins_with("[") else []
	return d if typeof(d) == TYPE_ARRAY else []


func _toggle_fav(game_id: String) -> void:
	var f := _load_favs()
	if f.has(game_id):
		f.erase(game_id)
		_toast("Tirado dos favoritos", 2.0, "disc")
	else:
		f.append(game_id)
		_toast("Favorito: aparece no topo da lista", 2.5, "disc")
	_write_text(home_dir + "/skystation/saves/favoritos.json", JSON.stringify(f))
	_reload_games()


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


func _net_load() -> bool:
	# Fase 10: lê o net.json (mantido pelo sky-net). Devolve true quando o conteúdo mudou.
	var na_rede: bool = FileAccess.file_exists(conf_dir + "/rede.json")
	var data = null
	if na_rede and FileAccess.file_exists(run_dir + "/net.json"):
		data = JSON.parse_string(_read_text(run_dir + "/net.json", "{}"))
	var novo: Dictionary = {}
	if typeof(data) == TYPE_DICTIONARY:
		novo = data
	novo.erase("t")   # a hora da última sincronização muda sempre; o resto é o que importa
	novo["na_rede"] = na_rede
	var sig: String = JSON.stringify(novo)
	if sig == net_sig:
		return false
	net_sig = sig
	net = novo
	return true


func _build_net_cat() -> Dictionary:
	# Fase 10.7: a categoria SkyNetwork (antes "Amigos") concentra a rede: conta, amigos e opções,
	# como a PSN no PS3/PS4. As telas de conta e opções ficam no painel da SkyNetwork (settings, seção 4).
	var c_net := {"id": "skynetwork", "title": "SkyNetwork", "icon": "skynet", "items": []}
	if not net.get("na_rede", false):
		c_net["items"].append(_act("Entrar na SkyNetwork", "Digite o código de convite: amigos, mensagens, troféus e saves na nuvem", "net:net_entrar", "wifi"))
		c_net["items"].append(_act("Já tenho um ID SkyNetwork", "Primeiro entre na rede com o convite; depois use o seu ID e a senha", "settings:4", "search"))
		_rpcn_item(c_net)
		return c_net
	var eu: Dictionary = net.get("eu", {}) if typeof(net.get("eu")) == TYPE_DICTIONARY else {}
	var conta: String = _nulo(eu.get("usuario"))
	var glifo_eu: String = ("avatar:" + _nulo(eu.get("avatar"))) if _nulo(eu.get("avatar")) != "" else "friends"
	# 13.25: a categoria virou um atalho para a tela da SkyNetwork (como a área de amigos do PS4)
	var amigos: Array = net.get("amigos", []) if typeof(net.get("amigos")) == TYPE_ARRAY else []
	var online := 0
	for a in amigos:
		if typeof(a) == TYPE_DICTIONARY and _nulo(a.get("status")) in ["online", "jogando", "ausente"]:
			online += 1
	var novas := 0
	for m in net.get("mensagens", []):
		if typeof(m) == TYPE_DICTIONARY and not m.get("lida", false):
			novas += 1
	var pedidos: int = net.get("pedidosRecebidos", []).size() if typeof(net.get("pedidosRecebidos")) == TYPE_ARRAY else 0
	var resumo := "%d de %d amigos online" % [online, amigos.size()]
	if not net.get("online", false):
		resumo = "Sem conexão agora: os amigos voltam quando a internet voltar"
	c_net["items"].append(_act(_apelido(eu) if _apelido(eu) != "" else profile_name,
		resumo + "  ·  A: atividade dos amigos, capturas e troféus", "hub:0", glifo_eu))
	# Fase 11.4: salas de "jogar junto" abertas pelos amigos (vale por 30 min depois do convite)
	var agora_utc := Time.get_unix_time_from_system()
	for m in net.get("mensagens", []):
		if typeof(m) != TYPE_DICTIONARY or _nulo(m.get("tipo")) != "netplay":
			continue
		var quando := Time.get_unix_time_from_datetime_string(_nulo(m.get("enviadaEm")).substr(0, 19))
		if quando <= 0 or agora_utc - quando > 1800:
			continue
		c_net["items"].append(_act("Jogar junto: " + _nulo(m.get("jogo")),
			"%s abriu a sala  ·  A para entrar como jogador 2 (precisa ter o mesmo jogo)" % _apelido(m.get("de", {})),
			"netplay:" + _nulo(m.get("id")), "pad", accent))
	c_net["items"].append(_act("Mensagens" + (" (%d novas)" % novas if novas > 0 else ""),
		"Conversas com os amigos, respostas rápidas e convites para jogar", "hub:2", "bell", accent if novas > 0 else Color(0, 0, 0, 0)))
	if pedidos > 0:
		c_net["items"].append(_act("Pedidos de amizade (%d)" % pedidos, "Aceite ou recuse", "hub:3", "friends", accent))
	var ordem := {"jogando": 0, "online": 1, "ausente": 2}
	var on_lst: Array = []
	for a in amigos:
		if typeof(a) == TYPE_DICTIONARY and ordem.has(_nulo(a.get("status"))):
			on_lst.append(a)
	on_lst.sort_custom(func(x, y): return int(ordem[_nulo(x.get("status"))]) < int(ordem[_nulo(y.get("status"))]))
	for a in on_lst.slice(0, 6):
		var sit: String = _nulo(a.get("status"))
		var sub: String = "Online" if sit == "online" else ("Ausente" if sit == "ausente" else "Jogando " + _nulo(a.get("jogo")))
		var glifo: String = "avatar:" + _nulo(a.get("avatar")) if _nulo(a.get("avatar")) != "" else "friends"
		c_net["items"].append(_act(_apelido(a), sub, "friend:" + _nulo(a.get("id")), glifo,
			Color.from_string(_nulo(a.get("cor")), Color("4fd1ff"))))
	c_net["items"].append(_act("Amigos", "Todos os amigos, adicionar amigo pelo ID ou código", "hub:1", "friends"))
	c_net["items"].append(_act("Meu perfil", "Publicar capturas, seus jogos e troféus, ícone, nome, sobre mim", "hub:4", glifo_eu))
	if conta == "":
		c_net["items"].append(_act("Criar ID SkyNetwork", "Um nome único (ex.: sky) e senha: os amigos acham você pelo ID e você entra em qualquer console ou no site", "net:net_conta_criar", "friends", accent))
		c_net["items"].append(_act("Já tenho ID: entrar", "Este usuário passa a ser a sua conta (amigos, troféus e saves vêm junto)", "net:net_conta_entrar", "search"))
	_rpcn_item(c_net)
	c_net["items"].append(_act("Opções da SkyNetwork", "Saves na nuvem, senha, usar o perfil em outro console, sair", "settings:4", "gear"))
	return c_net


func _rpcn_npid() -> String:
	# Fase 11.5: conta RPCN (a "PSN" do RPCS3) guardada pelo sky-ps3 em ~/.config/rpcs3/rpcn.yml
	var f := FileAccess.open(OS.get_environment("HOME") + "/.config/rpcs3/rpcn.yml", FileAccess.READ)
	if f == null:
		return ""
	var npid := ""
	var tem_token := false
	while not f.eof_reached():
		var l := f.get_line()
		var v := l.split(":", true, 1)[1].strip_edges().trim_prefix("\"").trim_suffix("\"").trim_prefix("'").trim_suffix("'") if l.contains(":") else ""
		if l.begins_with("NPID:"):
			npid = v
		elif l.begins_with("Token:"):
			tem_token = v != ""
	return npid if tem_token else ""


func _rpcn_item(c_net: Dictionary) -> void:
	if not FileAccess.file_exists("/opt/rpcs3/AppRun"):
		return   # sem o emulador de PS3 não há o que ligar
	var npid := _rpcn_npid()
	if npid != "":
		c_net["items"].append(_act("Online do PS3: " + npid, "Conta RPCN ligada: partidas online nos jogos de PS3  ·  A: trocar ou desligar", "net:ps3_rpcn_opcoes", "pad"))
	else:
		c_net["items"].append(_act("Online do PS3 (RPCN)", "Jogue online nos jogos de PS3: digite o ID, a senha e o token da sua conta RPCN", "net:ps3_rpcn", "pad"))


func _titulo_normal(t: String) -> String:
	var r := RegEx.new()
	r.compile("[^a-z0-9]+")
	return r.sub(t.to_lower().strip_edges(), " ", true).strip_edges()


func _entrar_netplay(msg_id: String) -> void:
	# Fase 11.4: aceita a sala do amigo. O sky-netplay grava os dados da sala; o sky-emu conecta.
	var r := _run_json(SKY_BIN + "/sky-netplay", ["entrar", msg_id])
	if not r.get("ok", false):
		_toast(str(r.get("error", "Não consegui entrar na sala")), 3.5, "pad")
		return
	var alvo: Dictionary = {}
	var sis := _nulo(r.get("sistema"))
	var gid := _nulo(r.get("jogoId"))
	var tn := _titulo_normal(_nulo(r.get("jogo")))
	for g in games:
		if sis == "deadzone" and str(g["id"]) == "deadzone":
			alvo = g                 # coop online do DEADZONE: o jogo lê deadzone-entrar.json ao abrir
			break
		if str(g["sys"]) != sis:
			continue
		if str(g["id"]) == gid:
			alvo = g
			break
		if alvo.is_empty() and _titulo_normal(str(g["title"])) == tn:
			alvo = g
	if alvo.is_empty():
		DirAccess.remove_absolute(run_dir + "/netplay-entrar.json")
		DirAccess.remove_absolute(run_dir + "/deadzone-entrar.json")
		_toast("Você não tem %s (%s) neste console: copie o mesmo arquivo do amigo para jogar junto" % [
			_nulo(r.get("jogo")), sis.to_upper()], 5.0, "pad")
		return
	if _nulo(r.get("de")) != "":
		_bg(_run_json.bind(SKY_BIN + "/sky-cloud", ["lidas", _nulo(r.get("de"))]), func(_x): pass)
	_toast("Entrando na sala…", 2.5, "pad")
	_launch(alvo)


func _act(title: String, sub: String, action: String, glyph: String, color: Color = Color(0, 0, 0, 0)) -> Dictionary:
	return {"title": title, "sub": sub, "desc": "", "kind": "action", "action": action,
		"glyph": glyph, "color": color, "cover": null}


func _build_cats() -> void:
	var c_sys := {"id": "sistema", "title": "Sistema", "icon": "gear", "items": []}
	var c_games := {"id": "jogos", "title": "Jogos", "icon": "pad", "items": []}
	# 11/dez: os consoles saíram da barra de categorias e entraram em Jogos, agrupados por empresa
	# (Sony, Nintendo, Sega, Microsoft). by_sys guarda a lista de jogos de cada sistema.
	var by_sys := {}
	for sid in ROM_SYSTEMS:
		by_sys[sid] = {"id": sid, "items": []}
	var originais: Array = []   # DeadZone, SkyDodge, SkySnake…: com o selo SkyStation
	var discos: Array = []
	var c_pc := {"id": "pc", "title": "PC", "icon": "pc", "items": []}
	var c_apps := {"id": "apps", "title": "Apps", "icon": "apps", "items": []}
	var c_power := {"id": "energia", "title": "Energia", "icon": "power", "items": []}
	var c_recent := {"id": "recentes", "title": "Recentes", "icon": "clock", "items": []}
	var c_temas := {"id": "temas", "title": "Temas", "icon": "palette", "items": _temas_itens()}
	var c_shots := {"id": "capturas", "title": "Capturas", "icon": "camera", "items": []}

	_net_load()
	favs = _load_favs()
	apps_nuvem = []
	var apps_sistema: Array = []
	for g in games:
		var it := _game_item(g)
		match str(g["type"]):
			"retro":
				by_sys.get(g["sys"], by_sys["ps1"])["items"].append(it)
				if g.get("disco", false):
					discos.append(it)  # como no PS3: o disco aparece no topo de Jogos
			"windows":
				c_pc["items"].append(it)
			"app", "ferramenta":
				# 17/dez: ícones redondos; jogos na nuvem num grupo "Nuvem"; teste de controle vai para o Sistema
				it["redondo"] = true
				if APPS_NO_SISTEMA.has(str(g["id"])):
					it["action"] = str(APPS_NO_SISTEMA[str(g["id"])])
					apps_sistema.append(it)
				elif str(g.get("grupo", "")) == "nuvem" or APPS_NUVEM.has(str(g["id"])):
					apps_nuvem.append(it)
				else:
					c_apps["items"].append(it)
			"autoral":
				it["original"] = true
				originais.append(it)
			_:
				c_games["items"].append(it)

	var hint_roms := "Copie para ~/skystation/roms/%s, para o pendrive SKYROMS ou para a pasta SKYROMS do HD do PC"
	var hd_estado := _read_text("/run/skystation/skyroms-hd", "")
	if hd_estado.contains("estado=bitlocker"):
		hint_roms += "  (o HD do PC está criptografado com BitLocker: desative-o no Windows para o SkyStation ler)"
	for sid in by_sys:
		if by_sys[sid]["items"].is_empty() and JOGOS_SEMPRE.has(sid):
			var dica: String = hint_roms % sid
			if sid == "ps3" and ps3_info.get("emulador", false) and not ps3_info.get("firmware", false) and not ps3_info.get("pup", false):
				dica = "Envie o PS3UPDAT.PUP pela Central web (Sistema: Firmware do PS3). " + dica
			by_sys[sid]["items"].append(_act("Nenhum jogo de " + str(ROM_SYSTEMS[sid]["badge"]), dica, "", "disc"))

	c_sys["items"] = [
		_act("Trocar de usuário", "Agora: " + profile_name + ("  +  " + jogador2_nome if jogador2_nome != "" else "") +
			"  ·  escolha quem está usando cada controle", "profile", "pad"),
		_act("Usuários", "Criar, renomear, trocar o ícone, excluir e entrar automaticamente ao ligar", "settings:5", "friends"),
		_act("Wi-Fi", "Redes sem fio", "settings:0", "wifi"),
		_act("Bluetooth", "Parear controles e fones", "settings:1", "bt"),
		_act("SkyNetwork", "Amigos, mensagens e saves na nuvem", "settings:4", "skynet"),
		_act("Volume", "Ajuste com ◀ ▶", "slider:volume", "sound"),
		_act("Saída de som", audio_out_txt, "audio_out", "speaker"),
		_act("Brilho da tela", "Ajuste com ◀ ▶", "slider:brilho", "sun"),
		_act("Temas", "Estilo da interface, cor de destaque e papel de parede", "goto:temas", "palette"),
		_act("Modo leve", "Ligado: sem animações nem sons, mais memória para os jogos" if modo_leve else "Desligado", "modo_leve", "gauge"),
		_act("Música ambiente", "Ligada" if music_on else "Desligada", "music", "note"),
		_act("Sons da interface", "Ligados" if sounds_on else "Desligados", "sounds", "note"),
		_act("Bateria e temperatura", _power_txt(), "power_info", "battery"),
		_act("Armazenamento", disk_txt, "storage", "drive"),
		_act("Central web (celular/PC)", _central_txt(), "receive", "download"),
		_act("Modo TV", _tv_txt(), "tv", "monitor"),
		_act("Som de ligar", "Ligado" if not FileAccess.file_exists(conf_dir + "/ligar.off") else "Desligado", "boot_sound", "note"),
		_act("Ligar pelo controle", _wake_txt(), "wake_pad", "pad"),
		_act("Gestos no touchpad", _touch_txt(), "touchpad", "pad"),
		_act("Este aparelho", _hw_txt(), "hwprofile", "info"),
		_act("Medição de desempenho", _fps_txt(), "fps", "gauge"),
		_act("Avisos por cima do jogo", _overlay_txt(), "gamescope", "bell"),
		_act("Intro ao abrir jogo", _intro_txt(), "intro_jogo", "play"),
		_act("Informações do sistema", "Hardware e versão", "settings:3", "info"),
		_act("Atualizar o SkyStation", _update_txt(), "update", "refresh"),
	]
	if profiles.size() < 4 and not profiles.is_empty():
		c_sys["items"].insert(1, _act("Novo perfil", "Cria outro jogador (o nome pode ser trocado na Central web → Saves)", "profile_new", "pad"))
	var prev := _read_text("/opt/skystation.anterior/VERSION", "").strip_edges()
	if prev != "":
		c_sys["items"].append(_act("Voltar à versão anterior", "Se a atualização deu problema: volta para " + prev, "rollback", "refresh"))
	c_sys["items"].append_array(apps_sistema)
	sys_todos = c_sys["items"]
	c_sys["items"] = _sys_visiveis()
	# Favoritos (Fase 6.1) primeiro em cada lista, na mesma ordem de antes
	for c in [c_games, c_pc] + by_sys.values():
		var fav_items: Array = c["items"].filter(func(i): return i.get("fav", false))
		if not fav_items.is_empty():
			c["items"] = fav_items + c["items"].filter(func(i): return not i.get("fav", false))
	# Recentes: os 8 últimos jogados (que ainda existem)
	var by_id := {}
	for g in games:
		by_id[g["id"]] = g
	var recent_ids := playtime.keys().filter(func(k): return by_id.has(k))
	recent_ids.sort_custom(func(a, b): return int(playtime[a].get("last", 0)) > int(playtime[b].get("last", 0)))
	for k in recent_ids.slice(0, 8):
		c_recent["items"].append(_game_item(by_id[k]))
	# Capturas de tela
	for path in shots.slice(0, 40):
		var name: String = str(path).get_file().get_basename()
		var parts := name.split("_")
		var when := parts[-1] if parts.size() > 1 else ""
		var who := "_".join(parts.slice(0, parts.size() - 1)) if parts.size() > 1 else name
		var it := {"title": _shot_title(who), "sub": _shot_date(when), "desc": "", "kind": "shot",
			"path": path, "glyph": "camera", "color": Color(0, 0, 0, 0), "cover": null}
		var tf := _shot_trofeu(str(path))
		if tf != "":   # 11/dez: foto tirada sozinha quando o troféu veio
			it["sub"] = tf + "  ·  " + it["sub"]
			it["trofeu"] = true
		c_shots["items"].append(it)
	# Desligar fica por último: um "A" sem querer ao entrar na categoria não desliga nada.
	c_power["items"] = [
		_act("Modo de espera", "Desliga a tela; o controle ou o botão de ligar acordam o console", "suspend", "moon"),
		_act("Recarregar jogos", "Procura jogos e ROMs de novo", "reload", "search"),
		_act("Reiniciar a interface", "Reabre o SkyStation sem reiniciar", "restart_ui", "refresh"),
		_act("Reiniciar", "Reinicia o console", "reboot", "refresh"),
		_act("Desligar", "Desliga o console", "poweroff", "power"),
	]

	var old_id: String = cats[cat]["id"] if not cats.is_empty() and cat < cats.size() else "jogos"
	cats = [c_sys]
	if not c_recent["items"].is_empty():
		cats.append(c_recent)
	jogos_por_sys = {}
	for sid in by_sys:
		jogos_por_sys[sid] = by_sys[sid]["items"]
	# 17/dez: todos os jogos numa lista só, para a busca, as franquias, os gêneros e os tipos
	jogos_todos = originais + c_games["items"]
	for sid in by_sys:
		for it in by_sys[sid]["items"]:
			if str(it.get("kind", "")) == "game":
				jogos_todos.append(it)
	_explorar_montar()
	jogos_raiz = discos + _explorar_raiz() + originais + c_games["items"] + _jogos_sistemas()
	if jogos_sys != "" and not jogos_por_sys.has(jogos_sys) and not _jogos_filtro(jogos_sys):
		jogos_sys = ""
	c_games["items"] = _jogos_visiveis()
	if jogos_sys != "":
		c_games["title"] = _jogos_titulo(jogos_sys)
	cats.append(c_games)
	if not c_pc["items"].is_empty():
		cats.append(c_pc)
	apps_raiz = c_apps["items"]
	if apps_grupo != "" and apps_nuvem.is_empty():
		apps_grupo = ""
	c_apps["items"] = _apps_visiveis()
	cats.append(c_apps)
	var c_loja := _build_store_cat()
	if not c_loja.is_empty():
		cats.append(c_loja)
	var tl: Array = trophies.get("trofeus", [])
	if not tl.is_empty():
		var c_tro := {"id": "trofeus", "title": "Troféus", "icon": "trophy", "items": []}
		var tier := TROF_CORES
		tl.sort_custom(func(x, y): return int(x["ganho"]) > int(y["ganho"]))
		var nv: Dictionary = trophies.get("nivel", {})
		if not nv.is_empty():   # 11/dez: o nível vem primeiro e abre a janela Troféus
			var n := int(nv.get("nivel", 1))
			c_tro["items"].append(_act("Nível %d  %s" % [n, _estrelas_txt(int(nv.get("estrelas", 1)))],
				"Faixa %s  ·  %d pts, faltam %d para o nível %d  ·  %d de %d troféus  ·  A: ranking e fotos" % [
					str(TROF_FAIXA_NOME.get(str(nv.get("faixa", "bronze")), "Bronze")), int(nv.get("pontos", 0)),
					int(nv.get("prox", 0)) - int(nv.get("pontos", 0)), n + 1, int(trophies.get("ganhos", 0)),
					int(trophies.get("total", 0))], "trofeus_janela", "trophy",
				TROF_CORES.get(str(nv.get("faixa", "bronze")), WHITE)))
		for tr in tl:
			var got := int(tr["ganho"]) > 0
			var when := ("Conquistado em " + _data_hora(int(tr["ganho"]))) if got else "Bloqueado"
			if got and str(tr.get("jogo", "")) != "":
				when += " em " + str(tr["jogo"])
			var foto := str(tr.get("foto", ""))
			var it := _act(str(tr["nome"]), "%s  ·  %s  ·  %s%s" % [str(tr["desc"]), str(tr["nivel"]).capitalize(), when,
				"  ·  A: ver a foto" if foto != "" else ""], "trofeu_foto" if foto != "" else "", "trophy",
				tier.get(str(tr["nivel"]), WHITE) if got else Color(1, 1, 1, 0.25))
			it["path"] = foto
			c_tro["items"].append(it)
		cats.append(c_tro)
	cats.append(_build_net_cat())
	if not c_shots["items"].is_empty():
		cats.append(c_shots)
	cats.append(c_temas)
	cats.append(c_power)
	if c_apps["items"].is_empty():
		cats.erase(c_apps)   # antes de achar a categoria: apagar depois deslocava o índice das seguintes
	cat = 1
	for i in cats.size():
		if cats[i]["id"] == "jogos":
			cat = i
	for i in cats.size():
		if cats[i]["id"] == old_id:
			cat = i
	cat_smooth = float(cat)
	item_smooth = float(_cur_item())


func _refresh_sys_items() -> void:
	# Atualiza só os textos dinâmicos da categoria Sistema (sem perder a posição).
	for c in cats:
		if c["id"] == "temas":
			c["items"] = _temas_itens()
			continue
		if c["id"] != "sistema":
			continue
		for g in c["items"]:   # resumo dos grupos (perfil, bateria do controle…)
			if str(g.get("action", "")).begins_with("grupo:") and str(g["action"]) != "grupo:":
				g["sub"] = _sys_grupo_sub(str(g["action"]).substr(6))
		for it in sys_todos:
			match str(it.get("action", "")):
				"storage":
					it["sub"] = disk_txt
				"theme":
					it["sub"] = _theme_name()
				"wallpaper":
					it["sub"] = _fundo_txt()
				"modo_leve":
					it["sub"] = "Ligado: sem animações nem sons, mais memória para os jogos" if modo_leve else "Desligado"
				"sounds":
					it["sub"] = "Ligados" if sounds_on else "Desligados"
				"fps":
					it["sub"] = _fps_txt()
				"gamescope":
					it["sub"] = _overlay_txt()
				"music":
					it["sub"] = "Ligada" if music_on else "Desligada"
				"power_info":
					it["sub"] = _power_txt()
				"audio_out":
					it["sub"] = audio_out_txt
				"update":
					it["sub"] = _update_txt()
				"boot_sound":
					it["sub"] = "Desligado" if FileAccess.file_exists(conf_dir + "/ligar.off") else "Ligado"
				"intro_jogo":
					it["sub"] = _intro_txt()
				"wake_pad":
					it["sub"] = _wake_txt()
				"tv":
					it["sub"] = _tv_txt()
				"receive":
					it["sub"] = _central_txt()
				"touchpad":
					it["sub"] = _touch_txt()
				"hwprofile":
					it["sub"] = _hw_txt()


# ---------------------------------------------------------------- 11/dez: Sistema em grupos
# A categoria Sistema tinha 25 itens soltos. Agora mostra grupos (Perfis, Conectividade, Áudio…); A entra
# no grupo e B (ou "Voltar") sai. sys_todos guarda todos os itens, como antes.
const SYS_GRUPOS := [
	["perfis", "Perfis", "friends", ["profile", "profile_new", "settings:5"]],
	["conect", "Conectividade", "wifi", ["settings:0", "settings:1", "settings:4", "receive"]],
	["audio", "Áudio", "sound", ["slider:volume", "audio_out", "music", "sounds", "boot_sound"]],
	["tela", "Tela e temas", "palette", ["goto:temas", "slider:brilho", "tv", "gamescope", "intro_jogo"]],
	["controles", "Controles", "pad", ["teste_controles", "wake_pad", "touchpad"]],
	["desempenho", "Desempenho e energia", "gauge", ["power_info", "modo_leve", "fps", "hwprofile"]],
	["armazenamento", "Armazenamento", "drive", ["storage"]],
	["sobre", "Atualização e informações", "refresh", ["update", "rollback", "settings:3"]],
]
var sys_todos: Array = []
var sys_grupo: String = ""


func _sys_filhos(gid: String) -> Array:
	for g in SYS_GRUPOS:
		if g[0] == gid:
			var out: Array = []
			for acao in g[3]:
				for it in sys_todos:
					if str(it.get("action", "")) == acao:
						out.append(it)
			return out
	return []


func _sys_grupo_sub(gid: String) -> String:
	match gid:
		"perfis":
			return "Agora: " + profile_name + ("  +  " + jogador2_nome if jogador2_nome != "" else "") + "  ·  trocar, criar e gerenciar"
		"conect":
			return "Wi-Fi, Bluetooth, SkyNetwork e Central web (celular/PC)"
		"audio":
			return "Volume, saída de som, música ambiente e sons"
		"tela":
			return "Estilo, cor e papel de parede, brilho, modo TV e avisos"
		"controles":
			var b: Array = []
			for i in pad_bats.size():
				b.append("Controle %d: %d%%%s" % [i + 1, int(pad_bats[i][0]), " (carregando)" if bool(pad_bats[i][1]) else ""])
			if b.is_empty():
				b.append("%d ligado%s" % [pads, "" if pads == 1 else "s"])
			return "  ·  ".join(b) + "  ·  teste de controle, ligar pelo controle e touchpad"
		"desempenho":
			return _power_txt() + "  ·  modo leve e medição"
		"sobre":
			return _update_txt()
	return ""


func _sys_visiveis() -> Array:
	if sys_grupo == "":
		var out: Array = []
		for g in SYS_GRUPOS:
			var f := _sys_filhos(g[0])
			if f.size() == 1:
				out.append(f[0])   # grupo de um item só (Armazenamento): o próprio item
			elif not f.is_empty():
				out.append(_act(g[1], _sys_grupo_sub(g[0]), "grupo:" + g[0], g[2]))
		return out
	var filhos := _sys_filhos(sys_grupo)
	filhos.append(_act("Voltar", "Volta para os grupos do Sistema (B também volta)", "grupo:", "refresh"))
	return filhos


func _sys_entrar(gid: String) -> void:
	var antes := sys_grupo
	sys_grupo = gid
	for c in cats:
		if c["id"] == "sistema":
			c["items"] = _sys_visiveis()
			var sel := 0
			if gid == "":   # ao sair, o foco volta para o grupo de onde veio
				for i in c["items"].size():
					if str(c["items"][i].get("action", "")) == "grupo:" + antes:
						sel = i
			item_sel["sistema"] = sel
			if cats[cat]["id"] == "sistema":
				item_smooth = float(sel)


# ---------------------------------------------------------------- 17/dez: Apps com o grupo Nuvem
# Moonlight, Xbox Cloud Gaming e GeForce Now ficam juntos em "Nuvem" (A entra, B ou "Voltar" sai, como os grupos
# do Sistema). O teste de controle saiu de Apps e foi para Sistema → Controles. Um game.json também pode pedir
# o grupo com "grupo": "nuvem".
const APPS_NUVEM := ["moonlight", "xcloud", "geforcenow"]
const APPS_NO_SISTEMA := {"teste-controles": "teste_controles"}
var apps_raiz: Array = []
var apps_nuvem: Array = []
var apps_grupo: String = ""


func _apps_visiveis() -> Array:
	if apps_grupo == "nuvem":
		var lista := apps_nuvem.duplicate()
		lista.append(_act("Voltar", "Volta para Apps (B também volta)", "apps:", "refresh"))
		return lista
	var out := apps_raiz.duplicate()
	if not apps_nuvem.is_empty():
		var nomes: Array = []
		for it in apps_nuvem:
			nomes.append(_titulo_curto(str(it.get("title", ""))))
		var nv := _act("Nuvem", ", ".join(nomes) + "  ·  jogue pela internet ou pelo seu PC", "apps:nuvem", "cloud",
			Color("6366f1"))
		nv["grupo_nuvem"] = true
		nv["redondo"] = true
		out.insert(0, nv)
	return out


func _titulo_curto(t: String) -> String:
	return t.replace(" Cloud Gaming", " Cloud")


func _apps_entrar(gid: String) -> void:
	var antes := apps_grupo
	apps_grupo = gid
	for c in cats:
		if c["id"] != "apps":
			continue
		c["items"] = _apps_visiveis()
		c["title"] = "Nuvem" if gid == "nuvem" else "Apps"
		var sel := 0
		if gid == "":
			for i in c["items"].size():
				if str(c["items"][i].get("action", "")) == "apps:" + antes:
					sel = i
		item_sel["apps"] = sel
		if not cats.is_empty() and cats[cat]["id"] == "apps":
			item_smooth = float(sel)


# ---------------------------------------------------------------- 11/dez: Jogos por empresa
# Os consoles eram uma categoria cada um na barra (PS1, PS2, PS3, PSP, SNES, N64, GC…). Agora ficam dentro de
# Jogos, em ordem de empresa: primeiro o disco no leitor e os originais SkyStation, depois um item por sistema.
# A entra no sistema (a lista de jogos dele) e B ou "Voltar" sai, como os grupos do Sistema.
const EMPRESAS := [
	["Sony", ["ps1", "ps2", "ps3", "ps4", "psp", "vita"]],
	["Nintendo", ["nes", "snes", "n64", "gc", "wii", "wiiu", "switch", "gb", "gba", "nds", "3ds"]],
	["Sega", ["md", "saturn", "dc"]],
	["Microsoft", ["xbox", "x360"]],
]
# aparecem mesmo sem jogos (com a dica de onde copiar); os outros só quando há jogos
const JOGOS_SEMPRE := ["ps1", "ps2", "ps3", "ps4", "psp", "vita", "snes", "n64", "wiiu", "saturn", "dc"]
const SYS_GLIFO := {"ps1": "ps1", "ps2": "ps2", "ps3": "ps3", "psp": "psp", "vita": "vita", "snes": "cartS", "n64": "cart64"}
var jogos_por_sys: Dictionary = {}   # sistema -> itens dos jogos
var jogos_raiz: Array = []           # o que Jogos mostra fora de um sistema
var jogos_sys: String = ""           # sistema aberto dentro de Jogos ("" = a raiz)
var jogos_sel_sys: Dictionary = {}   # sistema -> último jogo em foco


func _empresa(sid: String) -> String:
	for e in EMPRESAS:
		if e[1].has(sid):
			return e[0]
	return ""


func _jogos_n(sid: String) -> int:
	var n := 0
	for it in jogos_por_sys.get(sid, []):
		if str(it.get("kind", "")) == "game":
			n += 1
	return n


func _jogos_sistemas() -> Array:
	var out: Array = []
	for e in EMPRESAS:
		for sid in e[1]:
			var lista: Array = jogos_por_sys.get(sid, [])
			if lista.is_empty():
				continue
			var n := _jogos_n(sid)
			var sd: Dictionary = ROM_SYSTEMS[sid]
			var cs := Color(str(sd["color"]))
			if cs.get_luminance() > 0.7:   # PS3 e DS são quase brancos: a caixa fica cinza-azulada
				cs = cs.darkened(0.55)
			var it := _act(str(sd["name"]), "%s  ·  %s" % [e[0], ("%d jogo%s" % [n, "" if n == 1 else "s"]) if n > 0 else "nenhum jogo ainda"],
				"jogos:" + sid, str(SYS_GLIFO.get(sid, sd.get("icon", "disc"))), cs)
			it["empresa"] = e[0]
			it["sistema"] = sid
			out.append(it)
	return out


func _jogos_visiveis() -> Array:
	if jogos_sys == "":
		if jogos_raiz.is_empty():
			return [_act("Nenhum jogo", "Pastas com game.json em ~/skystation/games", "", "pad")]
		return jogos_raiz
	if _jogos_filtro(jogos_sys):
		return _explorar_lista(jogos_sys)
	var lista: Array = jogos_por_sys.get(jogos_sys, []).duplicate()
	lista.append(_act("Voltar", "Volta para Jogos (B também volta)", "jogos:", "refresh"))
	return lista


func _jogos_entrar(sid: String) -> void:
	var antes := jogos_sys
	for c in cats:
		if c["id"] != "jogos":
			continue
		if antes != "":
			jogos_sel_sys[antes] = int(item_sel.get("jogos", 0))
		jogos_sys = sid
		c["items"] = _jogos_visiveis()
		c["title"] = _jogos_titulo(sid)
		var sel := int(jogos_sel_sys.get(sid, 0)) if sid != "" else 0
		if sid == "explorar" and _jogos_filtro(antes):   # voltou de uma franquia/gênero: foco nela
			for i in c["items"].size():
				if str(c["items"][i].get("action", "")) == "jogos:" + antes:
					sel = i
		if sid == "":   # ao sair, o foco volta para o sistema de onde veio
			for i in c["items"].size():
				if str(c["items"][i].get("action", "")) == "jogos:" + antes:
					sel = i
		item_sel["jogos"] = clampi(sel, 0, maxi(0, c["items"].size() - 1))
		if not cats.is_empty() and cats[cat]["id"] == "jogos":
			item_smooth = float(item_sel["jogos"])


# ---------------------------------------------------------------- ações

func _activate() -> void:
	var it := _cur()
	if it.is_empty():
		return
	if it["kind"] == "game":
		_play("accept")
		_launch(it["game"])
		return
	if it["kind"] == "shot":
		_play("accept")
		_open_viewer()
		return
	var action: String = str(it.get("action", ""))
	if action == "":
		_play("back")
		return
	_play("accept")
	if action.begins_with("friend:"):
		_open_hub(1, action.substr(7))
		return
	if action.begins_with("hub:"):
		_open_hub(int(action.substr(4)))
		return
	if action == "loja_vitrine":
		_store_abrir("")
		return
	if action.begins_with("loja:"):
		_store_abrir(action.substr(5))   # A num item da loja: abre a página dele na vitrine
		return
	if action.begins_with("netplay:"):
		_entrar_netplay(action.substr(8))
		return
	if action.begins_with("net:"):
		_open_settings(4)
		if settings != null:
			settings.call("abrir_acao", action.substr(4))
		return
	if action.begins_with("settings:"):
		_open_settings(int(action.split(":")[1]))
		return
	if action.begins_with("slider:"):
		_open_slider(action.split(":")[1])
		return
	if action.begins_with("estilo:"):
		_set_estilo(action.substr(7))
		return
	if action.begins_with("grupo:"):
		_sys_entrar(action.substr(6))
		return
	if action.begins_with("jogos:"):
		_play("accept")
		_jogos_entrar(action.substr(6))
		return
	if action == "busca":
		_busca_abrir()
		return
	if action.begins_with("apps:"):
		_play("accept" if action != "apps:" else "back")
		_apps_entrar(action.substr(5))
		return
	if action.begins_with("goto:"):
		painel_sel = -1
		for i in cats.size():
			if cats[i]["id"] == action.substr(5):
				cat = i
				item_smooth = float(_cur_item())
				_save_state()
		return
	match action:
		"trofeu_foto":
			_trof_ver_foto(str(_cur().get("path", "")))
			return
		"trofeus_janela":
			_trof_abrir()
			return
		"theme", "fps", "hwprofile", "sounds", "music", "boot_sound", "tv", "touchpad", "wake_pad", "modo_leve", "estilo", "cor", "intro_jogo":
			_abrir_seletor(action, false)
			return
		"wallpaper":
			_fundo_escolher()
			return
		"storage":
			_open_storage()
		"power_info":
			_refresh_status()
			_toast(_power_txt(), 2.8, "battery")
		"audio_out":
			_bg(_run_json.bind(SKY_BIN + "/sky-config", ["audio", "next"]), _on_audio_announce)
		"receive":
			_open_receive()
		"suspend":
			_suspend()
		"boot_sound":
			_toggle_file(conf_dir + "/ligar.off")
			if not FileAccess.file_exists(conf_dir + "/ligar.off"):
				_play_file("ligar")
		"tv":
			_toggle_file(conf_dir + "/tv-grande.off")
			_apply_tv_scale()
			_toast("Interface maior na TV: " + ("desligada" if FileAccess.file_exists(conf_dir + "/tv-grande.off") else "ligada"), 2.5, "monitor")
		"profile":
			_quem_abrir()

		"profile_new":
			_load_profile(["criar"])
			_next_profile()
		"touchpad":
			_toggle_file(conf_dir + "/touchpad.off")
			_refresh_sys_items()
		"hwprofile_antigo":
			# Automático -> Leve -> Potente -> Automático (vale para o próximo jogo aberto)
			var cur := _read_text(conf_dir + "/perfil", "")
			if cur == "":
				_write_text(conf_dir + "/perfil", "leve")
			elif cur == "leve":
				_write_text(conf_dir + "/perfil", "potente")
			else:
				DirAccess.remove_absolute(conf_dir + "/perfil")
			_play("accept")
			_refresh_sys_items()
		"wake_pad":
			_toggle_file(conf_dir + "/acordar.off")
			_toast("Vale a partir do próximo minuto (o sistema aplica sozinho)", 3.0, "pad")
		"music":
			music_on = not music_on
			if music_on:
				DirAccess.remove_absolute(conf_dir + "/musica.off")
			else:
				_write_text(conf_dir + "/musica.off", "1")
		"sounds_antigo":
			sounds_on = not sounds_on
			if sounds_on:
				DirAccess.remove_absolute(conf_dir + "/sons.off")
				_play("accept")
			else:
				_write_text(conf_dir + "/sons.off", "1")
		"fps":
			_toggle_fps()
		"gamescope":
			_toggle_gamescope()
		"update":
			_verificar_update()   # 13.56: só atualiza se houver versão nova (Y força)
		"rollback":
			_start_update(true)
		"reload":
			_reload_games()
			_toast("%d jogo(s) encontrado(s)" % games.size())
		"restart_ui":
			busy_msg = "Reabrindo o SkyStation…"
			quit_at = t + 0.8
		"reboot":
			busy_msg = "Reiniciando…"
			energia_t0 = t
			OS.execute("systemctl", ["reboot"])
		"poweroff":
			busy_msg = "Desligando…"
			energia_t0 = t
			OS.execute("systemctl", ["poweroff"])
	_refresh_sys_items()


func _launch(g: Dictionary) -> void:
	# primeiro a transição; o jogo abre quando a capa chega ao centro (_process → _launch_now)
	if tr_kind != "" or running_pid != -1 or not g.has("exec"):
		return
	tr_kind = "intro" if _intro_ligada(g) else "abrir"
	tr_t = 0.0
	tr_g = g
	if tr_kind == "intro":
		intro_jogo_t = 0.0
		marca.tocar()
	tr_art = art_tex if art_for == str(g.get("id", "")) else null
	tr_from = sel_rect if sel_rect.has_area() else Rect2(size.x * 0.25 - 40, size.y * 0.5 - 52, 78, 104)
	panel_open = false
	queue_redraw()
	if tr_kind == "abrir":
		_launch_now(g, true)   # 17/dez: carrega em paralelo com a transição; ela termina com o jogo abrindo


# 15/dez: a intro da marca roda antes de jogos (não de apps como o Terminal); some no modo leve e pode ser
# desligada em Sistema → Tela e temas → "Intro ao abrir jogo" (arquivo intro.off).
func _intro_ligada(g: Dictionary) -> bool:
	return not modo_leve and str(g.get("type", "")) != "app" and not FileAccess.file_exists(conf_dir + "/intro.off")


func _launch_now(g: Dictionary, em_transicao: bool = false) -> void:
	if not em_transicao:
		tr_kind = ""   # nunca repetir a abertura, mesmo se algo abaixo falhar
	var pid: int
	if FileAccess.file_exists("/opt/skystation/bin/sky-run"):
		pid = OS.create_process("/opt/skystation/bin/sky-run", [g["dir"], g["exec"], g["id"], g["title"]])
	else:
		pid = OS.create_process("/bin/sh", ["-c", "cd \"%s\" && exec %s" % [g["dir"], g["exec"]]])
	if pid <= 0:
		tr_kind = ""
		_toast("Não consegui abrir " + str(g["title"]))
		return
	running_pid = pid
	running_title = g["title"]
	running_id = str(g["id"])
	launch_t = t
	splash_dormindo = false
	sem_foco_t = -1.0
	queue_redraw()
	# A abertura fica animada enquanto o emulador carrega (até a janela do jogo cobrir a tela); quando a
	# janela do jogo toma o foco (ou no teto SPLASH_ANIMADO) o menu dorme: sem redesenho, 4 checagens por segundo.
	Engine.max_fps = 30
	if not em_transicao:
		_esconder_menu_atras()


func _esconder_menu_atras() -> void:
	# o menu sai de trás da abertura só quando a capa já cobriu a tela (sem piscar preto no meio)
	if running_pid == -1:
		return
	bg.visible = false
	bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED   # ondas paradas: o jogo fica com a GPU
	if fundo_video != null:
		fundo_video.paused = true
		fundo_video.visible = false
	if modo_leve:
		store_tex.clear()     # capas da SkyStore (recarregam ao abrir a loja de novo)
	if music != null:
		music.stop()


func _on_foco_saiu() -> void:
	if running_pid != -1:
		sem_foco_t = t   # a janela do jogo apareceu por cima: daqui a pouco o menu dorme


func _on_foco_voltou() -> void:
	sem_foco_t = -1.0
	if running_pid != -1 and splash_dormindo:
		# jogo fechando ou Home: acorda já, para a volta ao menu não ficar presa em 4 quadros por segundo
		splash_dormindo = false
		OS.low_processor_usage_mode = false
		Engine.max_fps = 30
		queue_redraw()


func _on_game_closed() -> void:
	sem_foco_t = -1.0
	running_pid = -1
	abrindo = {}
	DirAccess.remove_absolute(run_dir + "/abrindo.json")
	busy_msg = ""
	tr_kind = "fechar"    # a capa volta do centro para o lugar dela
	tr_t = 0.0
	bg.visible = true
	bg_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if fundo.is_empty() else SubViewport.UPDATE_DISABLED
	if fundo_video != null:
		fundo_video.visible = true
		fundo_video.paused = modo_leve
	OS.low_processor_usage_mode = false
	menu_economia = false
	leve_quieto_t = 0.0
	_apply_power_mode()
	_report_exit()
	reload_at = t + 0.3   # tempo de jogo e capturas novas
	idle_t = 0.0
	cooldown = 0.5
	hold_dir = _nav_dir()
	_refresh_status()


func _report_exit() -> void:
	var msg := _read_text(run_dir + "/last_msg", "")
	var code := _read_text(run_dir + "/last_exit", "-1").to_int()
	var by_home := FileAccess.file_exists(run_dir + "/home_closed")
	if by_home:
		DirAccess.remove_absolute(run_dir + "/home_closed")
	if msg != "":
		_toast(msg, 7.0)
	elif by_home or code == 143:
		_toast("Jogo fechado pelo botão Home")
	elif code > 0:
		var why: String = EXIT_CODES.get(code, "o programa terminou com erro")
		var last := _last_log_line(running_id)
		_toast("Erro E%d: %s%s" % [code, why, ("  ·  " + last) if last != "" else ""], 9.0, "info")


# Códigos de saída (Fase 7.2). Acima de 128 = 128 + número do sinal que matou o processo.
const EXIT_CODES := {
	1: "o emulador/jogo relatou um erro", 2: "opção ou arquivo inválido", 3: "o SkyStation não conseguiu preparar o jogo",
	97: "a pasta do jogo não existe mais", 124: "demorou demais e foi encerrado",
	126: "sem permissão para executar o programa", 127: "programa/emulador não encontrado (não instalado?)",
	132: "instrução ilegal (SIGILL): este processador não suporta o emulador",
	134: "o emulador abortou (SIGABRT): erro interno dele",
	135: "erro de leitura (SIGBUS): arquivo ou mídia com defeito",
	136: "erro de cálculo (SIGFPE) no emulador",
	137: "encerrado à força (SIGKILL): provável falta de memória",
	139: "falha de memória (SIGSEGV) no emulador ou no driver de vídeo",
	141: "canal fechado (SIGPIPE)", 255: "erro geral ao iniciar",
}


func _last_log_line(game_id: String) -> String:
	# última linha útil do log do jogo, para o aviso de erro dizer o motivo (log completo em ~/.local/state/skystation/games)
	if game_id == "":
		return ""
	var txt := _read_text(home_dir + "/.local/state/skystation/games/" + game_id + ".log", "")
	var lines := txt.split("\n", false)
	for i in range(lines.size() - 1, -1, -1):
		var l := lines[i].strip_edges()
		if l != "" and not l.begins_with("===") and not l.begins_with("gamemode"):
			return l.left(110)
	return ""


func _open_settings(section: int = -1) -> void:
	if settings == null:
		var script = load("res://settings.gd")
		if script == null or not script.can_instantiate():
			_toast("Configurações indisponíveis (erro no script)", 4.0)
			return
		settings = script.new()
		settings.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(settings)
		settings.closed.connect(_on_settings_closed)
	settings.set("CYAN", accent)  # Configurações na mesma cor de destaque do tema
	settings.open(section)


# ---------------------------------------------------------------- 13.25: SkyNetwork em tela cheia (skynet.gd)

var hub: Control = null


func _open_hub(aba: int = 0, amigo: String = "") -> void:
	if hub == null:
		var script = load("res://skynet.gd")
		if script == null or not script.can_instantiate():
			_open_settings(4)   # sem a tela nova: a lista antiga das Configurações
			return
		hub = script.new()
		hub.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(hub)
		hub.closed.connect(_on_hub_closed)
		hub.abrir_jogo.connect(_hub_jogo)
		hub.abrir_netplay.connect(func(id: String):
			hub.visible = false
			_on_hub_closed()
			_entrar_netplay(id))
		hub.abrir_config.connect(func(secao: int):
			hub.visible = false
			_open_settings(secao))
	hub.call("abrir", aba, amigo, accent)


func _on_hub_closed() -> void:
	status_t = 0.0
	cooldown = 0.35
	hold_dir = _nav_dir()
	_net_load()


func _hub_jogo(jogo_id: String) -> void:
	for g in games:
		if str(g.get("id", "")) == jogo_id:
			hub.visible = false
			_on_hub_closed()
			_launch(g)
			return
	_toast("Você não tem esse jogo neste console", 3.5, "disc")


func _on_settings_closed() -> void:
	status_t = 0.0   # entrou na rede, aceitou um amigo… o menu reflete na hora
	_load_profile()   # 13.21: o Jogador 2 pode ter entrado com o ID dele
	cooldown = 0.35
	hold_dir = _nav_dir()
	_play("back")


func _fps_on() -> bool:
	return FileAccess.file_exists(conf_dir + "/mangohud.on") or FileAccess.file_exists(conf_dir + "/bench.on")


# 11.7: três modos. 0 = desligada; 1 = só grava (nada na tela); 2 = contador na tela + grava
func _bench_modo() -> int:
	if FileAccess.file_exists(conf_dir + "/mangohud.on"):
		return 2
	if FileAccess.file_exists(conf_dir + "/bench.on"):
		return 1
	return 0


func _fps_txt() -> String:
	match _bench_modo():
		2:
			return "Contador na tela + gravação (jogos e sistema)"
		1:
			return "Só gravação, sem contador (jogos e sistema)"
	return "Desligada"


# Fase 9.3: avisos por cima do jogo = trocar o compositor cage pelo gamescope (vale ao reabrir)
func _gamescope_on() -> bool:
	return _read_text(conf_dir + "/compositor", "cage").strip_edges() == "gamescope"


func _overlay_txt() -> String:
	if OS.get_environment("SKY_COMPOSITOR") == "gamescope":
		return "Ligado (gamescope). A desliga e reabre o menu"
	if FileAccess.file_exists(conf_dir + "/compositor.falhou"):
		return "O gamescope falhou ao abrir; voltou ao normal. A tenta de novo"
	if not FileAccess.file_exists("/usr/bin/gamescope"):
		return "Precisa do gamescope: use Atualizar o SkyStation com internet"
	return "Desligado. A liga (experimental) e reabre o menu"


func _toggle_gamescope() -> void:
	var ligado: bool = OS.get_environment("SKY_COMPOSITOR") == "gamescope" or _gamescope_on()
	if not ligado and not FileAccess.file_exists("/usr/bin/gamescope"):
		_toast("Instale o gamescope: Sistema → Atualizar o SkyStation (com internet)", 4.0, "bell")
		return
	_write_text(conf_dir + "/compositor", "cage" if ligado else "gamescope")
	DirAccess.remove_absolute(conf_dir + "/compositor.falhou")
	busy_msg = "Voltando ao modo normal…" if ligado else "Reabrindo com o gamescope…"
	quit_at = t + 1.2   # a sessão reabre sozinha com o compositor novo (e volta ao cage se ele falhar)


func _set_bench(m: int) -> void:
	DirAccess.remove_absolute(conf_dir + "/bench.on")
	DirAccess.remove_absolute(conf_dir + "/mangohud.on")
	match m:
		1:
			_write_text(conf_dir + "/bench.on", "1")
			_toast("Medição ligada: grava jogos e sistema em SKYROMS/benchmarks, sem contador na tela", 4.0)
		2:
			_write_text(conf_dir + "/mangohud.on", "1")
			_toast("Medição com contador de FPS na tela + gravação")
		_:
			DirAccess.remove_absolute(run_dir + "/menu.fps")
			_toast("Medição de desempenho desligada")
	bench_menu = _fps_on()


func _toggle_fps() -> void:
	# desligada → só gravação → contador na tela → desligada
	match _bench_modo():
		0:
			_write_text(conf_dir + "/bench.on", "1")
			_toast("Medição ligada: grava jogos e sistema em SKYROMS/benchmarks, sem contador na tela", 4.0)
		1:
			DirAccess.remove_absolute(conf_dir + "/bench.on")
			_write_text(conf_dir + "/mangohud.on", "1")
			_toast("Medição com contador de FPS na tela + gravação")
		_:
			DirAccess.remove_absolute(conf_dir + "/mangohud.on")
			DirAccess.remove_absolute(conf_dir + "/bench.on")
			DirAccess.remove_absolute(run_dir + "/menu.fps")
			_toast("Medição de desempenho desligada")
	bench_menu = _fps_on()


func _forcar_no_y() -> bool:
	return str(_cur().get("action", "")) == "update"


func _rotulo_y() -> String:
	# texto do botão Y nas dicas da tela: em cima de "Atualizar o SkyStation" ele força a reinstalação
	return "Forçar atualização" if _forcar_no_y() else "Opções"


func _commit_atual() -> String:
	var m := RegEx.create_from_string("\\(([0-9a-f]{7})\\)").search(version_txt)
	return m.get_string(1) if m != null else ""


func _verificar_update() -> void:
	# 13.56: confere a versão antes; na mais nova só avisa (sem baixar nem reinstalar nada)
	if busy_thread != null:
		return
	var cur := _commit_atual()
	if cur == "":
		_start_update()   # instalado pela pasta da VM: não há commit para comparar
		return
	busy_msg = "Procurando versão nova…"
	_bg(_fetch_remote_sha, _on_verificado.bind(cur))


func _on_verificado(sha: String, cur: String) -> void:
	busy_msg = ""
	if sha == "":
		_toast("Não consegui ver se há versão nova: confira a internet (Y força a atualização)", 5.0, "refresh")
	elif sha == cur:
		update_sha = ""
		_refresh_sys_items()
		_toast("Você já tem a versão mais nova: " + version_txt.strip_edges(), 4.0, "refresh")
		_play("accept")
	else:
		update_sha = sha
		_start_update()


func _start_update(rollback: bool = false) -> void:
	if busy_thread != null:
		return
	upd_pct = -1.0 if rollback else 0.0
	upd_bar = 0.0
	UPD_REQ = "/var/lib/skystation/pedidos/" + ("reverter" if rollback else "atualizar")
	busy_msg = "Voltando para a versão anterior…" if rollback else "Baixando a versão mais nova do SkyStation…"
	busy_thread = Thread.new()
	busy_thread.start(_update_worker)


const UPD_DIR := "/var/lib/skystation/atualizar"
var UPD_REQ := "/var/lib/skystation/pedidos/atualizar"
var update_stop: bool = false


func _update_worker() -> void:
	# Fase 5.7.2: sem sudo. O menu cria um pedido e o systemd roda a atualização como root.
	if not DirAccess.dir_exists_absolute(UPD_REQ.get_base_dir()):
		var out: Array = []
		var code := OS.execute("sudo", ["-n", "/usr/local/bin/skystation-atualizar", "--github"], out, true)
		call_deferred("_update_done", code, "\n".join(out))
		return
	var estado := UPD_DIR + "/estado"
	var antes := FileAccess.get_modified_time(estado) if FileAccess.file_exists(estado) else 0
	var prog := UPD_DIR + "/progresso"
	var prog_antes := FileAccess.get_modified_time(prog) if FileAccess.file_exists(prog) else 0
	var f := FileAccess.open(UPD_REQ, FileAccess.WRITE)
	if f == null:
		call_deferred("_update_done", 1, "não consegui fazer o pedido de atualização")
		return
	f.store_string("1\n")
	f.close()
	var esperou := 0.0
	var comecou := false
	while not update_stop:
		OS.delay_msec(500)
		esperou += 0.5
		var mudou := FileAccess.file_exists(estado) and FileAccess.get_modified_time(estado) > antes
		var st := _read_text(estado, "").strip_edges() if mudou else ""
		if st == "rodando":
			comecou = true
			# 13.56: "porcentagem texto" escrito pelos scripts; versões antigas do script só têm o log
			var pl := _read_text(prog, "").strip_edges() if FileAccess.file_exists(prog) \
				and FileAccess.get_modified_time(prog) >= prog_antes and FileAccess.get_modified_time(prog) >= antes else ""
			var sp := pl.find(" ")
			if sp > 0 and pl.left(sp).is_valid_int():
				call_deferred("_update_pct", float(pl.left(sp).to_int()), pl.substr(sp + 1))
			else:
				var ult := _last_line(_read_text(UPD_DIR + "/log", ""))
				if ult != "":
					call_deferred("_update_progress", ult)
		elif st == "ok" or st == "erro":
			var txt := _read_text(UPD_DIR + "/log", "")
			call_deferred("_update_done", 0 if st == "ok" else 1, txt)
			return
		if not comecou and esperou > 15.0:
			call_deferred("_update_done", 1, "o serviço de atualização não respondeu. Rode uma vez no terminal: sudo skystation-atualizar")
			return
		if esperou > 1500.0:
			call_deferred("_update_done", 1, "a atualização demorou demais. Confira a internet e tente de novo")
			return


func _last_line(txt: String) -> String:
	var ult := ""
	for l in txt.split("\n"):
		if l.strip_edges() != "":
			ult = l.strip_edges()
	return ult


func _update_progress(line: String) -> void:
	if busy_thread == null:
		return
	if line.begins_with("==> "):
		line = line.substr(4)
	busy_msg = "Atualizando: " + line.left(70)


func _update_pct(pct: float, txt: String) -> void:
	if busy_thread == null:
		return
	if upd_pct >= 0.0:
		upd_pct = maxf(upd_pct, clampf(pct, 0.0, 100.0))
	busy_msg = txt.left(70) if txt != "" else busy_msg


func _update_done(code: int, out: String) -> void:
	busy_thread.wait_to_finish()
	busy_thread = null
	if code == 0:
		busy_msg = "Pronto! Reabrindo o SkyStation…"
		if upd_pct >= 0.0:
			upd_pct = 100.0
		quit_at = t + 2.0
		_play("chime")
	else:
		busy_msg = ""
		upd_pct = -1.0
		var line := _last_line(out)
		if out.contains("a password is required") or (code == 1 and line == ""):
			line = "falta permissão. Rode uma vez no terminal: sudo skystation-atualizar"
		_toast("Não foi possível atualizar: " + line, 7.0)


# ---------------------------------------------------------------- painel de opções (Y / Start)

func _toggle_panel() -> void:
	confirm_delete = false   # 9.0: fechar a confirmação com B não pode deixar o próximo "Apagar" já confirmado
	panel_open = not panel_open
	if panel_open:
		var it := _cur()
		panel_items = []
		if it.get("kind", "") == "game":
			panel_items.append(["Jogar", "play"])
			if not it["game"].get("disco", false):
				panel_items.append(["Tirar dos favoritos" if it.get("fav", false) else "Favoritar ★", "fav"])
			if it["game"].get("disco", false):
				panel_items.append(["Copiar disco para o console", "copy_disc:interno"])
				if skyroms_present and skyroms_rw:
					panel_items.append(["Copiar disco para o " + skyroms_nome, "copy_disc:skyroms"])
				panel_items.append(["Ejetar disco", "eject"])
			if it["game"].get("sys", "") == "ps2":
				panel_items.append(["Desempenho: " + SPEED_NAMES[_ps2_speed(it["game"]["id"])], "ps2_speed"])
			if _fg_pode(it["game"]):   # 13.38: Lossless Scaling (lsfg-vk) nos jogos de PC
				panel_items.append(["Geração de quadros: " + _fg_nome(_fg_mult(str(it["game"]["id"]))), "fg"])
			var gpath := str(it["game"].get("path", ""))
			if gpath != "":
				if gpath.begins_with("/mnt/skyroms/"):
					if skyroms_rw:
						panel_items.append(["Mover para o console", "move:interno"])
				elif skyroms_present and skyroms_rw and not gpath.begins_with("/mnt/skystation/"):
					panel_items.append(["Mover para o " + skyroms_nome, "move:skyroms"])
				if it["game"].get("sys", "") == "ps2" and gpath.get_extension().to_lower() == "iso":
					panel_items.append(["Conferir cópia", "verify"])
				if it["game"].get("sys", "") in ["ps1", "ps2"] and gpath.get_extension().to_lower() in ["cue", "iso", "img"]:
					panel_items.append(["Compactar (CHD): ocupa menos espaço", "compress"])
				panel_items.append(["Apagar jogo", "delete_game"])
		var acao_it := str(it.get("action", ""))
		if acao_it.begins_with("loja:"):
			var li := _loja_item(acao_it.substr(5))
			if not li.is_empty() and li.has("acoes"):
				for b in li["acoes"]:
					if str(b[1]) != "":
						panel_items.append([str(b[0]), "loja_do:" + str(b[1])])
			elif not li.is_empty() and bool(li.get("instalavel", true)):
				var tem := _nulo(li.get("instalado"))
				if tem == "":
					panel_items.append(["Baixar e instalar", "loja_do:baixar"])
				else:
					if bool(li.get("atualizar", false)):
						panel_items.append(["Atualizar para a versão " + _loja_versao(li), "loja_do:baixar"])
					panel_items.append(["Abrir", "loja_do:abrir"])
					panel_items.append(["Remover do console", "loja_do:remover"])
		if it.get("kind", "") == "shot":
			panel_items.append(["Ver captura", "play"])
			panel_items.append(["Apagar captura", "delete_shot"])
		panel_items.append(["Medição de desempenho: " + ["desligada", "só gravação", "com contador"][_bench_modo()], "fps"])
		panel_items.append(["Estilo: " + str(Estilos.NOMES[estilo]), "estilo"])
		if estilo == "ps3":
			panel_items.append(["Tema: " + _theme_name(), "theme"])
		else:
			panel_items.append(["Cor de destaque: " + _cor_txt(), "cor"])
		panel_items.append(["Recarregar jogos", "reload"])
		panel_items.append(["Configurações", "settings"])
		panel_items.append(["Fechar", "close"])
		panel_sel = 0
		_play("accept")
	else:
		_play("back")


func _panel_choose() -> void:
	var a: String = panel_items[panel_sel][1]
	if a in ["ps2_speed", "fg", "fps", "theme", "estilo", "cor"]:
		_abrir_seletor(a, true)
		return
	panel_open = false
	if a != "delete_game" and a != "loja_do:remover":
		confirm_delete = false
	if a.begins_with("loja_do:"):
		var acao_l := str(_cur().get("action", ""))
		if acao_l.begins_with("loja:"):
			_loja_acao(acao_l.substr(5), a.substr(8))
		return
	if a.begins_with("copy_disc:"):
		_run_job(["copiar-disco", a.split(":")[1]], "Copiando o disco…")
		return
	if a == "verify":
		_run_job(["conferir", str(_cur()["game"]["path"])], "Conferindo a cópia…")
		return
	if a == "compress":
		var itc := _cur()
		_run_job(["compactar", str(itc["game"]["path"])], "Compactando " + str(itc.get("title", "")) + "…")
		return
	if a == "fav":
		_toggle_fav(str(_cur()["game"]["id"]))
		return
	if a == "ps2_speed":
		_cycle_ps2_speed(str(_cur()["game"]["id"]))
		return
	if a == "fg":
		_cycle_fg(str(_cur()["game"]["id"]))
		return
	if a.begins_with("move:"):
		var it := _cur()
		_run_job(["mover", str(it["game"]["path"]), a.split(":")[1]], "Movendo " + str(it.get("title", "")) + "…")
		return
	match a:
		"play":
			_activate()
		"fps":
			_toggle_fps()
			_refresh_sys_items()
		"theme":
			var i := THEME_ORDER.find(theme_key)
			theme_key = THEME_ORDER[(i + 1) % THEME_ORDER.size()]
			_write_text(conf_dir + "/tema", theme_key)
			_apply_theme(false)
			_refresh_sys_items()
		"reload":
			_reload_games()
			_toast("%d jogo(s) encontrado(s)" % games.size())
		"settings":
			_open_settings(-1)
		"delete_game":
			var it := _cur()
			if not confirm_delete:
				confirm_delete = true
				panel_open = true
				panel_items = [["Confirmar: apagar " + str(it.get("title", "")), "delete_game"], ["Cancelar", "close"]]
				panel_sel = 1
				return
			confirm_delete = false
			_run_job(["apagar", str(it["game"]["path"])], "Apagando " + str(it.get("title", "")) + "…")
		"eject":
			if FileAccess.file_exists(SKY_BIN + "/sky-disco"):
				OS.create_process(SKY_BIN + "/sky-disco", ["ejetar"])
				_toast("Ejetando o disco…", 2.0, "disc")
		"delete_shot":
			var it := _cur()
			if it.get("kind", "") == "shot":
				DirAccess.remove_absolute(str(it["path"]))
				_reload_games()
				_toast("Captura apagada", 2.0, "camera")
		_:
			_play("back")


# ---------------------------------------------------------------- tema, status, estado

func _abrir_seletor(a: String, do_painel: bool) -> void:
	var gid := ""
	if do_painel and _cur().get("kind", "") == "game":
		gid = str(_cur()["game"]["id"])
	var liga := [["Ligado", true], ["Desligado", false]]
	match a:
		"ps2_speed":
			var o := []
			for k in SPEED_ORDER:
				o.append([SPEED_NAMES[k], k])
			_picker_open("Desempenho (PS2)", o, _ps2_speed(gid), func(v): _set_ps2_speed(gid, str(v)))
		"fg":
			var o := []
			for m in FG_ORDEM:
				o.append([_fg_nome(m).capitalize() if m < 2 else str(m) + "x", m])
			_picker_open("Geração de quadros", o, _fg_mult(gid), func(v): _set_fg(gid, int(v)))
		"fps":
			_picker_open("Medição de desempenho", [["Desligada", 0], ["Só gravação", 1], ["Com contador na tela", 2]],
				_bench_modo(), func(v): _set_bench(int(v)))
		"theme":
			var o := []
			for k in THEME_ORDER:
				o.append(["Automático (muda com a hora)" if k == "auto" else str(THEMES[k][0]), k])
			_picker_open("Tema", o, theme_key, func(v):
				theme_key = str(v)
				_write_text(conf_dir + "/tema", theme_key)
				_apply_theme(false)
				_refresh_sys_items())
		"estilo":
			var o := []
			for k in Estilos.LISTA:
				o.append([str(Estilos.NOMES[k]) + ("  (recomendado)" if k == Estilos.PADRAO else ""), k])
			_picker_open("Estilo da interface", o, estilo, func(v): _set_estilo(str(v)))
		"cor":
			var o := []
			for c in CORES:
				o.append([str(c[0]), str(c[1])])
			_picker_open("Cor de destaque", o, cor_key, func(v):
				cor_key = str(v)
				if cor_key == "":
					DirAccess.remove_absolute(conf_dir + "/cor")
				else:
					_write_text(conf_dir + "/cor", cor_key)
				_apply_theme(true)
				_toast("Cor de destaque: " + _cor_txt(), 2.5, "palette")
				_refresh_sys_items())
		"hwprofile":
			_picker_open("Perfil de desempenho", [["Automático", ""], ["Leve (bateria)", "leve"], ["Potente (na tomada)", "potente"]],
				_read_text(conf_dir + "/perfil", "").strip_edges(), func(v):
					if str(v) == "":
						DirAccess.remove_absolute(conf_dir + "/perfil")
					else:
						_write_text(conf_dir + "/perfil", str(v))
					_refresh_sys_items())
		"sounds":
			_picker_open("Sons do menu", liga, sounds_on, func(v):
				sounds_on = bool(v)
				if sounds_on:
					DirAccess.remove_absolute(conf_dir + "/sons.off")
				else:
					_write_text(conf_dir + "/sons.off", "1")
				_refresh_sys_items())
		"music":
			_picker_open("Música do menu", liga, music_on, func(v):
				music_on = bool(v)
				if music_on:
					DirAccess.remove_absolute(conf_dir + "/musica.off")
				else:
					_write_text(conf_dir + "/musica.off", "1")
				_refresh_sys_items())
		"modo_leve":
			_picker_open("Modo leve", [["Ligado (mais desempenho nos jogos)", true], ["Desligado (animações e sons)", false]],
				modo_leve, func(v):
					modo_leve = bool(v)
					if modo_leve:
						_write_text(conf_dir + "/modo-leve", "1")
					else:
						DirAccess.remove_absolute(conf_dir + "/modo-leve")
					var ad := RenderingServer.get_video_adapter_name().to_lower()
					low_gfx = modo_leve or ad.contains("llvmpipe") or ad.contains("softpipe") or FileAccess.file_exists(conf_dir + "/visual.leve")
					_apply_power_mode()
					_toast("Modo leve ligado: ondas paradas, sem brilho, sons e música" if modo_leve else "Modo leve desligado", 3.0, "gauge"))
		"boot_sound", "tv", "touchpad", "wake_pad", "intro_jogo":
			var arq: String = {"boot_sound": "/ligar.off", "tv": "/tv-grande.off", "touchpad": "/touchpad.off", "wake_pad": "/acordar.off",
				"intro_jogo": "/intro.off"}[a]
			var nome: String = {"boot_sound": "Som ao ligar", "tv": "Interface maior na TV", "touchpad": "Touchpad do controle",
				"wake_pad": "Ligar pelo controle", "intro_jogo": "Intro ao abrir jogo"}[a]
			_picker_open(nome, liga, not FileAccess.file_exists(conf_dir + arq), func(v):
				if bool(v):
					DirAccess.remove_absolute(conf_dir + arq)
				else:
					_write_text(conf_dir + arq, "1")
				if a == "tv":
					_apply_tv_scale()
				if a == "boot_sound" and bool(v):
					_play_file("ligar")
				_refresh_sys_items())


func _intro_txt() -> String:
	if FileAccess.file_exists(conf_dir + "/intro.off"):
		return "Desligada"
	return "Ligada: o símbolo SkyStation antes de cada jogo (A ou B pula)" + ("  ·  pausada no modo leve" if modo_leve else "")


func _fundo_txt() -> String:
	if fundo.is_empty():
		return "Ondas do SkyStation"
	return str(fundo.get("arquivo", "")).get_file().get_basename() + ("  ·  animado" if str(fundo.get("tipo", "")) == "video" else "")


func _fundo_escolher() -> void:
	_toast("Procurando papéis de parede no HD…", 2.0, "palette")
	_bg(_run_json.bind(SKY_BIN + "/sky-fundo", ["listar"]), func(r):
		var opts := [["Ondas do SkyStation (padrão)", ""]]
		if typeof(r) == TYPE_DICTIONARY:
			for i in r.get("itens", []):
				opts.append([str(i["nome"]) + ("  (animado)" if str(i["tipo"]) == "video" else ""), str(i["arquivo"])])
		if opts.size() == 1:
			_toast("Nenhum papel de parede achado: Atualize o SkyStation ou crie a pasta \"wallpapers\" no HD", 6.0, "palette")
			return
		_picker_open("Papel de parede", opts, str(fundo.get("arquivo", "")), func(v): _fundo_definir(str(v))))


func _fundo_definir(arq: String) -> void:
	if arq == "":
		_fundo_aplicar({})
		_write_text(conf_dir + "/fundo", "{}")
		_refresh_sys_items()
		return
	busy_msg = "Preparando o papel de parede…"
	_bg(_run_json.bind(SKY_BIN + "/sky-fundo", ["preparar", arq]), func(r):
		busy_msg = ""
		if typeof(r) != TYPE_DICTIONARY or not bool(r.get("ok", false)):
			_toast("Papel de parede: " + (str(r.get("error", "falhou")) if typeof(r) == TYPE_DICTIONARY else "falhou"), 5.0, "palette")
			return
		var f := {"arquivo": arq, "pronto": str(r["pronto"]), "tipo": str(r["tipo"])}
		_write_text(conf_dir + "/fundo", JSON.stringify(f))
		_fundo_aplicar(f)
		_refresh_sys_items())


func _fundo_aplicar(f: Dictionary) -> void:
	# Imagem: vira a textura do fundo (cobrindo a tela sem distorcer). Vídeo: um VideoStreamPlayer em loop
	# atrás do menu. Vazio: volta às ondas. Arquivo sumido (HD desconectado): fica nas ondas.
	if fundo_video != null:
		fundo_video.queue_free()
		fundo_video = null
	fundo = {}
	bg.texture = bg_vp.get_texture()
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	var pronto := str(f.get("pronto", ""))
	if pronto == "" or not FileAccess.file_exists(pronto):
		bg_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return
	if str(f.get("tipo", "")) == "imagem":
		var img := Image.load_from_file(pronto)
		if img == null or img.is_empty():
			return
		bg.texture = ImageTexture.create_from_image(img)
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	else:
		var st := VideoStreamTheora.new()
		st.file = pronto
		fundo_video = VideoStreamPlayer.new()
		fundo_video.stream = st
		fundo_video.expand = true
		fundo_video.volume_db = -80.0
		fundo_video.set_anchors_preset(Control.PRESET_FULL_RECT)
		fundo_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fundo_video.show_behind_parent = true
		fundo_video.finished.connect(func(): fundo_video.play())   # loop
		add_child(fundo_video)
		move_child(fundo_video, bg.get_index() + 1)
		fundo_video.play()
	fundo = f
	bg_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _picker_open(title: String, opts: Array, cur, cb: Callable) -> void:
	var sel := 0
	for i in opts.size():
		if opts[i][1] == cur:
			sel = i
	picker = {"title": title, "opts": opts, "sel": sel, "cur": cur, "cb": cb}
	_play("accept")


func _picker_pick() -> void:
	var v = picker["opts"][int(picker["sel"])][1]
	var cb: Callable = picker["cb"]
	picker = {}
	panel_open = false
	_play("accept")
	cb.call(v)
	_refresh_sys_items()


func _draw_picker(w: float, h: float) -> void:
	# Lista por cima do painel/menu, como no PS4: o valor atual marcado com ●, a escolha com o destaque.
	var e := picker_t * picker_t * (3.0 - 2.0 * picker_t)
	var opts: Array = picker["opts"]
	var bw := 440.0
	var step := 52.0
	var bh := 86.0 + step * opts.size()
	var x := w * 0.5 - bw * 0.5
	var y := clampf(h * 0.5 - bh * 0.5, 40.0, h - bh - 40.0) + (1.0 - e) * 24.0
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.45 * e))
	_rrect(Rect2(x, y, bw, bh), Color(palette[1].darkened(0.45), 0.97 * e), 16, Color(accent, 0.45 * e), 1)
	_text(str(picker["title"]), Vector2(x + 32, y + 46), 22, Color(WHITE, e), true)
	for i in opts.size():
		var yy := y + 76.0 + i * step
		var on := i == int(picker["sel"])
		var atual: bool = opts[i][1] == picker["cur"]
		if on:
			_rrect(Rect2(x + 16, yy, bw - 32, step - 8), Color(accent, 0.22 * e), 10, Color(accent, 0.6 * e), 1)
		_cv.draw_circle(Vector2(x + 40, yy + (step - 8) * 0.5), 6.0, Color(accent if atual else MUTED, (1.0 if atual else 0.35) * e))
		_text(str(opts[i][0]), Vector2(x + 62, yy + 30), 19, Color(WHITE if on else MUTED, e), on)


func _cor_txt() -> String:
	for c in CORES:
		if str(c[1]) == cor_key:
			return str(c[0])
	return "Personalizada"


func _temas_itens() -> Array:
	# Design 2.0: a aba Temas: um item por estilo (A aplica na hora), cor de destaque, papel de parede e,
	# para o estilo clássico, as cores das ondas
	var o: Array = []
	for k in Estilos.LISTA:
		var sub := ("Em uso  ·  " if k == estilo else "") + ("Recomendado  ·  " if k == Estilos.PADRAO else "") + str(Estilos.DESCR[k])
		var cor: Color = Estilos.DESTAQUE.get(k, Color("4fd1ff"))
		var item := _act("Estilo " + str(Estilos.NOMES[k]) + ("  ✓" if k == estilo else ""), sub, "estilo:" + k, "palette", cor)
		# 11/dez: a captura de como o estilo fica, como capa e como fundo quando o item está em foco
		var previa := ProjectSettings.globalize_path("res://previas/" + k + ".webp")
		if FileAccess.file_exists(previa):
			item["previa"] = previa
			item["cover"] = _previa_capa(k, previa)
		o.append(item)
	o.append(_act("Brilho da tela", "Ajuste com ◀ ▶", "slider:brilho", "sun"))
	o.append(_act("Cor de destaque", _cor_txt(), "cor", "palette"))
	o.append(_act("Papel de parede", _fundo_txt(), "wallpaper", "palette"))
	o.append(_act("Cores do estilo clássico", _theme_name(), "theme", "palette"))
	return o


var previa_capas: Dictionary = {}


func _previa_capa(k: String, path: String) -> Texture2D:
	if not previa_capas.has(k):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.resize(480, int(img.get_height() * 480.0 / img.get_width()), Image.INTERPOLATE_BILINEAR)
			previa_capas[k] = ImageTexture.create_from_image(img)
		else:
			previa_capas[k] = null
	return previa_capas[k]


func _set_estilo(k: String) -> void:
	if not Estilos.LISTA.has(k):
		return
	estilo = k
	painel_sel = -1
	_write_text(conf_dir + "/estilo", estilo)
	_apply_theme(true)
	_refresh_sys_items()
	_toast("Estilo: " + str(Estilos.NOMES[k]), 2.5, "palette")


func _theme_name() -> String:
	if theme_key == "auto":
		return "Automático (" + str(THEMES[_auto_theme()][0]) + ")"
	return str(THEMES[theme_key][0])


func _auto_theme() -> String:
	var h: int = Time.get_datetime_dict_from_system()["hour"]
	if h >= 6 and h < 11:
		return "oceano"
	if h >= 11 and h < 17:
		return "aurora"
	if h >= 17 and h < 20:
		return "crepusculo"
	return "noite"


func _apply_theme(instant: bool) -> void:
	var key := _auto_theme() if theme_key == "auto" else theme_key
	palette = THEMES[key]
	accent = palette[4]
	if estilo != "ps3":
		accent = Estilos.DESTAQUE[estilo]
	if cor_key != "":
		accent = Color(cor_key)
	bg_mat.set_shader_parameter("col_top", palette[1])
	bg_mat.set_shader_parameter("col_bot", palette[2])
	bg_mat.set_shader_parameter("wave_col", palette[3])
	if not instant:
		_toast("Tema: " + _theme_name())


func _refresh_status() -> void:
	_read_central()
	status_t = 5.0
	pads = Input.get_connected_joypads().size()
	wifi_q = -1
	var wl := _read_text("/proc/net/wireless", "")
	for line in wl.split("\n"):
		if line.contains(":") and not line.contains("|"):
			var parts := line.split(" ", false)
			if parts.size() > 2:
				wifi_q = int(parts[2].replace(".", ""))
	_skyroms_check()
	_pc_check()
	var mounts := ["/"]
	if skyroms_present:
		mounts.append("/mnt/skyroms")
	var out: Array = []
	if OS.execute("df", PackedStringArray(["-B1", "--output=avail,size"] + mounts), out, false) == 0 and out.size() > 0:
		var lines: PackedStringArray = str(out[0]).strip_edges().split("\n")
		var free_t := 0.0
		var size_t := 0.0
		var parts: Array = []
		for i in range(1, lines.size()):
			var nums := lines[i].split(" ", false)
			if nums.size() >= 2:
				free_t += float(nums[0])
				size_t += float(nums[1])
				parts.append("%s %.1f de %.1f GB livres" % ["Sistema" if i == 1 else "SKYROMS",
					float(nums[0]) / 1e9, float(nums[1]) / 1e9])
		disk_txt = "%.1f GB livres de %.1f GB" % [free_t / 1e9, size_t / 1e9]
		if parts.size() > 1:
			disk_txt += "  (sistema + SKYROMS)"
		disk_detail = "  ·  ".join(parts)
	_read_power()
	if theme_key == "auto" and not palette.is_empty() and palette != THEMES[_auto_theme()]:
		_apply_theme(true)
	_refresh_sys_items()
	# Fase 10: amigo entrou, começou a jogar, mandou mensagem… refaz o menu (só depois da primeira montagem)
	if _net_load() and not panel_open and not cats.is_empty() and cats[0].has("title"):
		_build_cats()


func _load_state() -> void:
	var data = JSON.parse_string(_read_text(conf_dir + "/ui.json", "{}"))
	if typeof(data) == TYPE_DICTIONARY:
		var sel = data.get("items", {})
		if typeof(sel) == TYPE_DICTIONARY:
			item_sel = sel
		var last := str(data.get("cat", "jogos"))
		cats = [{"id": last, "items": []}]  # o _build_cats procura esta categoria
		cat = 0


func _save_state() -> void:
	_write_text(conf_dir + "/ui.json", JSON.stringify({"cat": cats[cat]["id"], "items": item_sel}))


func _read_text(path: String, default: String) -> String:
	# Lê linha a linha: arquivos de /proc e /sys dizem ter tamanho 0 (ou 4096) e o
	# get_file_as_string() confia nesse tamanho.
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return default
	var lines := PackedStringArray()
	while true:
		var line := f.get_line()
		if f.eof_reached() and line == "":
			break
		lines.append(line)
		if f.eof_reached():
			break
	return "\n".join(lines).strip_edges()


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(text + "\n")
		f.close()


func _toast(msg: String, seconds: float = 2.8, icon: String = "") -> void:
	toast_msg = msg
	toast_t = seconds
	toast_icon = icon
	toast_ini = t


# ---------------------------------------------------------------- Fase 5.6: utilidades

func _bg(work: Callable, done: Callable) -> void:
	# roda "work" numa thread e chama "done" com o resultado de volta na thread principal
	var th := Thread.new()
	bg_threads.append(th)
	th.start(_bg_worker.bind(th, work, done))


func _bg_worker(th: Thread, work: Callable, done: Callable) -> void:
	var r = work.call()
	call_deferred("_bg_done", th, done, r)


func _bg_done(th: Thread, done: Callable, r) -> void:
	th.wait_to_finish()
	bg_threads.erase(th)
	done.call(r)


func _run_json(cmd: String, args: Array) -> Dictionary:
	var out: Array = []
	if OS.execute(cmd, PackedStringArray(args), out, false) < 0 or out.is_empty():
		return {"ok": false}
	var lines: PackedStringArray = str(out[0]).strip_edges().split("\n")
	if not lines[-1].begins_with("{"):
		return {"ok": false}
	var data = JSON.parse_string(lines[-1])
	return data if typeof(data) == TYPE_DICTIONARY else {"ok": false}


func _play_file(name: String) -> void:
	if not sounds_on:
		return
	var path := sounds_dir.path_join(name + ".wav")
	if FileAccess.file_exists(path):
		OS.create_process("pw-play", [path])


func _fmt_time(secs: int) -> String:
	if secs < 60:
		return "menos de 1 min"
	var h := secs / 3600
	var m := (secs % 3600) / 60
	return ("%d h %02d min" % [h, m]) if h > 0 else ("%d min" % m)


func _data_hora(epoch: int) -> String:
	# 13.46: como no PS — "26/11/2026 às 09:14" no fuso do console
	var bias := int(Time.get_time_zone_from_system()["bias"]) * 60
	var d := Time.get_datetime_dict_from_unix_time(epoch + bias)
	return "%02d/%02d/%d às %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]


func _fmt_when(epoch: int) -> String:
	if epoch <= 0:
		return ""
	var today := int(Time.get_unix_time_from_system() / 86400.0 + Time.get_time_zone_from_system()["bias"] / 1440.0)
	var day := int(epoch / 86400.0 + Time.get_time_zone_from_system()["bias"] / 1440.0)
	match today - day:
		0:
			return "hoje"
		1:
			return "ontem"
	if today - day < 7:
		return "há %d dias" % (today - day)
	var d := Time.get_datetime_dict_from_unix_time(epoch)
	return "%d de %s" % [d["day"], MONTHS[d["month"] - 1]]


func _shot_title(game_id: String) -> String:
	for g in games:
		if g["id"] == game_id:
			return str(g["title"])
	return game_id.replace("_", " ").replace("-", " ").capitalize()


func _shot_date(stamp: String) -> String:
	# 20261109-195233 -> 9 de nov, 19:52
	if stamp.length() < 13:
		return stamp
	return "%d de %s, %s:%s" % [stamp.substr(6, 2).to_int(), MONTHS[clampi(stamp.substr(4, 2).to_int() - 1, 0, 11)],
		stamp.substr(9, 2), stamp.substr(11, 2)]


func _power_txt() -> String:
	var parts: Array = []
	if bat_cap >= 0:
		parts.append("Console %d%% %s" % [bat_cap, "(carregando)" if bat_charging else "(bateria)"])
	else:
		parts.append("Na tomada")
	for p in pad_bats:
		parts.append("Controle %d%%" % int(p[0]))
	if temp_c >= 0:
		parts.append("CPU %d °C" % temp_c)
	return "  ·  ".join(parts)


func _update_txt() -> String:
	var forcar := "  ·  Y/Triângulo: forçar reinstalação"
	if update_sha != "":
		return "Nova versão disponível!" + forcar
	return (("Versão " + version_txt.strip_edges()) if version_txt != "" else "Baixar a versão mais nova") + forcar


func _read_power() -> void:
	bat_cap = -1
	pad_bats = []
	var ac := -1
	var ps_root := OS.get_environment("SKY_SYSFS") + "/sys/class/power_supply"  # SKY_SYSFS: só para testes
	var da := DirAccess.open(ps_root)
	if da != null:
		for d in da.get_directories():
			var base := ps_root + "/" + d
			var typ := _read_text(base + "/type", "")
			if typ == "Mains":
				ac = _read_text(base + "/online", "0").to_int()
			elif typ == "Battery":
				var cap := _read_text(base + "/capacity", "")
				if not cap.is_valid_int():
					continue
				var st := _read_text(base + "/status", "")
				var chg := st == "Charging" or st == "Full"
				if _read_text(base + "/scope", "") == "Device":
					pad_bats.append([cap.to_int(), chg])
				elif bat_cap < 0:
					bat_cap = cap.to_int()
					bat_charging = chg or st == "Not charging"
	var was := on_battery
	on_battery = bat_cap >= 0 and (ac == 0 or (ac < 0 and not bat_charging))
	temp_c = -1
	# 11/dez: primeiro o sensor do processador (k10temp/zenpower no AMD, coretemp no Intel), como o
	# sky-sysmon; muitos PCs AMD não têm a zona térmica "x86_pkg_temp" e a temperatura ficava "—"
	var hw := DirAccess.open("/sys/class/hwmon")
	if hw != null:
		for d in hw.get_directories():
			if _read_text("/sys/class/hwmon/%s/name" % d, "").strip_edges() in ["k10temp", "coretemp", "zenpower"]:
				var v := _read_text("/sys/class/hwmon/%s/temp1_input" % d, "").strip_edges()
				if v.is_valid_int():
					temp_c = maxi(temp_c, v.to_int() / 1000)
	var tz := DirAccess.open("/sys/class/thermal") if temp_c < 0 else null
	if tz != null:
		for z in tz.get_directories():
			if _read_text("/sys/class/thermal/%s/type" % z, "") in ["x86_pkg_temp", "acpitz"]:
				var v := _read_text("/sys/class/thermal/%s/temp" % z, "")
				if v.is_valid_int():
					temp_c = maxi(temp_c, v.to_int() / 1000)
	if was != on_battery:
		_apply_power_mode()


func _apply_power_mode() -> void:
	# Na bateria: menu a 30 quadros por segundo e ondas mais simples (a CPU fica econômica
	# pelo próprio sistema; ver skystation-energia). Na tomada: tudo no máximo.
	if running_pid != -1:
		return
	var eco := low_gfx or on_battery or modo_leve
	Engine.max_fps = 30 if eco else 0
	if fundo_video != null:
		fundo_video.paused = modo_leve
	bg_mat.set_shader_parameter("strands", 5 if low_gfx else (7 if on_battery else 11))


func _poll_events() -> void:
	var path := run_dir + "/events.jsonl"
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var length := f.get_length()
	if events_pos < 0 or length < events_pos:
		events_pos = length   # na abertura, ignora os avisos antigos
		return
	if length == events_pos:
		return
	f.seek(events_pos)
	var txt := f.get_buffer(length - events_pos).get_string_from_utf8()
	events_pos = length
	for line in txt.split("\n", false):
		var ev = JSON.parse_string(line)
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		var kind := str(ev.get("kind", ""))
		var text := str(ev.get("text", ""))
		if kind == "jogos":
			reload_at = t + 0.8
			covers_at = t + 3.0
			continue
		if kind == "painel":
			# deslize no touchpad (sky-notify): abre/fecha a central, só se o pedido for recente
			if Time.get_unix_time_from_system() - float(ev.get("t", 0)) < 3.0 and dim_t <= 0.0 \
					and busy_msg == "" and (settings == null or not settings.visible):
				if notif_open:
					_close_notifs()
				else:
					_open_notifs()
			continue
		if kind == "tv":
			_apply_tv_scale()
			_refresh_sys_items()
		if Time.get_unix_time_from_system() - float(ev.get("t", 0)) > 20.0:
			continue   # aviso antigo (chegou durante um jogo): não mostra fora de hora
		var icons := {"amigo": "friends", "mensagem": "bell", "nuvem": "marca-nuvem", "trofeu-amigo": "trophy",
			"central": "download", "controle": "marca-rumble", "usb": "usb", "pendrive": "drive", "jogo": "disc", "disco": "disc", "tv": "monitor", "trofeu": "trophy",
			"bateria": "battery", "energia": "battery", "calor": "thermo"}
		_toast(text, 3.5, str(icons.get(kind, "info")))
		if kind in ["controle", "energia", "bateria", "amigo", "mensagem"]:
			status_t = 0.0  # atualiza bateria/controles/amigos na tela já


func _fetch_covers() -> void:
	if covers_busy or not FileAccess.file_exists(SKY_BIN + "/sky-capas"):
		return
	covers_busy = true
	_bg(_run_json.bind(SKY_BIN + "/sky-capas", []), _on_covers)


func _on_covers(r: Dictionary) -> void:
	covers_busy = false
	var n := int(r.get("baixadas", 0))
	if n > 0:
		_reload_games()
		_toast("%d capa(s) nova(s) baixada(s)" % n, 3.0, "disc")
		_play_file("atualizacao")


func _check_update() -> void:
	var cur := _commit_atual()
	if cur == "":
		return  # instalado pela pasta da VM: não há commit para comparar
	_bg(_fetch_remote_sha, _on_remote_sha.bind(cur))


func _fetch_remote_sha() -> String:
	var out: Array = []
	OS.execute("curl", ["-fsSL", "--max-time", "10",
		"https://api.github.com/repos/skyy-thedev/skystation/commits/main"], out, false)
	if out.is_empty():
		return ""
	var data = JSON.parse_string(str(out[0]))
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	return str(data.get("sha", "")).substr(0, 7)


func _on_remote_sha(sha: String, cur: String) -> void:
	if sha != "" and sha != cur and sha != update_sha:
		update_sha = sha
		_refresh_sys_items()
		_toast("Nova versão do SkyStation disponível: Sistema → Atualizar", 5.0, "refresh")
		_play_file("atualizacao")


func _on_audio_announce(r: Dictionary) -> void:
	_on_audio(r, true)


func _on_audio(r: Dictionary, announce: bool = false) -> void:
	if not r.get("ok", false):
		if announce:
			_toast("Não consegui trocar a saída de som", 3.0, "speaker")
		return
	audio_out_txt = str(r.get("current", ""))
	_refresh_sys_items()
	if announce:
		_toast("Saída de som: " + audio_out_txt, 2.5, "speaker")


# ---------------------------------------------------------------- Fase 5.7: espera, receber, mover

func _toggle_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	else:
		_write_text(path, "1")
	_refresh_sys_items()


# ---------------------------------------------------------------- Modo TV (Fase 6.0)

func _tv_output() -> String:
	# Saída externa conectada (HDMI/DP/VGA). eDP/LVDS é a tela do próprio notebook.
	var base := OS.get_environment("SKY_SYSFS") + "/sys/class/drm" if OS.get_environment("SKY_SYSFS") != "" else "/sys/class/drm"
	var da := DirAccess.open(base)
	if da == null:
		return ""
	for d in da.get_directories():
		var m := RegEx.create_from_string("^card\\d+-((HDMI|DP|DVI|VGA)-.+)$").search(d)
		if m != null and _read_text(base + "/" + d + "/status", "").strip_edges() == "connected":
			return m.get_string(1)
	return ""


func _tv_txt() -> String:
	var o := _tv_output()
	var big := "interface maior: " + ("não" if FileAccess.file_exists(conf_dir + "/tv-grande.off") else "sim")
	if o == "":
		return "Ligue um cabo HDMI: imagem e som vão para a TV sozinhos  ·  " + big
	return "TV conectada (%s): imagem e som na TV  ·  %s" % [o, big]


func _apply_tv_scale() -> void:
	# Na TV o jogador fica longe: tudo 20% maior (o layout se ajusta ao espaço que sobra).
	var big := _tv_output() != "" and not FileAccess.file_exists(conf_dir + "/tv-grande.off")
	get_window().content_scale_factor = 1.2 if big else 1.0


const SPEED_NAMES := {"auto": "Automático", "normal": "Normal", "rapido": "Rápido", "maximo": "Máximo"}
const SPEED_ORDER := ["auto", "normal", "rapido", "maximo"]


func _ps2_speed(game_id: String) -> String:
	var txt := _read_text(conf_dir + "/ps2-desempenho.json", "{}")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else {}
	return str(d.get(game_id, "auto")) if typeof(d) == TYPE_DICTIONARY else "auto"


func _cycle_ps2_speed(game_id: String) -> void:
	var cur := _ps2_speed(game_id)
	_set_ps2_speed(game_id, SPEED_ORDER[(SPEED_ORDER.find(cur) + 1) % SPEED_ORDER.size()])


func _set_ps2_speed(game_id: String, nxt: String) -> void:
	var txt := _read_text(conf_dir + "/ps2-desempenho.json", "{}")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else {}
	if typeof(d) != TYPE_DICTIONARY:
		d = {}
	if nxt == "auto":
		d.erase(game_id)
	else:
		d[game_id] = nxt
	_write_text(conf_dir + "/ps2-desempenho.json", JSON.stringify(d))
	var why := {"auto": "o console escolhe: Rápido nos jogos conhecidos como pesados", "normal": "velocidade real do PS2", "rapido": "mais FPS, quase sem efeito colateral",
		"maximo": "o máximo de FPS; alguns jogos engasgam ou falham"}
	_toast("Desempenho: %s (%s)" % [SPEED_NAMES[nxt], why[nxt]], 3.5, "gauge")
	_reload_games()


# 13.38: geração de quadros (lsfg-vk / Lossless Scaling) por jogo de PC. Quem grava é o sky-pc (escreve
# também o ~/.config/lsfg-vk/conf.toml com um perfil por jogo); aqui só se lê e se pede a troca.
const FG_ORDEM := [0, 2, 3, 4]


func _fg_pode(g: Dictionary) -> bool:
	var gid := str(g.get("id", ""))
	return str(g.get("type", "")) == "windows" and (gid.begins_with("pc-steam-") or gid.begins_with("pc-epic-") or gid.begins_with("pc-gog-"))


func _fg_mult(game_id: String) -> int:
	var txt := _read_text(conf_dir + "/geracao-quadros.json", "{}")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else {}
	if typeof(d) != TYPE_DICTIONARY or typeof(d.get(game_id)) != TYPE_DICTIONARY:
		return 0
	return int(d[game_id].get("mult", 0))


func _fg_nome(m: int) -> String:
	return "desligada" if m < 2 else str(m) + "x"


func _cycle_fg(game_id: String) -> void:
	_set_fg(game_id, FG_ORDEM[(FG_ORDEM.find(_fg_mult(game_id)) + 1) % FG_ORDEM.size()])


func _set_fg(game_id: String, nxt: int) -> void:
	_bg(func():
		var out := []
		OS.execute(SKY_BIN + "/sky-pc", ["fg", game_id, str(nxt)], out, true)
		return "".join(out),
		func(r):
			var j = JSON.parse_string(str(r).strip_edges().get_slice("\n", 0))
			var aviso := ""
			if typeof(j) == TYPE_DICTIONARY:
				aviso = str(j.get("aviso", ""))
			var why := {0: "o jogo roda só com os quadros reais", 2: "1 quadro criado entre 2 reais: o mais estável",
				3: "2 quadros criados: mais fluido, mais atraso", 4: "3 quadros criados: só se o jogo já passa de 40 FPS"}
			var lim := int(j.get("limite", 0)) if typeof(j) == TYPE_DICTIONARY else 0
			if aviso != "":
				_toast("Geração de quadros: %s. %s" % [_fg_nome(nxt), aviso], 6.0, "gauge")
			elif lim > 0 and lim < 30:
				_toast("Geração %dx: nesta tela o jogo fica preso em %d FPS reais e responde devagar. Prefira 2x." % [nxt, lim], 6.0, "gauge")
			elif lim > 0:
				_toast("Geração %dx: jogo limitado a %d FPS reais → %d na tela, sem engasgo" % [nxt, lim, lim * nxt], 4.5, "gauge")
			else:
				_toast("Geração de quadros: %s (%s)" % [_fg_nome(nxt), why[nxt]], 3.5, "gauge")
			_reload_games())


func _hw_txt() -> String:
	# Fase 7.4: o mesmo pendrive liga em aparelhos diferentes; mostra o que foi detectado neste.
	var forced := _read_text(conf_dir + "/perfil", "")
	var threads := OS.get_processor_count()
	var auto_p := "Potente" if threads >= 8 else "Leve"
	var mem: int = int(OS.get_memory_info().get("physical", 0))
	var perfil: String = ("Automático (%s)" % auto_p) if forced == "" else forced.capitalize() + " (fixado)"
	return "%s  ·  %d threads  ·  %d GB  ·  Qualidade: %s. A = trocar" % [OS.get_processor_name().left(34), threads,
		int(round(float(mem) / 1073741824.0)), perfil]


func _touch_txt() -> String:
	if FileAccess.file_exists(conf_dir + "/touchpad.off"):
		return "Desligados"
	return "Ligados: 2 dedos no touchpad do DS4. Esquerda = brilho, direita = volume"


# Segredo de desenvolvedor (Fase 6.2): segurar L3 + R3 (os dois analógicos apertados) por 2 s abre o terminal.
var secret_t: float = 0.0


func _tick_secret(delta: float) -> void:
	var held := false
	for j in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(j, JOY_BUTTON_LEFT_STICK) and Input.is_joy_button_pressed(j, JOY_BUTTON_RIGHT_STICK):
			held = true
	secret_t = secret_t + delta if held else 0.0
	if secret_t < 2.0:
		return
	secret_t = -5.0   # não dispara de novo enquanto os botões continuam apertados
	# O sky-terminal escolhe o terminal da sessão: foot no cage (Wayland); alacritty/xterm no gamescope (X11),
	# onde o foot falhava com "failed to connect to wayland" (E230).
	var term := "/opt/skystation/bin/sky-terminal"
	var out: Array = []
	if FileAccess.file_exists(term):
		if OS.execute(term, ["--qual"], out) != 0:
			_toast("Terminal não instalado para esta sessão: Sistema → Atualizar o SkyStation", 4.0)
			return
		_launch({"id": "terminal", "dir": home_dir, "exec": term, "title": "Terminal", "type": "app", "sys": ""})
		return
	if OS.execute("sh", ["-c", "command -v foot"], out) != 0:
		_toast("Terminal não instalado: rode a Fase 6.2", 4.0)
		return
	_launch({"id": "terminal", "dir": home_dir, "exec": "foot", "title": "Terminal", "type": "app", "sys": ""})


func _wake_txt() -> String:
	if FileAccess.file_exists(conf_dir + "/acordar.off"):
		return "Desligado"
	return "Ligado: no modo de espera, o controle liga o console"


func _suspend() -> void:
	_play("back")
	if music != null:
		music.stop()
	busy_msg = "Modo de espera…"
	queue_redraw()
	# espera a tela desenhar a mensagem antes de dormir; ao acordar, limpa
	await get_tree().create_timer(0.6).timeout
	OS.execute("systemctl", ["suspend"])
	await get_tree().create_timer(1.5).timeout
	busy_msg = ""
	idle_t = 0.0
	dimmed = false
	status_t = 0.0


func _central_txt() -> String:
	if central_on:
		return "Ligada em segundo plano: envie jogos e use o teclado do celular a qualquer hora"
	return "Desligada. Abra para ligar: enviar jogos, biblioteca, capturas, saves, teclado"


func _read_central() -> void:
	# O serviço (sky-receber servir) mantém este arquivo na RAM; some quando ele é desligado.
	var txt := _read_text(run_dir + "/central.json", "")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else null
	var on := typeof(d) == TYPE_DICTIONARY and DirAccess.dir_exists_absolute("/proc/%d" % int(d.get("pid", 0)))
	if on:
		central = d
	if on != central_on:
		central_on = on
		_refresh_sys_items()


func _open_receive() -> void:
	if recv_open or not FileAccess.file_exists(SKY_BIN + "/sky-receber"):
		return
	var r := _sky_json("sky-receber", ["ligar"])
	if r.is_empty() or not r.get("ativa", false):
		_toast("Não consegui ligar a Central web", 3.0, "download")
		return
	central = r
	central_on = true
	recv_open = true
	recv_poll = 0.5
	_refresh_sys_items()


func _central_off() -> void:
	_sky_json("sky-receber", ["desligar"])
	central_on = false
	recv_open = false
	_play("back")
	_toast("Central web desligada", 2.5, "download")
	_refresh_sys_items()


func _pipe_reader(pipe: FileAccess, cb: String, pid: int = -1) -> void:
	# lê a saída de um processo linha a linha (numa thread) e repassa para a tela.
	# 20/nov: o cano do execute_with_pipe nunca marca eof_reached no Godot 4.5. Depois que o
	# processo terminava, get_line() devolvia "" na hora, para sempre: a thread ficava girando
	# e gastava um núcleo inteiro (o menu a 108% de CPU durante os jogos, o notebook a 100 °C).
	# Agora, linha vazia + processo encerrado = fim; e uma linha vazia de verdade espera 20 ms.
	while pipe.is_open():
		var line := pipe.get_line()
		if line != "":
			call_deferred(cb, line)
			continue
		if pipe.eof_reached() or pid < 0 or not OS.is_process_running(pid):
			var resto := pipe.get_line()   # o que ainda estiver no cano
			while resto != "":
				call_deferred(cb, resto)
				resto = pipe.get_line()
			break
		OS.delay_msec(20)
	call_deferred(cb, "{\"evento\": \"fim\"}")


func _close_receive() -> void:
	recv_open = false
	_play("back")
	_toast("Central web continua ligada em segundo plano", 3.0, "download")


func _run_job(args: Array, title: String, tool: String = "sky-jogos") -> void:
	if job_thread != null:
		# Fase 9.0: antes, se a tarefa anterior não tivesse sido "recolhida" (o aviso de fim não chegou
		# ou a leitura ficou presa), a próxima era ignorada em silêncio: apagar um segundo jogo só
		# funcionava depois de reiniciar a interface. Agora uma tarefa que já deu o resultado não
		# segura a próxima, e uma que ainda está rodando avisa em vez de sumir com o pedido.
		if busy_msg != "":
			_toast("Espere a tarefa atual terminar", 2.5, "drive")
			return
		if job_thread.is_alive():
			bg_threads.append(job_thread)   # termina sozinha; é recolhida ao fechar a interface
		else:
			job_thread.wait_to_finish()
		job_thread = null
	var info := OS.execute_with_pipe(SKY_BIN + "/" + tool, PackedStringArray(args))
	job_tool = tool
	if info.is_empty():
		_toast("Não consegui iniciar", 3.0, "drive")
		return
	busy_msg = title
	job_p = -1.0
	job_cancel_hint = args[0] in ["copiar-disco", "compactar", "conferir"]
	job_thread = Thread.new()
	job_thread.start(_pipe_reader.bind(info["stdio"], "_on_job_line", int(info.get("pid", -1))))


func _on_job_line(line: String) -> void:
	var ev = JSON.parse_string(line) if line.begins_with("{") else null
	if typeof(ev) != TYPE_DICTIONARY:
		return
	if ev.has("etapa"):
		busy_msg = str(ev["etapa"]) + "…"
	if ev.has("p"):
		job_p = clampf(float(ev["p"]), 0.0, 1.0)
		var base := busy_msg.split("  ")[0]
		busy_msg = "%s  %d%%" % [base, int(float(ev["p"]) * 100)]
		if ev.has("v"):   # velocidade e tempo restante (Fase 7.2)
			var falta := int(ev.get("falta", 0))
			busy_msg += "  ·  %.1f MB/s  ·  faltam %s" % [float(ev["v"]) / 1e6,
				("%d min" % int(round(falta / 60.0))) if falta > 90 else ("%d s" % falta)]
	elif ev.has("ok"):
		busy_msg = ""
		job_p = -1.0
		store_job = ""
		store_confirm = false
		if ev["ok"]:
			_toast(str(ev.get("message", "Pronto")), 3.0, "drive")
			_play_file("salvo")
		else:
			_toast(str(ev.get("error", "Erro")), 5.0, "drive")
			_play_file("alerta")
		_reload_games()
		_refresh_status()
		if job_tool == "sky-store":
			loja_at = t        # a vitrine passa a mostrar "Instalado"/"Atualizar" certo
	elif str(ev.get("evento", "")) == "fim":
		# só recolhe a thread que de fato terminou (o "fim" de uma tarefa antiga não pode travar a nova)
		if job_thread != null and not job_thread.is_alive():
			job_thread.wait_to_finish()
			job_thread = null
		if busy_msg != "":
			busy_msg = ""


func _draw_receive(w: float, h: float) -> void:
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.55))
	var r := Rect2(w * 0.12, h * 0.14, w * 0.76, h * 0.72)
	_rrect(r, Color(palette[1].darkened(0.3), 0.94), 22, Color(accent, 0.45), 1)
	var x := r.position.x + 48.0
	var y := r.position.y + 62.0
	_icon("download", Vector2(x + 14, y - 12), 34.0, accent)
	_text("Central web", Vector2(x + 48, y), 26, WHITE, true)
	y += 56.0
	var recv_qr: Array = central.get("qr", []) if typeof(central.get("qr", [])) == TYPE_ARRAY else []
	var recv_ip := str(central.get("ip", ""))
	var recv_cur := str(central.get("recebendo", ""))
	var recv_log: Array = central.get("log", []) if typeof(central.get("log", [])) == TYPE_ARRAY else []
	var tw := r.size.x - 96.0 - (270.0 if not recv_qr.is_empty() else 0.0)
	_text("1.  No celular ou PC (mesmo Wi-Fi), abra:", Vector2(x, y), 18, MUTED, false, tw)
	y += 54.0
	var url := ("http://%s:8080" % recv_ip) if recv_ip != "" else "sem rede: conecte o Wi-Fi em Sistema"
	_text(url, Vector2(x + 24, y), 40 if recv_qr.is_empty() else 32, accent, true, tw - 24)
	y += 54.0
	_text("2.  Digite o PIN:", Vector2(x, y), 18, MUTED)
	_text(str(central.get("pin", "")), Vector2(x + 190, y + 6), 40, WHITE, true)
	y += 48.0
	_text("3.  Pode fechar: ela continua ligada.", Vector2(x, y), 18, MUTED, false, tw)
	y += 46.0
	if recv_cur != "":
		_text("Recebendo:  " + recv_cur, Vector2(x, y), 18, WHITE, false, r.size.x - 96)
		y += 30.0
	for line in recv_log:
		_text(str(line), Vector2(x, y), 16, MUTED, false, r.size.x - 96)
		y += 26.0
	_text("B  fechar (continua ligada)      Y / Menu  desligar a central (o PIN muda ao religar)", Vector2(x, r.end.y - 28), 15, DIM)
	# QR code: aponte a câmera do celular (o PIN já vai junto)
	var n := recv_qr.size()
	if n > 0:
		var side := minf(r.size.y * 0.42, 230.0)
		var cell := floorf(side / n)
		var q0 := Vector2(r.end.x - 48.0 - cell * n, r.position.y + 44.0)
		_cv.draw_rect(Rect2(q0 - Vector2(10, 10), Vector2(cell * n + 20, cell * n + 20)), Color.WHITE)
		for iy in n:
			var row := str(recv_qr[iy])
			for ix in row.length():
				if row[ix] == "1":
					_cv.draw_rect(Rect2(q0.x + ix * cell, q0.y + iy * cell, cell, cell), Color.BLACK)
		_text("ou aponte a câmera", Vector2(q0.x - 10, q0.y + cell * n + 34), 15, MUTED, false, cell * n + 20,
			HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- tela Armazenamento (Fase 6.2)

const STORAGE_COLORS := ["#8b7cf6", "#4f8cff", "#b06cf0", "#3fbf6b", "#ffb347", "#54f0b8", "#ff7a9c", "#7d8aa8"]


func _open_storage() -> void:
	# 13.47: medir as pastas grandes (Flatpak, Steam) leva alguns segundos: em segundo plano, sem travar o menu
	# 17/dez: "detalhe" traz cada plataforma com seus jogos e o tamanho de cada um, e os apps
	busy_msg = "Medindo o espaço…"
	_bg(_run_json.bind(SKY_BIN + "/sky-jogos", ["detalhe"]), func(d):
		busy_msg = ""
		if typeof(d) != TYPE_DICTIONARY or not d.get("ok", false):
			_refresh_status()
			_toast(disk_detail, 4.0, "drive")
			return
		var reabrir := not storage_data.is_empty()
		storage_data = d
		if not reabrir:
			st_sel = 0
			st_rol = 0.0
			st_abertos = {}
			st_pasta = ""
			_play("accept")
		st_sel = clampi(st_sel, 0, maxi(0, _st_linhas().size() - 1)))


func _liberar_espaco() -> void:
	storage_data["limpando"] = true
	_play("accept")
	_bg(_run_json.bind(SKY_BIN + "/sky-jogos", ["limpar"]), func(r):
		var lib := float(r.get("liberado", 0)) if typeof(r) == TYPE_DICTIONARY else 0.0
		var sis := str(r.get("sistema", "")) if typeof(r) == TYPE_DICTIONARY else ""
		_toast("Liberados %s agora%s" % [_gb(lib), ("; o sistema limpa " + sis + " em segundo plano") if sis != "" else ""], 6.0, "drive")
		storage_data.erase("limpando")
		_open_storage())


func _st_terminal() -> bool:
	return estilo == "terminal"


func _st_linhas() -> Array:
	var out: Array = []
	out.append({"tipo": "acao", "acao": "pasta", "nome": "Abrir no terminal" if _st_terminal() else "Abrir as pastas dos jogos",
		"sub": "comando sky no lugar do sudo" if _st_terminal() else "ver os arquivos como numa janela de pastas"})
	out.append({"tipo": "acao", "acao": "liberar", "nome": "Liberar espaço",
		"sub": "caches, downloads pela metade e registros antigos"})
	for p in storage_data.get("plataformas", []):
		var aberta := bool(st_abertos.get(str(p.get("id", "")), false))
		out.append({"tipo": "plat", "id": str(p.get("id", "")), "nome": str(p.get("nome", "")), "n": int(p.get("n", 0)),
			"tamanho": float(p.get("tamanho", 0)), "aberta": aberta})
		if aberta:
			for j in p.get("jogos", []):
				out.append({"tipo": "jogo", "nome": str(j.get("nome", "")), "tamanho": float(j.get("tamanho", 0)),
					"alvo": str(j.get("caminho", "")), "onde": str(j.get("onde", ""))})
	var apps: Array = storage_data.get("apps", [])
	if not apps.is_empty():
		var tot := 0.0
		for a in apps:
			tot += float(a.get("tamanho", 0))
		var aberta := bool(st_abertos.get("apps", false))
		out.append({"tipo": "plat", "id": "apps", "nome": "Apps e emuladores", "n": apps.size(), "tamanho": tot, "aberta": aberta})
		if aberta:
			for a in apps:
				out.append({"tipo": "app", "nome": str(a.get("nome", "")), "tamanho": float(a.get("tamanho", 0)),
					"alvo": str(a.get("slug", "")), "removivel": bool(a.get("removivel", false))})
	return out


func _st_pedir_exclusao(l: Dictionary) -> void:
	if l.get("tipo", "") == "app" and not bool(l.get("removivel", false)):
		_toast(str(l.get("nome", "")) + " vem com o sistema: não dá para remover por aqui", 4.0, "drive")
		_play("back")
		return
	st_conf = {"nome": str(l.get("nome", "")), "tamanho": float(l.get("tamanho", 0)), "tipo": str(l.get("tipo", "")),
		"alvo": str(l.get("alvo", ""))}
	st_conf_sel = 0   # Cancelar vem marcado: apagar precisa de um movimento a mais
	_play("move")


func _st_apagar() -> void:
	var c := st_conf
	st_conf = {}
	if c.get("alvo", "") == "":
		return
	storage_data["limpando"] = true
	_play("accept")
	var args: Array = ["remover", c["alvo"]] if c["tipo"] == "app" else ["apagar", c["alvo"]]
	var prog := SKY_BIN + ("/sky-store" if c["tipo"] == "app" else "/sky-jogos")
	_bg(_run_json.bind(prog, args), func(r):
		storage_data.erase("limpando")
		if typeof(r) == TYPE_DICTIONARY and r.get("ok", false):
			_toast("%s apagado (%s liberados)" % [c["nome"], _gb(c["tamanho"])], 4.0, "drive")
			_reload_games()
		else:
			var err := str(r.get("error", r.get("erro", ""))) if typeof(r) == TYPE_DICTIONARY else ""
			_toast("Não apagou %s%s" % [c["nome"], (": " + err) if err != "" else ""], 5.0, "drive")
		if st_pasta != "":
			_st_pasta_ler()
		_open_storage())


func _st_raizes() -> Array:
	var out: Array = []
	for r in [home_dir.path_join("skystation/roms"), "/mnt/skyroms", "/mnt/skystation/roms", home_dir.path_join("skystation/games")]:
		if DirAccess.dir_exists_absolute(r):
			out.append(r)
	return out


func _st_pasta_ler() -> void:
	st_pasta_itens = []
	if st_pasta == "*":
		for r in _st_raizes():
			st_pasta_itens.append({"nome": r, "caminho": r, "pasta": true, "tamanho": 0.0})
	else:
		var d := DirAccess.open(st_pasta)
		if d != null:
			var pastas: Array = []
			var arqs: Array = []
			for n in d.get_directories():
				if not n.begins_with("."):
					pastas.append({"nome": n, "caminho": st_pasta.path_join(n), "pasta": true, "tamanho": 0.0})
			for n in d.get_files():
				if not n.begins_with("."):
					var f := FileAccess.open(st_pasta.path_join(n), FileAccess.READ)
					arqs.append({"nome": n, "caminho": st_pasta.path_join(n), "pasta": false,
						"tamanho": float(f.get_length()) if f != null else 0.0})
			st_pasta_itens = pastas + arqs
	st_pasta_sel = clampi(st_pasta_sel, 0, maxi(0, st_pasta_itens.size() - 1))


func _st_abrir_pasta() -> void:
	if _st_terminal():
		var term := "/opt/skystation/bin/sky-terminal"
		if not FileAccess.file_exists(term):
			_toast("Terminal não instalado para esta sessão: Sistema → Atualizar o SkyStation", 4.0)
			return
		storage_data = {}
		_launch({"id": "terminal", "dir": home_dir, "exec": term + " --rodar " + SKY_BIN + "/sky shell",
			"title": "Terminal", "type": "app", "sys": ""})
		return
	st_pasta = "*"
	st_pasta_sel = 0
	_st_pasta_ler()
	_play("accept")


func _storage_input() -> void:
	if bool(storage_data.get("limpando", false)):
		return
	if not st_conf.is_empty():
		if Input.is_action_just_pressed("sky_left") or Input.is_action_just_pressed("sky_right"):
			st_conf_sel = 1 - st_conf_sel
			_play("move")
		elif Input.is_action_just_pressed("sky_accept"):
			if st_conf_sel == 1:
				_st_apagar()
			else:
				st_conf = {}
				_play("back")
		elif Input.is_action_just_pressed("sky_back"):
			st_conf = {}
			_play("back")
		return
	if st_pasta != "":
		var n := st_pasta_itens.size()
		if Input.is_action_just_pressed("sky_up") and n > 0:
			st_pasta_sel = (st_pasta_sel - 1 + n) % n
			_play("move")
		elif Input.is_action_just_pressed("sky_down") and n > 0:
			st_pasta_sel = (st_pasta_sel + 1) % n
			_play("move")
		elif Input.is_action_just_pressed("sky_accept") and n > 0:
			var it: Dictionary = st_pasta_itens[st_pasta_sel]
			if it["pasta"]:
				st_pasta = str(it["caminho"])
				st_pasta_sel = 0
				_st_pasta_ler()
				_play("accept")
		elif Input.is_action_just_pressed("sky_x") and n > 0:
			var it: Dictionary = st_pasta_itens[st_pasta_sel]
			if st_pasta == "*" or it["pasta"]:
				_toast("Pastas não são apagadas daqui: escolha o arquivo do jogo", 3.0, "drive")
			else:
				_st_pedir_exclusao({"tipo": "jogo", "nome": str(it["nome"]), "tamanho": float(it["tamanho"]), "alvo": str(it["caminho"])})
		elif Input.is_action_just_pressed("sky_back"):
			if st_pasta == "*":
				st_pasta = ""
			elif _st_raizes().has(st_pasta):
				st_pasta = "*"
				st_pasta_sel = 0
				_st_pasta_ler()
			else:
				st_pasta = st_pasta.get_base_dir()
				st_pasta_sel = 0
				_st_pasta_ler()
			_play("back")
		return
	var linhas := _st_linhas()
	var n := linhas.size()
	if Input.is_action_just_pressed("sky_up"):
		st_sel = (st_sel - 1 + n) % n
		_play("move")
	elif Input.is_action_just_pressed("sky_down"):
		st_sel = (st_sel + 1) % n
		_play("move")
	elif Input.is_action_just_pressed("sky_menu"):
		_liberar_espaco()
	elif Input.is_action_just_pressed("sky_accept") or Input.is_action_just_pressed("sky_x"):
		var l: Dictionary = linhas[st_sel]
		match str(l["tipo"]):
			"acao":
				if l["acao"] == "pasta":
					_st_abrir_pasta()
				else:
					_liberar_espaco()
			"plat":
				st_abertos[l["id"]] = not bool(l["aberta"])
				_play("accept")
			_:
				_st_pedir_exclusao(l)
	elif Input.is_action_just_pressed("sky_back"):
		var l: Dictionary = linhas[st_sel]
		if l["tipo"] in ["jogo", "app"]:   # B dentro da lista fecha a plataforma e volta para ela
			for i in range(st_sel, -1, -1):
				if linhas[i]["tipo"] == "plat":
					st_abertos[linhas[i]["id"]] = false
					st_sel = i
					break
		else:
			storage_data = {}
			st_conf = {}
		_play("back")


func _gb(b: float) -> String:
	return ("%.1f GB" % (b / 1e9)) if b >= 1e9 else ("%d MB" % int(b / 1e6))


func _draw_storage(w: float, h: float) -> void:
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.62))
	var term := _st_terminal()
	var r := Rect2(w * 0.08, h * 0.07, w * 0.84, h * 0.86)
	var fundo := Color(0.02, 0.06, 0.03, 0.97) if term else Color(palette[1].darkened(0.3), 0.95)
	_rrect(r, fundo, 4 if term else 22, Color(accent, 0.5), 1)
	var x := r.position.x + 44.0
	var y := r.position.y + 56.0
	var bw := r.size.x - 88.0
	_icon("drive", Vector2(x + 14, y - 12), 32.0, accent)
	_text("Armazenamento" if not term else "sky@skystation:~$ sky espaco", Vector2(x + 46, y), 24, WHITE if not term else accent, true)
	var total := float(storage_data.get("total", 1))
	var free := float(storage_data.get("livre", 0))
	_text("%s livres de %s" % [_gb(free), _gb(total)], Vector2(r.end.x - 44 - 420, y), 18, MUTED, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 22.0
	# barra: cada plataforma com a sua cor, depois os apps
	_rrect(Rect2(x, y, bw, 16), Color(1, 1, 1, 0.08), 3 if term else 8)
	var segs: Array = []
	for p in storage_data.get("plataformas", []):
		segs.append(float(p.get("tamanho", 0)))
	var tot_apps := 0.0
	for a in storage_data.get("apps", []):
		tot_apps += float(a.get("tamanho", 0))
	segs.append(tot_apps)
	var px := x
	for i in segs.size():
		var seg := bw * float(segs[i]) / maxf(total, 1.0)
		if seg >= 1.0:
			_cv.draw_rect(Rect2(px, y, seg, 16), Color.from_string(STORAGE_COLORS[i % STORAGE_COLORS.size()], WHITE))
		px += seg
	var sk = storage_data.get("skyroms")
	y += 16.0
	if typeof(sk) == TYPE_DICTIONARY:
		_text("%s: %s livres de %s%s" % ["HD (SKYROMS)" if skyroms_hd else "Pendrive SKYROMS", _gb(float(sk.get("livre", 0))),
			_gb(float(sk.get("total", 1))), "" if skyroms_rw else " · só leitura"], Vector2(x, y + 24), 15, DIM)
		y += 12.0
	y += 30.0
	if st_pasta != "":
		_draw_storage_pasta(Rect2(x, y, bw, r.end.y - y - 52), term)
	else:
		_draw_storage_lista(Rect2(x, y, bw, r.end.y - y - 52), term)
	var dica := ""
	if bool(storage_data.get("limpando", false)):
		dica = "Um momento…"
	elif not st_conf.is_empty():
		dica = "◀ ▶ escolher      A confirmar      B cancelar"
	elif st_pasta != "":
		dica = "A abrir pasta      X apagar o jogo selecionado      B voltar"
	else:
		dica = "A abrir / apagar      Y liberar espaço      B voltar"
	_text(dica, Vector2(x, r.end.y - 22), 15, accent.lightened(0.3) if storage_data.get("limpando", false) else DIM)
	if not st_conf.is_empty():
		_draw_storage_conf(w, h, term)


func _draw_storage_lista(area: Rect2, term: bool) -> void:
	var linhas := _st_linhas()
	var lh := 44.0
	var vis := maxi(1, int(area.size.y / lh))
	var alvo := clampf(float(st_sel) - float(vis) * 0.5 + 1.0, 0.0, maxf(0.0, float(linhas.size() - vis)))
	st_rol = lerpf(st_rol, alvo, 0.35)
	var ini := int(floor(st_rol))
	var cor_i := 0
	var cores: Dictionary = {}
	for l in linhas:
		if l["tipo"] == "plat":
			cores[l["id"]] = Color.from_string(STORAGE_COLORS[cor_i % STORAGE_COLORS.size()], WHITE)
			cor_i += 1
	for i in range(ini, mini(linhas.size(), ini + vis + 1)):
		var l: Dictionary = linhas[i]
		var y := area.position.y + (float(i) - st_rol) * lh
		if y < area.position.y - 4 or y + lh > area.end.y + 6:
			continue
		var sel := i == st_sel
		var rr := Rect2(area.position.x - 12, y, area.size.x + 24, lh - 6)
		if sel:
			_rrect(rr, Color(accent, 0.22), 2 if term else 12, Color(accent, 0.7), 1)
		var ty := y + 26.0
		match str(l["tipo"]):
			"acao":
				_icon("drive" if l["acao"] == "pasta" else "trash", Vector2(area.position.x + 10, ty - 8), 20.0, accent)
				_text(str(l["nome"]), Vector2(area.position.x + 34, ty), 18, WHITE, sel)
				_text(str(l["sub"]), Vector2(area.end.x - 420, ty), 14, DIM, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)
			"plat":
				var c: Color = cores.get(l["id"], accent)
				_rrect(Rect2(area.position.x, ty - 13, 14, 14), c, 1 if term else 4)
				_text(("▾ " if l["aberta"] else "▸ ") + str(l["nome"]), Vector2(area.position.x + 24, ty), 19, WHITE, true)
				var qtd := "%d %s" % [l["n"], ("app(s)" if l["id"] == "apps" else ("jogo" if l["n"] == 1 else "jogos"))]
				_text(qtd, Vector2(area.end.x - 150 - 420, ty), 15, MUTED, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)
				_text(_gb(l["tamanho"]), Vector2(area.end.x - 420, ty), 18, WHITE, true, 420, HORIZONTAL_ALIGNMENT_RIGHT)
			_:
				var nome := str(l["nome"])
				_text(nome, Vector2(area.position.x + 46, ty), 17, WHITE if sel else MUTED, false, area.size.x - 330)
				var extra := ""
				if l["tipo"] == "jogo":
					extra = {"skyroms": "SKYROMS", "hd": "HD"}.get(str(l.get("onde", "")), "")
				elif not bool(l.get("removivel", false)):
					extra = "do sistema"
				if extra != "":
					_text(extra, Vector2(area.end.x - 150 - 420, ty), 13, DIM, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)
				_text(_gb(l["tamanho"]), Vector2(area.end.x - 420, ty), 16, MUTED, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)
				if sel and (l["tipo"] == "jogo" or bool(l.get("removivel", false))):
					_text("A apagar", Vector2(area.end.x - 230 - 420, ty), 13, accent.lightened(0.2), false, 420, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_storage_pasta(area: Rect2, term: bool) -> void:
	var titulo := "Pastas dos jogos" if st_pasta == "*" else st_pasta
	_text(titulo, Vector2(area.position.x, area.position.y + 6), 16, accent.lightened(0.2), true, area.size.x)
	var lh := 36.0
	var y0 := area.position.y + 22.0
	var vis := maxi(1, int((area.size.y - 22.0) / lh))
	var ini := clampi(st_pasta_sel - vis / 2, 0, maxi(0, st_pasta_itens.size() - vis))
	if st_pasta_itens.is_empty():
		_text("Pasta vazia", Vector2(area.position.x, y0 + 30), 16, DIM)
	for i in range(ini, mini(st_pasta_itens.size(), ini + vis)):
		var it: Dictionary = st_pasta_itens[i]
		var y := y0 + float(i - ini) * lh
		if i == st_pasta_sel:
			_rrect(Rect2(area.position.x - 12, y, area.size.x + 24, lh - 4), Color(accent, 0.22), 2 if term else 10, Color(accent, 0.6), 1)
		_icon("drive" if it["pasta"] else "pad", Vector2(area.position.x + 8, y + 15), 18.0, accent if it["pasta"] else MUTED)
		_text(str(it["nome"]), Vector2(area.position.x + 30, y + 22), 16, WHITE, i == st_pasta_sel, area.size.x - 160)
		if not it["pasta"]:
			_text(_gb(float(it["tamanho"])), Vector2(area.end.x - 420, y + 22), 15, MUTED, false, 420, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_storage_conf(w: float, h: float, term: bool) -> void:
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.45))
	var r := Rect2(w * 0.5 - 330, h * 0.5 - 120, 660, 240)
	_rrect(r, Color(0.02, 0.06, 0.03, 0.99) if term else Color(palette[1].darkened(0.45), 0.99), 4 if term else 20,
		Color(Color("ff6b6b"), 0.7), 2)
	var app: bool = st_conf.get("tipo", "") == "app"
	var t1 := ("Remover " if app else "Apagar ") + str(st_conf.get("nome", "")) + "?"
	if term:
		t1 = "sky %s \"%s\"" % ["remover" if app else "apagar", str(st_conf.get("nome", ""))]
	_text(t1, Vector2(r.position.x + 36, r.position.y + 56), 22, WHITE, true, r.size.x - 72)
	_text("Libera %s. %s" % [_gb(float(st_conf.get("tamanho", 0))),
		"O app sai do console; dá para instalar de novo pela SkyStore." if app else "Vai o jogo inteiro (faixas e capa juntas) e não dá para desfazer."],
		Vector2(r.position.x + 36, r.position.y + 96), 16, MUTED, false, r.size.x - 72)
	var bwid := 220.0
	var by := r.end.y - 76
	var nomes := ["Cancelar", "Remover" if app else "Apagar"]
	for i in 2:
		var br := Rect2(r.position.x + r.size.x * 0.5 - bwid - 12 + i * (bwid + 24), by, bwid, 48)
		var on := i == st_conf_sel
		var cor := Color("ff6b6b") if i == 1 else accent
		_rrect(br, Color(cor, 0.85 if on else 0.12), 3 if term else 14, Color(cor, 0.9), 1)
		_text(nomes[i], Vector2(br.position.x, br.position.y + 31), 18, WHITE, on, bwid, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- música ambiente

func _make_music() -> void:
	music_on = not FileAccess.file_exists(conf_dir + "/musica.off")
	var path := sounds_dir.path_join("ambiente.ogg")
	if not FileAccess.file_exists(path):
		return
	var st := AudioStreamOggVorbis.load_from_file(path)
	if st == null:
		return
	st.loop = true
	music = AudioStreamPlayer.new()
	music.stream = st
	music.volume_db = -80.0
	add_child(music)


func _tick_music(delta: float) -> void:
	if music == null:
		return
	var want := music_on and not modo_leve and running_pid == -1 and intro_t > 2.0 and not dimmed
	var target := -17.0 if want else -60.0
	music.volume_db = move_toward(music.volume_db, target, delta * (12.0 if want else 30.0))
	if want and not music.playing:
		music.play()
	elif not want and music.playing and music.volume_db <= -59.0:
		music.stop()


# ---------------------------------------------------------------- descanso de tela

func _tick_idle(delta: float) -> void:
	if running_pid != -1 or intro_t < INTRO_LEN or busy_msg != "":
		idle_t = 0.0
		return
	idle_t += delta
	dim_t = move_toward(dim_t, 1.0 if dimmed else 0.0, delta * 1.5)
	if not dimmed and idle_t >= IDLE_DIM:
		dimmed = true
		Engine.max_fps = 20   # 20/nov: tela escurecida não precisa de 60 quadros (menos calor parado)
		panel_open = false
		slider_kind = ""
		_bg(_run_json.bind(SKY_BIN + "/sky-config", ["brilho", "get"]), _on_dim_brightness)
	var limit := IDLE_OFF_BAT if on_battery else IDLE_OFF_AC
	if dimmed and idle_t >= limit and off_countdown < 0.0:
		off_countdown = 30.0
		_play_file("bateria-baixa")
	if off_countdown >= 0.0:
		off_countdown -= delta
		if off_countdown <= 0.0:
			off_countdown = -1.0
			if on_battery:
				busy_msg = "Desligando por inatividade…"
				energia_t0 = t
				OS.execute("systemctl", ["poweroff"])
			else:
				_suspend()   # na tomada: modo de espera (o controle acorda)


func _on_dim_brightness(r: Dictionary) -> void:
	if r.get("ok", false) and dimmed:
		saved_brightness = int(r.get("brilho", -1))
		OS.create_process(SKY_BIN + "/sky-config", ["brilho", "set", "8"])


func _wake() -> void:
	dimmed = false
	_apply_power_mode()
	idle_t = 0.0
	off_countdown = -1.0
	if saved_brightness > 0:
		OS.create_process(SKY_BIN + "/sky-config", ["brilho", "set", str(saved_brightness)])
		saved_brightness = -1


# ---------------------------------------------------------------- brilho e volume (◀ ▶)

func _open_slider(kind: String) -> void:
	slider_kind = kind
	slider_val = -1
	var args := ["brilho", "get"] if kind == "brilho" else ["volume", "get"]
	_bg(_run_json.bind(SKY_BIN + "/sky-config", args), _on_slider_value.bind(kind))


func _on_slider_value(r: Dictionary, kind: String) -> void:
	if slider_kind != kind:
		return
	if not r.get("ok", false):
		slider_kind = ""
		_toast(str(r.get("error", "Não disponível")), 3.5, "sun" if kind == "brilho" else "sound")
		return
	slider_val = int(r.get(kind, 0))


func _slider_input(delta: float) -> void:
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		hold_t = 0.3
		if d.x != 0:
			_slider_step(d.x)
	elif d.x != 0:
		hold_t -= delta
		if hold_t <= 0.0:
			hold_t = 0.06
			_slider_step(d.x)
	if Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_accept") \
			or Input.is_action_just_pressed("sky_menu"):
		slider_kind = ""
		_play("back")


func _slider_step(dir: int) -> void:
	if slider_val < 0:
		return
	var lo := 5 if slider_kind == "brilho" else 0
	var nv := clampi(slider_val + dir * 5, lo, 100)
	if nv == slider_val:
		return
	slider_val = nv
	_play("tick")
	if slider_kind == "brilho":
		OS.create_process(SKY_BIN + "/sky-config", ["brilho", "set", str(nv)])
	else:
		OS.create_process("wpctl", ["set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", "%d%%" % nv])


# ---------------------------------------------------------------- capturas

func _open_viewer() -> void:
	var it := _cur()
	viewer_idx = maxi(0, shots.find(it.get("path", "")))
	_viewer_load()
	viewer_open = viewer_tex != null


func _viewer_load() -> void:
	viewer_tex = null
	if viewer_idx >= 0 and viewer_idx < shots.size():
		var img := Image.load_from_file(str(shots[viewer_idx]))
		if img != null and not img.is_empty():
			viewer_tex = ImageTexture.create_from_image(img)


func _viewer_input() -> void:
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		if d.x != 0 and shots.size() > 1 and viewer_idx >= 0:   # -1 = foto de troféu (sozinha)
			viewer_idx = wrapi(viewer_idx + d.x, 0, shots.size())
			_viewer_load()
			_play("tick")
	if Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_accept"):
		viewer_open = false
		viewer_tex = null
		_play("back")


# ---------------------------------------------------------------- troféus: nível, ranking e fotos (11/dez)

const TROF_CORES := {"bronze": Color("#cd7f32"), "prata": Color("#c0c8d8"), "ouro": Color("#ffd24a"),
	"platina": Color("#9fe8ff"), "lenda": Color("#ff8ad8")}
const TROF_FAIXA_NOME := {"bronze": "Bronze", "prata": "Prata", "ouro": "Ouro", "platina": "Platina", "lenda": "Lenda"}


func _estrelas_txt(n: int) -> String:
	return "★".repeat(clampi(n, 0, 5)) + "☆".repeat(5 - clampi(n, 0, 5))


func _shot_trofeu(path: String) -> String:
	# "Troféu de ouro: Veterano" (+ "e mais 1") quando a captura foi tirada sozinha num troféu
	var l = shot_trof.get(path.get_file(), [])
	if typeof(l) != TYPE_ARRAY or l.is_empty() or typeof(l[0]) != TYPE_DICTIONARY:
		return ""
	var t: Dictionary = l[0]
	var quem := str(t.get("jogador", ""))
	return "%sTroféu de %s: %s%s" % [quem + ": " if quem != "" else "", str(t.get("nivel", "")), str(t.get("nome", "")),
		"  e mais %d" % (l.size() - 1) if l.size() > 1 else ""]


func _trof_fotos() -> Array:
	# fotos dos troféus, mais nova primeiro: as que estão nas Capturas e as antigas (antes de 11/dez, .jpg)
	var out: Array = []
	for pth in shots:
		var tf := _shot_trofeu(str(pth))
		if tf != "":
			out.append({"path": str(pth), "txt": tf})
	var vistos := {}
	for o in out:
		vistos[o["path"]] = true
	var antigas: Array = []
	for tr in trophies.get("trofeus", []):
		var f := str(tr.get("foto", ""))
		if f != "" and not vistos.has(f) and int(tr.get("ganho", 0)) > 0:
			vistos[f] = true
			antigas.append({"path": f, "txt": "Troféu de %s: %s" % [str(tr.get("nivel", "")), str(tr.get("nome", ""))],
				"t": int(tr.get("ganho", 0))})
	antigas.sort_custom(func(x, y): return int(x["t"]) > int(y["t"]))
	return out + antigas


func _trof_abrir() -> void:
	trophies = _sky_json("sky-trofeus", ["listar"])
	_net_load()
	trof_sel = 0
	trof_open = true
	_play("accept")


func _trof_ver_foto(path: String) -> void:
	var i := shots.find(path)
	if i >= 0:
		viewer_idx = i
		_viewer_load()
	else:
		viewer_tex = null
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			viewer_idx = -1
			viewer_tex = ImageTexture.create_from_image(img)
	viewer_open = viewer_tex != null
	if viewer_open:
		_play("accept")


func _trof_input() -> void:
	var fotos := _trof_fotos()
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		if d.x != 0 and fotos.size() > 1:
			trof_sel = clampi(trof_sel + d.x, 0, fotos.size() - 1)
			_play("tick")
	if Input.is_action_just_pressed("sky_accept") and trof_sel < fotos.size():
		_trof_ver_foto(str(fotos[trof_sel]["path"]))
	elif Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_menu"):
		trof_open = false
		_play("back")


func _estrela5(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var ang := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if k % 2 == 0 else r * 0.45))
	_cv.draw_colored_polygon(pts, col)


func _estrelas(c: Vector2, r: float, n: int, col: Color, a: float) -> void:
	# 5 estrelas centradas em c; as n primeiras acesas na cor da faixa
	var passo := r * 2.5
	for k in 5:
		var p := c + Vector2((k - 2) * passo, 0)
		_estrela5(p, r, Color(col, a) if k < n else Color(1, 1, 1, 0.13 * a))


func _trof_thumb(path: String) -> Texture2D:
	if not trof_thumbs.has(path):
		trof_thumbs[path] = null
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.resize(384, int(384.0 * img.get_height() / max(1, img.get_width())), Image.INTERPOLATE_BILINEAR)
			trof_thumbs[path] = ImageTexture.create_from_image(img)
	return trof_thumbs[path]


func _draw_trof(w: float, h: float) -> void:
	var e := trof_t * trof_t * (3.0 - 2.0 * trof_t)
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.6 * e))
	var pw := minf(1120.0, w - 100.0)
	var ph := minf(640.0, h - 80.0)
	var r := Rect2((w - pw) / 2.0, (h - ph) / 2.0 + 24.0 * (1.0 - e), pw, ph)
	var fundo_j: Color = (palette[1] as Color).darkened(0.35) if not palette.is_empty() else Color("#0b1020")
	_rrect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.4 * e), 26)
	_rrect(r, Color(fundo_j, 0.96 * e), 26, Color(accent, 0.4 * e), 1)
	var x0 := r.position.x
	var y0 := r.position.y
	# cabeçalho
	_icon("trophy", Vector2(x0 + 52, y0 + 46), 30.0, Color(accent, e))
	_text("Troféus", Vector2(x0 + 82, y0 + 56), 26, Color(WHITE, e), true)
	_text("%d de %d conquistados" % [int(trophies.get("ganhos", 0)), int(trophies.get("total", 0))],
		Vector2(x0, y0 + 56), 16, Color(MUTED, e), false, pw - 40, HORIZONTAL_ALIGNMENT_RIGHT)

	# ---- coluna esquerda: o meu nível
	var nv: Dictionary = trophies.get("nivel", {})
	var n := int(nv.get("nivel", 1))
	var faixa := str(nv.get("faixa", "bronze"))
	var cor: Color = TROF_CORES.get(faixa, WHITE)
	var lw := pw * 0.42
	var cx := x0 + lw / 2.0 + 16.0
	var cy := y0 + 172.0
	var rr := 64.0
	_glow(Vector2(cx, cy), 140.0, Color(cor, 0.35 * e))
	_cv.draw_circle(Vector2(cx, cy), rr, Color(0, 0, 0, 0.35 * e))
	var pts := float(nv.get("pontos", 0))
	var base := float(nv.get("base", 0))
	var prox := maxf(base + 1.0, float(nv.get("prox", 1)))
	var frac := clampf((pts - base) / (prox - base), 0.0, 1.0)
	_cv.draw_arc(Vector2(cx, cy), rr, 0.0, TAU, 72, Color(1, 1, 1, 0.1 * e), 8.0, true)
	if frac > 0.0:
		_cv.draw_arc(Vector2(cx, cy), rr, -PI / 2.0, -PI / 2.0 + TAU * frac, 72, Color(cor, e), 8.0, true)
	_text("NÍVEL", Vector2(cx - 80, cy - 18), 13, Color(MUTED, e), true, 160, HORIZONTAL_ALIGNMENT_CENTER)
	_text(str(n), Vector2(cx - 80, cy + 28), 48, Color(WHITE, e), true, 160, HORIZONTAL_ALIGNMENT_CENTER)
	_estrelas(Vector2(cx, cy + rr + 30), 12.0, int(nv.get("estrelas", 1)), cor, e)
	_text("Faixa " + str(TROF_FAIXA_NOME.get(faixa, "Bronze")), Vector2(cx - lw / 2.0, cy + rr + 70), 19, Color(cor, e), true,
		lw, HORIZONTAL_ALIGNMENT_CENTER)
	_text("%d pts  ·  faltam %d para o nível %d" % [int(pts), int(prox - pts), n + 1], Vector2(cx - lw / 2.0, cy + rr + 94),
		15, Color(MUTED, e), false, lw, HORIZONTAL_ALIGNMENT_CENTER)
	# contagem por metal
	var cont: Dictionary = nv.get("contagem", {})
	var metais := ["platina", "ouro", "prata", "bronze"]
	var mw := 74.0
	var mx := cx - mw * 2.0
	for k in metais.size():
		var mc := Vector2(mx + mw * k + mw / 2.0, cy + rr + 128)
		_icon("trophy", mc, 20.0, Color(TROF_CORES[metais[k]], e))
		_text(str(int(cont.get(metais[k], 0))), Vector2(mc.x - 30, mc.y + 30), 17, Color(WHITE, e), true, 60,
			HORIZONTAL_ALIGNMENT_CENTER)

	# ---- coluna direita: ranking entre amigos
	var rx := x0 + lw + 40.0
	var rw := pw - lw - 72.0
	var ry := y0 + 104.0
	_text("RANKING ENTRE AMIGOS", Vector2(rx, ry), 14, Color(MUTED, e), true)
	var rk: Array = net.get("ranking", []) if typeof(net.get("ranking", [])) == TYPE_ARRAY else []
	if rk.is_empty():
		rk = [{"apelido": profile_name if profile_name != "" else "Você", "eu": true, "posicao": 1, "nivel": n,
			"estrelas": int(nv.get("estrelas", 1)), "faixa": faixa, "pontos": int(pts), "avatar": ""}]
	var linhas := mini(rk.size(), 5)
	var eu_i := -1
	for k in rk.size():
		if typeof(rk[k]) == TYPE_DICTIONARY and bool(rk[k].get("eu", false)):
			eu_i = k
	var mostra: Array = rk.slice(0, linhas)
	if eu_i >= linhas:   # fora do top 5: a minha linha aparece no lugar da última
		mostra[linhas - 1] = rk[eu_i]
	var lh := 54.0
	for k in mostra.size():
		var p = mostra[k]
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var eu := bool(p.get("eu", false))
		var lr := Rect2(rx, ry + 14.0 + k * lh, rw, lh - 8.0)
		_rrect(lr, Color(accent, 0.16 * e) if eu else Color(1, 1, 1, 0.04 * e), 12,
			Color(accent, 0.5 * e) if eu else Color(0, 0, 0, 0), 1)
		var pc: Color = TROF_CORES.get(str(p.get("faixa", "bronze")), WHITE)
		var pos := int(p.get("posicao", k + 1))
		_text("%dº" % pos, Vector2(lr.position.x + 10, lr.position.y + 30), 18,
			Color(Color("#ffd24a") if pos == 1 else MUTED, e), true, 40, HORIZONTAL_ALIGNMENT_CENTER)
		var av := _nulo(p.get("avatar"))
		var ac := Vector2(lr.position.x + 76, lr.position.y + lr.size.y / 2.0)
		_cv.draw_circle(ac, 18.0, Color(Color.from_string(_nulo(p.get("cor")), accent), 0.25 * e))
		if av != "" and _avatar_tex(av) != null:
			_icon("avatar:" + av, ac, 34.0, Color(1, 1, 1, e))
		else:
			_icon("friends", ac, 22.0, Color(WHITE, 0.8 * e))
		var nome := ("Você" if eu else "") if _apelido(p) == "" else _apelido(p) + ("  (você)" if eu else "")
		_text(nome, Vector2(lr.position.x + 106, lr.position.y + 22), 17, Color(WHITE, e), eu, rw - 300)
		_text("%d pts" % int(p.get("pontos", 0)), Vector2(lr.position.x + 106, lr.position.y + 40), 13, Color(DIM, e))
		_text("Nv %d" % int(p.get("nivel", 1)), Vector2(lr.end.x - 190, lr.position.y + 30), 17, Color(WHITE, e), true)
		_estrelas(Vector2(lr.end.x - 70, lr.position.y + lr.size.y / 2.0), 7.0, int(p.get("estrelas", 1)), pc, e)
	if net.get("ranking", []) is Array and (net.get("ranking", []) as Array).size() <= 1:
		var dica := "Adicione amigos na SkyNetwork para comparar níveis." if net.get("online", false) \
			else "Entre na SkyNetwork para ver o ranking com os amigos."
		_text(dica, Vector2(rx, ry + 14.0 + mostra.size() * lh + 22.0), 14, Color(DIM, e), false, rw)

	# ---- faixa de baixo: as fotos dos troféus
	var fy := y0 + ph - 196.0
	_text("MOMENTOS DOS TROFÉUS", Vector2(x0 + 40, fy), 14, Color(MUTED, e), true)
	var fotos := _trof_fotos()
	if fotos.is_empty():
		_text("Quando um troféu vier durante o jogo, a tela daquela hora fica guardada aqui e nas Capturas.",
			Vector2(x0 + 40, fy + 60), 16, Color(DIM, e), false, pw - 80)
	else:
		var tw := 192.0
		var th := 108.0
		var gap := 16.0
		var cabe := int((pw - 80.0 + gap) / (tw + gap))
		var ini := clampi(trof_sel - cabe + 1, 0, maxi(0, fotos.size() - cabe))
		for k in range(ini, mini(fotos.size(), ini + cabe)):
			var tr := Rect2(x0 + 40 + (k - ini) * (tw + gap), fy + 16, tw, th)
			var sel := k == trof_sel
			var tex := _trof_thumb(str(fotos[k]["path"]))
			_rrect(tr.grow(2), Color(0, 0, 0, 0.5 * e), 10)
			if tex != null:
				_draw_cover(tex, tr, e)
			_rrect(tr, Color(0, 0, 0, 0), 9, Color(accent, e) if sel else Color(1, 1, 1, 0.2 * e), 3 if sel else 1)
			_icon("trophy", tr.position + Vector2(18, 18), 16.0, Color("#ffd24a", e))
		if trof_sel < fotos.size():
			_text(str(fotos[trof_sel]["txt"]), Vector2(x0 + 40, fy + th + 46), 16, Color(WHITE, e), true, pw - 80)
	# botões
	var dicas := "◀ ▶  fotos      A  ver em tela cheia      B  fechar" if not fotos.is_empty() else "B  fechar"
	_text(dicas, Vector2(x0, y0 + ph - 22), 14, Color(DIM, e), false, pw - 40, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- sons (sintetizados)

func _make_sounds() -> void:
	sfx["tick"] = _synth([[1975.0, 1.0], [3950.0, 0.25]], 0.07, 0.002, 0.018, 0.22)
	sfx["swoosh"] = _synth([[740.0, 1.0], [1480.0, 0.35], [1110.0, 0.4]], 0.12, 0.004, 0.04, 0.2)
	sfx["accept"] = _synth_seq([[988.0, 0.0], [1480.0, 0.06]], 0.22, 0.25)
	sfx["back"] = _synth_seq([[1175.0, 0.0], [784.0, 0.06]], 0.2, 0.2)
	sfx["chime"] = _chime()
	for k in sfx:
		var p := AudioStreamPlayer.new()
		p.stream = sfx[k]
		p.volume_db = -2.0 if k == "chime" else -9.0
		add_child(p)
		players[k] = p


func _play(key: String) -> void:
	if not sounds_on or modo_leve or not players.has(key):
		return
	var p: AudioStreamPlayer = players[key]
	p.play()


func _pcm(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000.0))
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = rate
	st.stereo = false
	st.data = data
	return st


func _synth(partials: Array, dur: float, attack: float, decay: float, vol: float) -> AudioStreamWAV:
	var rate := 32000
	var n := int(dur * rate)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var tt := float(i) / rate
		var env: float = min(1.0, tt / attack) * exp(-tt / decay)
		var v := 0.0
		for p in partials:
			v += sin(TAU * float(p[0]) * tt) * float(p[1])
		s[i] = v * env * vol
	return _pcm(s, rate)


func _synth_seq(notes: Array, dur: float, vol: float) -> AudioStreamWAV:
	var rate := 32000
	var n := int(dur * rate)
	var s := PackedFloat32Array()
	s.resize(n)
	for note in notes:
		var f: float = note[0]
		var start := int(float(note[1]) * rate)
		for i in range(start, n):
			var tt := float(i - start) / rate
			var env: float = min(1.0, tt / 0.004) * exp(-tt / 0.05)
			s[i] += (sin(TAU * f * tt) + 0.3 * sin(TAU * f * 2.0 * tt)) * env * vol
	return _pcm(s, rate)


func _chime() -> AudioStreamWAV:
	# Acorde de abertura do SkyStation (original): Lá maior com nona, notas entrando em cascata,
	# ataque suave e um eco curto. ~2,6 s.
	var rate := 22050
	var dur := 2.6
	var n := int(dur * rate)
	var s := PackedFloat32Array()
	s.resize(n)
	var notes := [[220.0, 0.00, 0.30], [329.63, 0.08, 0.22], [440.0, 0.16, 0.20],
		[554.37, 0.26, 0.17], [659.25, 0.36, 0.15], [987.77, 0.50, 0.10], [1318.5, 0.62, 0.06]]
	for note in notes:
		var f: float = note[0]
		var start := int(float(note[1]) * rate)
		var amp: float = note[2]
		for i in range(start, n):
			var tt := float(i - start) / rate
			var env: float = min(1.0, tt / 0.12) * exp(-tt / 1.1)
			var v := sin(TAU * f * tt) + 0.25 * sin(TAU * f * 2.0 * tt + 0.3) + 0.08 * sin(TAU * f * 3.0 * tt)
			v *= 1.0 + 0.06 * sin(TAU * 5.0 * tt)  # vibrato leve
			s[i] += v * env * amp
	var d1 := int(0.19 * rate)
	for i in range(n - 1, d1 - 1, -1):  # eco
		s[i] += s[i - d1] * 0.28
	for i in n:
		var fade: float = min(1.0, float(n - i) / (0.3 * rate))
		s[i] = tanh(s[i] * 0.9) * 0.55 * fade
	return _pcm(s, rate)


# ---------------------------------------------------------------- desenho

func _make_glow() -> void:
	# Brilho radial macio (curva gaussiana), usado no halo da logo e da categoria.
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for i in 9:
		var x := float(i) / 8.0
		offs.append(x)
		cols.append(Color(1, 1, 1, exp(-x * x * 4.5) * (1.0 - x)))
	g.offsets = offs
	g.colors = cols
	glow_tex = GradientTexture2D.new()
	glow_tex.gradient = g
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(1.0, 0.5)
	glow_tex.width = 256
	glow_tex.height = 256
	# degradê do painel lateral (transparente → escuro), sem faixas
	var g2 := Gradient.new()
	g2.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g2.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.82), Color(1, 1, 1, 0.92)])
	side_tex = GradientTexture2D.new()
	side_tex.gradient = g2
	side_tex.width = 256
	side_tex.height = 4
	# Fase 9.1: véus sobre a arte do jogo (esquerda escura para o menu, faixas em cima e embaixo)
	var g3 := Gradient.new()
	g3.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 1.0])
	g3.colors = PackedColorArray([Color(0, 0, 0, 0.86), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.42), Color(0, 0, 0, 0.5)])
	shade_h = GradientTexture2D.new()
	shade_h.gradient = g3
	shade_h.width = 256
	shade_h.height = 4
	var g4 := Gradient.new()
	g4.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	g4.colors = PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.7)])
	shade_v = GradientTexture2D.new()
	shade_v.gradient = g4
	shade_v.fill_from = Vector2(0, 0)
	shade_v.fill_to = Vector2(0, 1)
	shade_v.width = 4
	shade_v.height = 256


func _glow(c: Vector2, radius: float, col: Color) -> void:
	if modo_leve:
		return
	_cv.draw_texture_rect(glow_tex, Rect2(c - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)


func _sb(key: String, col: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var k := "%s|%s|%d|%s|%d" % [key, col.to_html(), radius, border.to_html(), bw]
	if styles.has(k):
		return styles[k]
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	if styles.size() > 400:
		styles.clear()
	styles[k] = s
	return s


func _rrect(r: Rect2, col: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	_cv.draw_style_box(_sb("r", col, radius, border, bw), r)


func _text(s: String, pos: Vector2, fsize: int, col: Color, bold: bool = false, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := font_bold if bold else font
	if width > 0.0:
		_cv.draw_string(f, pos, s, align, width, fsize, col, TextServer.JUSTIFICATION_NONE)
	else:
		_cv.draw_string(f, pos, s, align, -1, fsize, col)


func _text_shadow(s: String, pos: Vector2, fsize: int, col: Color, bold: bool = false, width: float = -1.0,
		align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_text(s, pos + Vector2(0, 2), fsize, Color(0, 0, 0, col.a * 0.45), bold, width, align)
	_text(s, pos, fsize, col, bold, width, align)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if camada != null:
		var jt := _janela_t()
		desfoque.visible = jt > 0.001 and not low_gfx
		if desfoque.visible:
			desfoque_mat.set_shader_parameter("forca", jt * jt * (3.0 - 2.0 * jt))
		camada.queue_redraw()
	if running_pid != -1 and tr_kind != "abrir":
		_draw_splash(w, h, 1.0, 1.0)
		if intro_jogo_t >= 0.0:
			marca.desenhar(w, h, intro_jogo_t)
		return
	_draw_intro(w, h)
	if ui_alpha <= 0.0:
		return
	if (settings != null and settings.visible) or (hub != null and hub.visible):
		return  # Configurações / SkyNetwork abertas: só o fundo de ondas fica atrás delas
	var a := ui_alpha
	if not fundo.is_empty():
		_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.32 * a))
	if viewer_open:
		_draw_viewer(w, h)
	elif recv_open:
		_draw_receive(w, h)
	elif not storage_data.is_empty():
		_draw_storage(w, h)
	else:
		if store_t < 1.0:   # com a loja cobrindo tudo, o menu nem é desenhado
			if estilo == "ps3" or est == null:
				_draw_game_art(w, h, a)
				_draw_header(w, h, a)
				_draw_xmb(w, h, a)
				_draw_ficha(w, h, a)
				_draw_footer(w, h, a)
			else:
				est.desenhar(estilo, w, h, a)
			if slider_t > 0.0:
				_draw_slider(w, h)
		if store_t > 0.0:
			_draw_store(w, h, a)
	if toast_t > 0.0 and not notif_open:
		var ta: float = clamp(toast_t, 0.0, 1.0) * a
		var icon_w := 34.0 if toast_icon != "" else 0.0
		# avisos longos (erros com código) quebram em linhas em vez de sair da tela
		var maxw := w - 96.0 - 48.0 - icon_w
		var tsz := font.get_multiline_string_size(toast_msg, HORIZONTAL_ALIGNMENT_LEFT, maxw, 18)
		var tw := minf(tsz.x, maxw) + 48.0 + icon_w
		var r := Rect2(w - tw - 48.0, 100, tw, maxf(44.0, tsz.y + 18.0))   # canto superior direito, como as notificações de console
		_rrect(r, Color(0, 0, 0, 0.62 * ta), 22, Color(accent, 0.55 * ta), 1)
		if toast_icon.begins_with("marca"):   # 15/dez: símbolo animado (controle vibrando, nuvem, boas-vindas)
			marca.mini(toast_icon, Vector2(r.position.x + 32, r.position.y + 22), 22.0, t - toast_ini, accent, ta)
		elif toast_icon != "":
			_icon(toast_icon, Vector2(r.position.x + 32, r.position.y + 22), 24.0, Color(accent, ta))
		_cv.draw_multiline_string(font, Vector2(r.position.x + 24 + icon_w, r.position.y + 29), toast_msg,
			HORIZONTAL_ALIGNMENT_LEFT, maxw, 18, -1, Color(WHITE, ta))
	if busca_t > 0.0:
		_draw_busca(w, h)
	if dim_t > 0.0:
		_draw_dim(w, h)
	if inst_pid != -1 and intro_t >= INTRO_LEN:
		if inst_open:
			_draw_install(w, h)
		else:
			_draw_install_pill(w, h)
	if tr_kind != "":
		_draw_transicao(w, h)



func _draw_intro(w: float, h: float) -> void:
	if intro_t >= INTRO_LEN:
		return
	# Continua a tela de boot: mesma logo, mesmo lugar e tamanho em pixels. O fundo de ondas do
	# launcher aparece por trás (0 → 0,9 s), a logo brilha, e depois sobe e some (2,2 → 3,0 s)
	# enquanto a barra de categorias entra.
	var leave: float = clamp((intro_t - 2.2) / 0.8, 0.0, 1.0)
	var e_out := leave * leave * (3.0 - 2.0 * leave)
	var reveal: float = clamp(intro_t / 0.9, 0.0, 1.0)
	var px: float = size.y / max(1.0, float(DisplayServer.window_get_size().y))  # unidades por pixel real
	var center := Vector2(w / 2.0, h / 2.0 - 20.0 * px)
	center.y -= e_out * h * 0.18
	var la := 1.0 - e_out
	# fundo da tela de boot sumindo
	_cv.draw_rect(Rect2(0, 0, w, h), Color(Color("040817"), 1.0 - reveal))
	if la <= 0.0:
		return
	var pulse := 0.85 + 0.15 * sin(intro_t * 3.0)
	var flash: float = clamp(1.0 - absf(intro_t - 1.2) / 0.4, 0.0, 1.0)  # lampejo quando o acorde toca
	_glow(center, 420.0, Color(Marca.PULSO, (0.22 * pulse + 0.12 * flash) * la))
	# 15/dez: o símbolo da marca, parado no mesmo lugar e tamanho da tela de boot (Plymouth), ganha vida:
	# clique de luz na diagonal, balanço de controle e o SKYSTATION embaixo (marca.gd → ligar)
	var larg := LOGO_BOOT_LARG * px * (1.0 - 0.25 * e_out)
	marca.ligar(center, larg, intro_t, la)
	var tag_a: float = clamp((intro_t - 1.2) / 0.6, 0.0, 1.0) * la
	_text("seu console, do seu jeito", Vector2(0, center.y + larg / Marca.ASPECTO * 0.8 + larg * 0.16 + 34.0 * px), 17,
		Color(MUTED, tag_a), false, w, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_header(w: float, _h: float, a: float) -> void:
	marca.logo_horizontal(52, 50, 25, Marca.PULSO, Marca.CEU, WHITE, a)   # 15/dez: a marca no lugar do texto
	if profile_name != "":   # perfil e troféus
		var who := profile_name
		if jogador2_nome != "":
			who += "  +  " + jogador2_nome   # 13.21: partida em dupla
		if int(trophies.get("total", 0)) > 0 and profile_id != "convidado":
			who += "   %d/%d troféus" % [int(trophies.get("ganhos", 0)), int(trophies.get("total", 0))]
		_text(who, Vector2(54, 84), 15, Color(MUTED, a))

	var dt := Time.get_datetime_dict_from_system()
	var clock := "%02d:%02d" % [dt["hour"], dt["minute"]]
	var date := "%s, %d de %s" % [WEEKDAYS[dt["weekday"]], dt["day"], MONTHS[dt["month"] - 1]]
	var cw := font_bold.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_text_shadow(clock, Vector2(w - 56 - cw, 60), 30, Color(WHITE, a), true)
	var dw := font.get_string_size(date, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_text(date, Vector2(w - 56 - dw, 82), 15, Color(MUTED, a))

	# status: bateria, controles (com bateria) e Wi-Fi
	var x := w - 70.0 - maxf(cw, dw) - 30.0
	if bat_cap >= 0:
		var tw := font.get_string_size("%d%%" % bat_cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		_text("%d%%" % bat_cap, Vector2(x - tw + 14, 62), 15, Color(WHITE, 0.9 * a))
		_battery(Vector2(x - tw - 30, 49), bat_cap, bat_charging, a)
		x -= tw + 62.0
	if pads > 0:
		# 8.1.3: porcentagem e raio de "carregando" de cada controle (o primeiro com texto, como a bateria)
		var ptxt := ""
		var pchg := false
		if not pad_bats.is_empty():
			ptxt = "%d%%" % int(pad_bats[0][0])
			pchg = bool(pad_bats[0][1])
		var ptw := font.get_string_size(ptxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if ptxt != "" else 0.0
		var low := not pad_bats.is_empty() and int(pad_bats[0][0]) <= 15 and not pchg
		if ptxt != "":
			_text(ptxt, Vector2(x - ptw + 14, 62), 15, Color(Color("ffaa5a") if low else WHITE, 0.9 * a))
		var ix := x - ptw - (14.0 if pchg else 4.0)
		if pchg:   # raio: carregando
			var b := Vector2(x - ptw + 2, 50)
			_cv.draw_colored_polygon(PackedVector2Array([b + Vector2(1, -9), b + Vector2(-5, 1), b + Vector2(-1, 1),
				b + Vector2(-3, 9), b + Vector2(4, -2), b + Vector2(0, -2)]), Color(accent, a))
		_icon("pad", Vector2(ix - 12, 50), 30.0, Color(WHITE, 0.85 * a))
		if pads > 1:
			_text(str(pads), Vector2(ix + 2, 66), 13, Color(accent, a), true)
		for i in range(1, pad_bats.size()):  # outros controles: tracinhos de nível embaixo do ícone
			var cap: int = int(pad_bats[i][0])
			var lvl := clampi(int(ceil(cap / 25.0)), 1, 4)
			for k in 4:
				var col := Color(accent, a) if k < lvl else Color(WHITE, 0.2 * a)
				_cv.draw_rect(Rect2(ix - 24 + k * 6.5, 68 + (i - 1) * 6, 5, 3), col)
		x = ix - 12 - 46.0
	if wifi_q >= 0:
		var bars: int = 1 + int(clamp(wifi_q, 0, 70) / 18)
		for i in 4:
			var bh := 6.0 + i * 5.0
			var col := Color(WHITE, 0.9 * a) if i < bars else Color(WHITE, 0.25 * a)
			_cv.draw_rect(Rect2(x - 12 + i * 7, 62 - bh, 5, bh), col)
		x -= 46.0
	if central_on:   # Central web ligada em segundo plano
		_icon("download", Vector2(x, 50), 26.0, Color(accent, 0.95 * a))


func _cat_x(i: float, w: float) -> float:
	var anchor := w * 0.25
	var gap: float = clamp(w * 0.115, 130.0, 190.0)
	return anchor + (i - cat_smooth) * gap


func _draw_xmb(w: float, h: float, a: float) -> void:
	var bar_y: float = h * 0.30
	var anchor := w * 0.25

	# categorias
	for i in cats.size():
		var x := _cat_x(float(i), w)
		if x < -100 or x > w + 100:
			continue
		var dist: float = abs(float(i) - cat_smooth)
		var on: float = clamp(1.0 - dist, 0.0, 1.0)
		var s := 46.0 + 22.0 * on
		var ca := a * (0.45 + 0.55 * on) * clampf(1.4 - dist * 0.25, 0.0, 1.0)
		if on > 0.3:
			_glow(Vector2(x, bar_y), 90.0, Color(palette[3], 0.30 * on * a))
		_icon(str(cats[i]["icon"]), Vector2(x, bar_y), s, Color(WHITE, ca))
		if on > 0.05:
			var title: String = cats[i]["title"]
			_text_shadow(title, Vector2(x - 120, bar_y + s / 2.0 + 30), 18, Color(WHITE, on * a), true, 240,
				HORIZONTAL_ALIGNMENT_CENTER)

	if cats.is_empty():
		return
	var items: Array = cats[cat]["items"]
	var cur := _cur_item()
	var col_x := anchor
	var sel_y := bar_y + 128.0
	for j in items.size():
		var off := float(j) - item_smooth
		var y: float
		if off < -0.5:
			y = bar_y - 92.0 + (off + 1.0) * 74.0      # itens acima da barra (já passados)
		elif off <= 0.5:
			y = sel_y + off * 160.0
		else:
			y = sel_y + 120.0 + (off - 1.0) * 74.0
		if y < -60.0 or y > h + 60.0:
			continue
		var sel: float = clamp(1.0 - abs(off) * 1.6, 0.0, 1.0)
		var ia := a * (0.5 + 0.5 * sel)
		if off < -0.5:
			ia = a * 0.35
		ia *= clampf((h - 90.0 - y) / 70.0, 0.0, 1.0)  # some suavemente perto do rodapé
		_draw_item(items[j], Vector2(col_x, y), sel, ia, j == cur)


func _draw_item(it: Dictionary, c: Vector2, sel: float, a: float, is_cur: bool) -> void:
	if it["kind"] == "shot":
		_draw_shot_item(it, c, sel, a)
		return
	var game: bool = it["kind"] == "game"
	var ih := 58.0 + 46.0 * sel if game else 44.0 + 22.0 * sel
	var iw := ih * 0.75 if game else ih
	var r := Rect2(c.x - iw / 2.0, c.y - ih / 2.0, iw, ih)
	var col: Color = it["color"]
	if col.a == 0.0:
		col = accent
	if game:
		if sel > 0.5:  # brilho atrás do item selecionado
			_glow(c, ih * 1.25, Color(col.lightened(0.2), 0.9 * sel * a))
		if is_cur:
			sel_rect = r
		var cover: Texture2D = it["cover"]
		if cover != null:
			_rrect(r.grow(2), Color(0, 0, 0, 0.5 * a), 10)
			_draw_cover(cover, r, a)
			_rrect(r, Color(0, 0, 0, 0), 9, Color(1, 1, 1, 0.22 * a + 0.4 * sel * a), 2 if sel > 0.5 else 1)
		else:
			_capa_gerada(r, str(it["title"]), _rotulo_jogo(it.get("game", {})), col, a)
			_rrect(r, Color(0, 0, 0, 0), 9, Color(1, 1, 1, 0.22 * a + 0.4 * sel * a), 2 if sel > 0.5 else 1)
		if it.get("original", false):
			_selo_original(r, a)
	else:
		var gcol: Color = it["color"] if it.get("kind", "") == "action" and it["color"].a > 0.0 else WHITE
		_icon(str(it["glyph"]), c, ih * 0.72, Color(gcol, a * (gcol.a if gcol != WHITE else 1.0)))

	var tx := c.x + maxf(iw, 66.0) / 2.0 + 26.0
	var ts := int(20 + 8 * sel)
	var maxw: float = size.x - tx - 60
	if ficha_a > 0.02:   # a ficha ocupa a direita: o texto do item não passa por baixo dela
		maxw = lerpf(maxw, size.x * 0.60 - 50.0 - tx, ficha_a)
	_text_shadow(str(it["title"]), Vector2(tx, c.y + (ts * 0.35 if sel < 0.5 else -4.0)), ts,
		Color(WHITE, a), sel > 0.5, maxw)
	if sel > 0.5 and str(it["sub"]) != "":
		_text(str(it["sub"]), Vector2(tx, c.y + 24), 16, Color(accent.lightened(0.25), a * sel))
	if is_cur and sel > 0.8 and str(it.get("desc", "")) != "" and it["kind"] == "game":
		_cv.draw_multiline_string(font, Vector2(tx, c.y + 50), str(it["desc"]), HORIZONTAL_ALIGNMENT_LEFT, maxw - 20, 15, 2,
			Color(MUTED, a * sel))


func _draw_shot_item(it: Dictionary, c: Vector2, sel: float, a: float) -> void:
	var ih := 54.0 + 46.0 * sel
	var iw := ih * 16.0 / 9.0
	var r := Rect2(c.x - iw / 2.0, c.y - ih / 2.0, iw, ih)
	if not it.has("thumb"):
		it["thumb"] = null
		var img := Image.load_from_file(str(it["path"]))  # carrega só quando aparece na tela
		if img != null and not img.is_empty():
			img.resize(320, int(320.0 * img.get_height() / max(1, img.get_width())), Image.INTERPOLATE_BILINEAR)
			it["thumb"] = ImageTexture.create_from_image(img)
	if sel > 0.5:
		_glow(c, iw * 0.8, Color(accent, 0.6 * sel * a))
	_rrect(r.grow(2), Color(0, 0, 0, 0.5 * a), 8)
	if it["thumb"] != null:
		_draw_cover(it["thumb"], r, a)
	_rrect(r, Color(0, 0, 0, 0), 7, Color(1, 1, 1, 0.25 * a + 0.4 * sel * a), 2 if sel > 0.5 else 1)
	var tx := c.x + iw / 2.0 + 24.0
	var ts := int(20 + 6 * sel)
	_text_shadow(str(it["title"]), Vector2(tx, c.y + (ts * 0.35 if sel < 0.5 else -4.0)), ts, Color(WHITE, a),
		sel > 0.5, size.x - tx - 60)
	if sel > 0.5:
		_text(str(it["sub"]), Vector2(tx, c.y + 24), 16, Color(accent.lightened(0.25), a * sel))


func _draw_viewer(w: float, h: float) -> void:
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.92))
	if viewer_tex != null:
		var ts := viewer_tex.get_size()
		var k: float = minf((w - 80.0) / ts.x, (h - 120.0) / ts.y)
		var sz := ts * k
		_cv.draw_texture_rect(viewer_tex, Rect2((w - sz.x) / 2.0, (h - sz.y) / 2.0 - 10.0, sz.x, sz.y), false)
	var name := str(shots[viewer_idx]).get_file().get_basename() if viewer_idx < shots.size() else ""
	var parts := name.split("_")
	var info := "%s  ·  %s   (%d de %d)" % [_shot_title("_".join(parts.slice(0, maxi(1, parts.size() - 1)))),
		_shot_date(parts[-1]), viewer_idx + 1, shots.size()]
	if viewer_idx >= 0 and viewer_idx < shots.size():
		var tf := _shot_trofeu(str(shots[viewer_idx]))
		if tf != "":
			_icon("trophy", Vector2(w / 2.0, h - 62), 22.0, Color("#ffd24a"))
			info = tf + "  ·  " + info
	elif viewer_idx < 0:
		info = "Foto do troféu"
	_text(info, Vector2(0, h - 26), 16, MUTED, false, w, HORIZONTAL_ALIGNMENT_CENTER)
	_text("◀ ▶  anterior / próxima      B  voltar      Y (na lista)  apagar", Vector2(0, 34), 14, DIM, false, w,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_slider(w: float, h: float) -> void:
	var e := slider_t * slider_t * (3.0 - 2.0 * slider_t)
	var pw := 520.0
	var r := Rect2((w - pw) / 2.0, h - 150.0 + (1.0 - e) * 40.0, pw, 96)
	_rrect(r, Color(palette[1].darkened(0.4), 0.92 * e), 18, Color(accent, 0.5 * e), 1)
	var kind := slider_kind if slider_kind != "" else "volume"
	_icon("sun" if kind == "brilho" else "sound", r.position + Vector2(44, 48), 34.0, Color(WHITE, e))
	_text("Brilho da tela" if kind == "brilho" else "Volume", r.position + Vector2(82, 36), 18, Color(WHITE, e), true)
	var bar := Rect2(r.position.x + 82, r.position.y + 54, pw - 180, 8)
	_rrect(bar, Color(1, 1, 1, 0.15 * e), 4)
	if slider_val >= 0:
		_rrect(Rect2(bar.position, Vector2(bar.size.x * slider_val / 100.0, 8)), Color(accent, e), 4)
		_text("%d%%" % slider_val, Vector2(bar.end.x + 16, bar.position.y + 10), 18, Color(WHITE, e), true)
	_text("◀ ▶ ajustar     A / B  pronto", Vector2(r.position.x, r.end.y + 24), 14, Color(DIM, e), false, pw,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_dim(w: float, h: float) -> void:
	# descanso de tela: escurece, mostra só a hora; aperte qualquer botão para voltar
	var e := dim_t
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.78 * e))
	var dt := Time.get_datetime_dict_from_system()
	var clock := "%02d:%02d" % [dt["hour"], dt["minute"]]
	var drift := Vector2(sin(t * 0.05) * 60.0, cos(t * 0.037) * 30.0)   # anda devagar (protege a tela)
	_text(clock, Vector2(0, h / 2.0 + 10) + drift, 72, Color(WHITE, 0.55 * e), true, w, HORIZONTAL_ALIGNMENT_CENTER)
	var date := "%s, %d de %s" % [WEEKDAYS[dt["weekday"]], dt["day"], MONTHS[dt["month"] - 1]]
	_text(date, Vector2(0, h / 2.0 + 46) + drift, 18, Color(MUTED, 0.5 * e), false, w, HORIZONTAL_ALIGNMENT_CENTER)
	if off_countdown >= 0.0:
		_text(("Desligando" if on_battery else "Entrando em modo de espera") +
			" por inatividade em %d s — aperte qualquer botão" % int(ceil(off_countdown)),
			Vector2(0, h - 60), 18, Color(Color("ffaa5a"), e), false, w, HORIZONTAL_ALIGNMENT_CENTER)


func _battery(p: Vector2, cap: int, charging: bool, a: float) -> void:
	var col := Color(WHITE, 0.9 * a)
	_rrect(Rect2(p, Vector2(26, 13)), Color(0, 0, 0, 0), 3, col, 2)
	_cv.draw_rect(Rect2(p + Vector2(26, 4), Vector2(3, 5)), col)
	var fill := Color(Color("ffaa5a"), a) if cap <= 15 and not charging else Color(accent, a)
	_cv.draw_rect(Rect2(p + Vector2(3, 3), Vector2(20.0 * clampi(cap, 0, 100) / 100.0, 7)), fill)
	if charging:  # raio
		_cv.draw_colored_polygon(PackedVector2Array([p + Vector2(14, -2), p + Vector2(8, 7), p + Vector2(13, 7),
			p + Vector2(11, 15), p + Vector2(18, 5), p + Vector2(13, 5)]), Color(WHITE, a))


func _draw_cover(tex: Texture2D, r: Rect2, a: float) -> void:
	# recorta a capa para caber no retângulo sem distorcer ("cover")
	var ts := tex.get_size()
	var target := r.size.x / r.size.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > target:
		var nw := ts.y * target
		src = Rect2((ts.x - nw) / 2.0, 0, nw, ts.y)
	else:
		var nh := ts.x / target
		src = Rect2(0, (ts.y - nh) / 2.0, ts.x, nh)
	_cv.draw_texture_rect_region(tex, r.grow(-1), src, Color(1, 1, 1, a))


func _draw_footer(w: float, h: float, a: float) -> void:
	var hints := [["A", "Abrir"], ["B", "Voltar"], ["Y", _rotulo_y()]]
	var x := w - 60.0
	for i in range(hints.size() - 1, -1, -1):
		var label: String = hints[i][1]
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		x -= lw
		_text(label, Vector2(x, h - 40), 15, Color(MUTED, a))
		x -= 30.0
		_cv.draw_circle(Vector2(x + 11, h - 45), 11.0, Color(WHITE, 0.16 * a))
		_text(str(hints[i][0]), Vector2(x, h - 40), 13, Color(WHITE, 0.9 * a), true, 22, HORIZONTAL_ALIGNMENT_CENTER)
		x -= 26.0
	if skyroms_present:
		_icon("drive", Vector2(64, h - 46), 22.0, Color(accent, 0.8 * a))
		var sk_txt := "Pendrive de jogos conectado"
		if skyroms_hd:
			sk_txt = "Jogos do HD (SKYROMS)" + ("" if skyroms_rw else " · só leitura")
		_text(sk_txt, Vector2(86, h - 40), 14, Color(MUTED, a))


func _draw_panel(w: float, h: float) -> void:
	var e := panel_t * panel_t * (3.0 - 2.0 * panel_t)
	var pw := 380.0
	var x := w - pw * e
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.35 * e))
	_cv.draw_texture_rect(side_tex, Rect2(x, 0, pw, h), false, Color(palette[1].darkened(0.35), e))
	_cv.draw_line(Vector2(x, 0), Vector2(x, h), Color(accent, 0.35 * e), 1.0)
	# Muitas opções (disco, PS2) ou interface maior na TV: aperta o espaçamento para caber tudo.
	var step := clampf((h * 0.88 - 60.0) / maxf(1.0, panel_items.size()), 40.0, 54.0)
	var y0 := clampf(h * 0.30, 60.0, h - step * panel_items.size() + 10.0)
	for i in panel_items.size():
		var y := y0 + i * step
		var on := i == panel_sel
		if on:
			_rrect(Rect2(x + 22, y - 32, pw - 44, 46), Color(accent, 0.16 * e), 10, Color(accent, 0.5 * e), 1)
		_text(str(panel_items[i][0]), Vector2(x + 44, y), 20, Color(WHITE if on else MUTED, e), on)


# ---------------------------------------------------------------- central de notificações (Fase 8.1)
# Histórico em ~/skystation/notificacoes.json (gravado pelo sky-notify, sky-trofeus e sky-receber via
# skyhist.py). Abre deslizando um dedo de cima para baixo no touchpad do controle (ou N no teclado).
# ▲▼ escolhem · A abre a seção do aviso · Quadrado (X) apaga um · "Limpar todas" no topo · B fecha.

func _notif_path() -> String:
	return home_dir + "/skystation/notificacoes.json"


func _notif_load() -> void:
	var d = JSON.parse_string(_read_text(_notif_path(), "[]"))
	notif_list = d if typeof(d) == TYPE_ARRAY else []


func _notif_save() -> void:
	var tmp := _notif_path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(notif_list, "", true, true))   # full_precision: ids grandes intactos
	f.close()
	DirAccess.rename_absolute(tmp, _notif_path())   # troca atômica, como o skyhist.py


func _open_notifs() -> void:
	_notif_load()
	notif_open = true
	panel_open = false
	notif_sel = 1 if notif_list.size() > 0 else 0    # 0 = "Limpar todas"; começa na mais nova
	notif_scroll = float(notif_sel)
	_play("swoosh")
	cooldown = 0.2


func _close_notifs() -> void:
	notif_open = false
	_play("back")
	cooldown = 0.15


func _notif_rows() -> int:
	return notif_list.size() + (1 if notif_list.size() > 0 else 0)


func _notif_input(delta: float) -> void:
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		hold_t = 0.38
		if d.y != 0:
			_notif_move(d.y)
	elif d.y != 0:
		hold_t -= delta
		if hold_t <= 0.0:
			hold_t = 0.11
			_notif_move(d.y)
	if Input.is_action_just_pressed("sky_back") or Input.is_action_just_pressed("sky_notif"):
		_close_notifs()
	elif Input.is_action_just_pressed("sky_accept") and _notif_rows() > 0:
		if notif_sel == 0:
			notif_list = []
			_notif_save()
			notif_sel = 0
			_play("back")
			_toast("Notificações limpas", 2.0, "bell")
		else:
			var n: Dictionary = notif_list[notif_sel - 1]
			_play("accept")
			notif_open = false
			_notif_go(str(n.get("kind", "")))
	elif Input.is_action_just_pressed("sky_x") and notif_sel > 0 and notif_sel <= notif_list.size():
		notif_list.remove_at(notif_sel - 1)
		_notif_save()
		_play("back")
		if notif_list.is_empty():
			notif_sel = 0
		else:
			notif_sel = clampi(notif_sel, 1, notif_list.size())


func _notif_move(dy: int) -> void:
	var n := _notif_rows()
	if n <= 1:
		return
	var nv := clampi(notif_sel + dy, 0, n - 1)
	if nv != notif_sel:
		notif_sel = nv
		_play("tick")


func _goto_cat(cid: String) -> bool:
	for i in cats.size():
		if cats[i]["id"] == cid:
			cat = i
			return true
	return false


func _notif_go(kind: String) -> void:
	"""Abre a seção a que o aviso se refere."""
	match kind:
		"trofeu":
			if not _goto_cat("trofeus"):
				_toast("Os troféus aparecem na categoria Troféus", 2.5, "trophy")
		"controle":
			_open_settings(1)        # Configurações → Bluetooth
		"central":
			_open_receive()
		"bateria", "energia", "calor":
			_goto_cat("energia")
		"tv":
			_goto_cat("sistema")
		"pendrive", "usb", "jogo", "disco":
			if not _goto_cat("jogos"):
				_goto_cat("recentes")
		_:
			_goto_cat("sistema")


func _ago(epoch: float) -> String:
	var dsec := int(Time.get_unix_time_from_system() - epoch)
	if dsec < 60:
		return "agora"
	if dsec < 3600:
		return "há %d min" % (dsec / 60)
	if dsec < 86400:
		return "há %d h" % (dsec / 3600)
	return _fmt_when(int(epoch))


func _draw_notifs(w: float, h: float) -> void:
	var e := notif_t * notif_t * (3.0 - 2.0 * notif_t)
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.45 * e))
	var pw := minf(860.0, w - 120.0)
	var ph := minf(h * 0.78, 120.0 + 74.0 * maxf(2.0, float(_notif_rows())))
	var x := (w - pw) / 2.0
	var y := -ph + (ph + 28.0) * e        # desce do topo, como a cortina do Android
	var r := Rect2(x, y, pw, ph)
	_rrect(Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.35 * e), 26)
	_rrect(r, Color(palette[1].darkened(0.25) if not palette.is_empty() else Color.BLACK, 0.94 * e), 26,
		Color(accent, 0.35 * e), 1)
	# alça, como a cortina do Android
	_rrect(Rect2(x + pw / 2.0 - 28, y + ph - 16, 56, 5), Color(WHITE, 0.25 * e), 3)
	_icon("bell", Vector2(x + 50, y + 50), 30.0, Color(accent, e))
	_text("Notificações", Vector2(x + 78, y + 59), 24, Color(WHITE, e), true)
	var cnt := "%d" % notif_list.size() if notif_list.size() > 0 else "nenhuma"
	_text(cnt, Vector2(x, y + 59), 16, Color(MUTED, e), false, pw - 40, HORIZONTAL_ALIGNMENT_RIGHT)
	var top := y + 92.0
	var bottom := y + ph - 64.0
	if notif_list.is_empty():
		_text("Nenhuma notificação por aqui", Vector2(x, top + 70), 20, Color(MUTED, e), false, pw,
			HORIZONTAL_ALIGNMENT_CENTER)
		_text("Os avisos do console (controles, troféus, jogos recebidos…) ficam guardados aqui.",
			Vector2(x, top + 104), 15, Color(DIM, e), false, pw, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var row_h := 70.0
		var view := bottom - top
		var off := clampf(notif_scroll * row_h - view * 0.4, 0.0, maxf(0.0, _notif_rows() * row_h - view))
		for i in _notif_rows():
			var ry := top + i * row_h - off
			if ry < top - row_h * 0.5 or ry > bottom - row_h * 0.5:
				continue
			var on := i == notif_sel
			var rr := Rect2(x + 22, ry, pw - 44, row_h - 10)
			if on:
				_rrect(rr, Color(accent, 0.16 * e), 16, Color(accent, 0.55 * e), 1)
			if i == 0:
				_icon("trash", Vector2(rr.position.x + 34, rr.position.y + rr.size.y / 2), 24.0,
					Color(accent if on else MUTED, e))
				_text("Limpar todas", Vector2(rr.position.x + 66, rr.position.y + 38), 19,
					Color(WHITE if on else MUTED, e), on)
				continue
			var n: Dictionary = notif_list[i - 1]
			var ic := str(NOTIF_ICONS.get(str(n.get("kind", "")), "info"))
			_cv.draw_circle(Vector2(rr.position.x + 34, rr.position.y + rr.size.y / 2), 22.0, Color(accent, (0.22 if on else 0.1) * e))
			_icon(ic, Vector2(rr.position.x + 34, rr.position.y + rr.size.y / 2), 24.0, Color(WHITE if on else MUTED, e))
			var when := _ago(float(n.get("t", 0)))
			var ww := font.get_string_size(when, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			_text(str(n.get("text", "")), Vector2(rr.position.x + 70, rr.position.y + 38), 18,
				Color(WHITE if on else MUTED, e), on, rr.size.x - 110 - ww)
			_text(when, Vector2(rr.position.x + rr.size.x - ww - 20, rr.position.y + 37), 14, Color(DIM, e))
	# rodapé com os botões
	var hints := [["A", "Abrir"], ["□", "Apagar"], ["B", "Fechar"]] if not notif_list.is_empty() else [["B", "Fechar"]]
	var hx := x + pw - 34.0
	var hy := y + ph - 30.0
	for i in range(hints.size() - 1, -1, -1):
		var label: String = hints[i][1]
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		hx -= lw
		_text(label, Vector2(hx, hy), 14, Color(MUTED, e))
		hx -= 28.0
		_cv.draw_circle(Vector2(hx + 10, hy - 5), 10.0, Color(WHITE, 0.16 * e))
		_text(str(hints[i][0]), Vector2(hx, hy), 12, Color(WHITE, 0.9 * e), true, 20, HORIZONTAL_ALIGNMENT_CENTER)
		hx -= 24.0


func _draw_busy(w: float, h: float) -> void:
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.55))
	var c := Vector2(w / 2.0, h / 2.0 - 30)
	# 15/dez: animações da marca no lugar do anel de pontos: desligar/reiniciar soltam as metades do símbolo;
	# o resto (atualizar, copiar disco…) usa o "carregando"
	if busy_msg.begins_with("Desligando") or busy_msg == "Reiniciando…":
		marca.desligar(c, 120.0, t - energia_t0, 1.0, busy_msg == "Reiniciando…")
	else:
		marca.carregando(c, 96.0, t, 1.0, false, accent)
	_text(busy_msg, Vector2(0, c.y + 72), 22, WHITE, false, w, HORIZONTAL_ALIGNMENT_CENTER)
	if busy_thread != null and upd_pct >= 0.0:   # 13.56: barra da atualização do SkyStation
		var bw := minf(520.0, w * 0.6)
		var br := Rect2((w - bw) / 2.0, c.y + 98, bw, 10)
		_rrect(br, Color(WHITE, 0.14), 5)
		if upd_bar > 0.5:
			_rrect(Rect2(br.position, Vector2(maxf(10.0, bw * upd_bar / 100.0), br.size.y)), Color(accent), 5)
		_text("%d%%" % int(upd_bar), Vector2(0, c.y + 136), 16, MUTED, false, w, HORIZONTAL_ALIGNMENT_CENTER)
	if job_thread != null and job_cancel_hint and busy_msg != "Cancelando…":
		_text("B  cancelar", Vector2(0, c.y + 108), 15, DIM, false, w, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- SkyStore (Fase 12, etapa 2)

func _loja_refresh() -> void:
	if not FileAccess.file_exists(SKY_BIN + "/sky-store"):
		loja_at = t + 3600.0
		return
	loja_busy = true
	loja_at = t + 1800.0   # a vitrine muda pouco: de meia em meia hora (e logo depois de instalar)
	_bg(_run_json.bind(SKY_BIN + "/sky-store", ["listar"]), _on_loja)


func _on_loja(r: Dictionary) -> void:
	loja_busy = false
	if not r.has("itens"):
		loja_at = t + 120.0
		return
	var antes := JSON.stringify(loja.get("itens", []))
	loja = r
	store_quieto_t = 0.0
	if not r.get("ok", false):
		loja_at = t + 300.0   # sem internet agora: tenta de novo em 5 min
	var novos := 0
	for i in r.get("itens", []):
		if bool(i.get("atualizar", false)):
			novos += 1
	if JSON.stringify(r.get("itens", [])) != antes:
		_build_cats()
		if novos > 0:
			_toast("SkyStore: %d atualização(ões) disponível(is)" % novos, 3.5, "download")


func _loja_item(slug: String) -> Dictionary:
	for i in loja.get("itens", []):
		if str(i.get("slug", "")) == slug:
			return i
	return {}


func _loja_versao(i: Dictionary) -> String:
	var v = i.get("versao")
	return str(v.get("versao", "")) if typeof(v) == TYPE_DICTIONARY else ""


func _build_store_cat() -> Dictionary:
	# A loja aparece para quem está na SkyNetwork ou já instalou algo dela.
	var itens: Array = loja.get("itens", [])
	if itens.is_empty() and not net.get("na_rede", false):
		return {}
	var c := {"id": "skystore", "title": "SkyStore", "icon": "store", "items": []}
	c["items"].append(_act("Abrir a SkyStore", "Jogos, apps e emuladores  ·  L1/R1 trocam as seções", "loja_vitrine",
		"download", Color(accent)))
	if itens.is_empty():
		var msg := "Abrindo a loja…" if loja.is_empty() else (str(loja.get("erro", "")) if not loja.get("ok", true)
			else "Ainda não há nada publicado. Os jogos e apps oficiais da SkyStation aparecem aqui.")
		c["items"].append(_act("SkyStore", msg, "", "download"))
		return c
	for i in itens:
		if bool(i.get("sistema", false)) and not bool(i.get("atualizar", false)):
			continue   # 13.18: emuladores/apps do sistema ficam na vitrine; no menu só quando há atualização
		var slug := str(i.get("slug", ""))
		var tipo := str(i.get("tipo", "jogo"))
		var v := _loja_versao(i)
		var tem := _nulo(i.get("instalado"))
		var tam := 0.0
		if typeof(i.get("versao")) == TYPE_DICTIONARY:
			tam = float(i["versao"].get("tamanho", 0))
		var sub := ""
		if not bool(i.get("instalavel", true)):
			sub = "%s  ·  em breve no console" % tipo.capitalize()
		elif tem == "":
			sub = "%s  ·  versão %s  ·  %s  ·  A: baixar" % [tipo.capitalize(), v, _fmt_mb(tam)]
		elif bool(i.get("atualizar", false)):
			sub = "Atualização: versão %s (você tem a %s)  ·  A: atualizar" % [v, tem]
		else:
			sub = "Instalado  ·  versão %s  ·  A: abrir  ·  △: remover" % tem
		if bool(i.get("oficial", false)):
			sub = "★ Oficial  ·  " + sub
		var ic_tipo: String = {"jogo": "pad", "app": "apps", "emulador": "gauge", "tema": "palette", "pc": "pc"}.get(tipo, "store")
		var it := _act(str(i.get("nome", slug)), sub, "loja:" + slug, ic_tipo,
			Color(accent) if bool(i.get("atualizar", false)) else Color(0, 0, 0, 0))
		it["desc"] = str(i.get("resumo", ""))
		var capa := str(i.get("capa_local", ""))
		if capa == "":
			capa = str(i.get("icone", ""))   # 17/dez: sem capa, ao menos o ícone do app (não o de download)
		if capa != "":
			it["cover"] = _load_tex(capa)
		c["items"].append(it)
	return c


func _fmt_mb(b: float) -> String:
	if b >= 1e9:
		return "%.1f GB" % (b / 1e9)
	return "%d MB" % maxi(1, int(round(b / 1e6)))


func _loja_acao(slug: String, o_que: String) -> void:
	var i := _loja_item(slug)
	if i.is_empty():
		return
	if not bool(i.get("instalavel", true)):
		_toast("Esse tipo de item ainda não pode ser instalado pelo console", 3.0, "download")
		return
	var tem := _nulo(i.get("instalado"))
	if o_que == "":   # botão A: o que faz mais sentido agora
		o_que = "baixar" if tem == "" or bool(i.get("atualizar", false)) else "abrir"
	var nome := str(i.get("nome", slug))
	if bool(i.get("sistema", false)):   # 13.18: emuladores e apps do sistema (não precisam da SkyNetwork)
		match o_que:
			"baixar", "reinstalar", "restaurar", "voltar":
				var verbo: String = {"baixar": "Atualizando " if tem != "" else "Instalando ", "reinstalar": "Reinstalando ",
					"restaurar": "Restaurando a cópia verificada de ", "voltar": "Voltando a versão anterior de "}[o_que]
				_run_job([("instalar" if o_que == "baixar" else o_que), slug], verbo + nome + "…", "sky-store")
				return
			"abrir":
				var pj := str(i.get("pasta_jogo", ""))
				for g in games:
					if str(g.get("dir", "")) == pj:
						_play("accept")
						_launch(g)
						return
				_toast("Não achei o app no menu. Tente Recarregar jogos.", 3.0, "download")
				return
	match o_que:
		"baixar":
			if not net.get("na_rede", false):
				_toast("Entre na SkyNetwork para baixar da SkyStore", 3.0, "download")
				return
			_run_job(["instalar", slug], ("Atualizando " if tem != "" else "Baixando ") + nome + "…", "sky-store")
		"remover":
			if not confirm_delete:
				confirm_delete = true
				panel_open = true
				panel_items = [["Confirmar: remover " + nome, "loja_do:remover"], ["Cancelar", "close"]]
				panel_sel = 1
				return
			confirm_delete = false
			_run_job(["remover", slug], "Removendo " + nome + "…", "sky-store")
		"abrir":
			var pasta := home_dir + "/skystation/games/" + slug
			for g in games:
				if str(g.get("dir", "")) == pasta:
					_play("accept")
					_launch(g)
					return
			_toast("Não achei o jogo instalado. Tente Recarregar jogos.", 3.0, "download")


# ---------------------------------------------------------------- SkyStore em tela cheia (vitrine)
# Abre por cima do menu como a loja de um console: abas no topo (L1/R1), banner com os destaques,
# fileira/grade de cards e a página de cada item com os botões e o download acontecendo ali mesmo.

func _store_abrir(slug: String) -> void:
	store_open = true
	store_tab = 0
	store_row = 0
	store_sel = 0
	store_scroll = 0.0
	store_btn = 0
	store_confirm = false
	store_det = slug
	if slug != "":
		store_det_ult = slug
		store_det_t = 1.0
	panel_open = false
	cooldown = 0.2
	if loja.is_empty() and not loja_busy:
		_loja_refresh()


func _store_fechar() -> void:
	store_open = false
	store_quieto_t = 0.0
	store_det = ""
	_play("back")
	cooldown = 0.2


func _store_lista(tab: int) -> Array:
	var out := []
	for i in loja.get("itens", []):
		var tipo := str(i.get("tipo", "jogo"))
		match tab:
			1:
				if tipo != "jogo":
					continue
			2:
				if tipo != "app":
					continue
			3:
				if tipo != "emulador":
					continue
			4:
				if tipo != "pc":
					continue
			5:
				if _nulo(i.get("instalado")) == "" or tipo == "pc":
					continue
		out.append(i)
	if tab == 4:   # 13.32: biblioteca de PC: instalados primeiro, depois em ordem alfabética
		out.sort_custom(func(a, b):
			var ia := _nulo(a.get("instalado")) != ""
			var ib := _nulo(b.get("instalado")) != ""
			if ia != ib:
				return ia
			return str(a.get("nome", "")).naturalnocasecmp_to(str(b.get("nome", ""))) < 0)
	if tab == 5:   # quem tem atualização vem primeiro
		out.sort_custom(func(a, b): return bool(a.get("atualizar", false)) and not bool(b.get("atualizar", false)))
	return out


func _store_destaques() -> Array:
	var out := []
	var resto := []
	for i in loja.get("itens", []):
		if bool(i.get("sistema", false)) and _nulo(i.get("instalado")) != "" and not bool(i.get("atualizar", false)):
			continue   # 13.18: emulador já instalado e em dia não precisa de destaque
		if str(i.get("tipo", "")) == "pc":
			continue   # 13.32: a biblioteca de PC tem a aba própria
		(out if bool(i.get("oficial", false)) else resto).append(i)
	out.append_array(resto)
	return out.slice(0, 5)


func _store_foco() -> Dictionary:
	if store_det_ult != "" and store_det_t > 0.0:
		return _loja_item(store_det_ult)
	if store_tab == 0 and store_row == 0:
		var d := _store_destaques()
		return d[store_hero % d.size()] if not d.is_empty() else {}
	var l := _store_lista(store_tab)
	return l[clampi(store_sel, 0, l.size() - 1)] if not l.is_empty() else {}


func _store_capa(i: Dictionary) -> Texture2D:
	var p := str(i.get("capa_local", ""))
	if p == "":
		return null
	if not store_tex.has(p):
		store_tex[p] = _load_tex(p)
	return store_tex[p]


func _store_tamanho(i: Dictionary) -> float:
	return float(i["versao"].get("tamanho", 0)) if typeof(i.get("versao")) == TYPE_DICTIONARY else 0.0


func _store_selo(i: Dictionary) -> Array:
	"""[texto, destacado?] da linha de baixo do card, como o preço numa loja."""
	if not bool(i.get("instalavel", true)):
		return ["Em breve", false]
	if str(i.get("tipo", "")) == "pc":   # 13.32: de qual loja é (você já tem o jogo)
		return [str(i.get("autor", "PC")) + ("  ·  Instalado" if _nulo(i.get("instalado")) != "" else ""), false]
	if _nulo(i.get("instalado")) == "":
		return ["Grátis", false]
	if bool(i.get("atualizar", false)):
		return ["Atualização", true]
	return ["Instalado", false]


func _store_botoes(i: Dictionary) -> Array:
	if i.is_empty():
		return []
	if i.has("acoes"):   # 13.18: emuladores e apps do sistema: o sky-store diz quais botões cabem agora
		return i["acoes"]
	if not bool(i.get("instalavel", true)):
		return [["Em breve no console", ""]]
	var tem := _nulo(i.get("instalado"))
	var rem := "Confirmar: remover" if store_confirm else "Remover"
	if tem == "":
		return [["Baixar  ·  " + _fmt_mb(_store_tamanho(i)), "baixar"]]
	if bool(i.get("atualizar", false)):
		return [["Atualizar para a " + _loja_versao(i), "baixar"], ["Abrir", "abrir"], [rem, "remover"]]
	return [["Abrir", "abrir"], [rem, "remover"]]


func _store_economia() -> void:
	# Loja cobrindo a tela e nada mudando há meio segundo: o Godot só desenha quando algo muda
	# (como o menu faz durante o jogo). Botão, carrossel, download ou aviso acordam o desenho.
	var parada := store_open and store_t >= 1.0 and (store_det_t <= 0.0 or store_det_t >= 1.0) \
		and store_quieto_t > 0.5 and toast_t <= 0.0 and busy_msg == "" and tr_kind == "" and not dimmed
	if parada == store_economia:
		return
	store_economia = parada
	OS.low_processor_usage_mode = parada or menu_economia
	queue_redraw()


func _menu_economia(delta: float) -> void:
	# 13.51: modo leve + menu sem ninguém mexendo há meio segundo = o Godot para de desenhar a 30 quadros e
	# passa a 1 quadro por segundo (CPU e GPU livres para downloads, Steam/Heroic e o resto do sistema).
	leve_quieto_t += delta
	if Input.is_anything_pressed() or _nav_dir() != Vector2i.ZERO:
		leve_quieto_t = 0.0
	var tela_extra := (settings != null and settings.visible) or (hub != null and hub.visible)
	var parado := modo_leve and not store_open and not tela_extra and leve_quieto_t > 0.5 and toast_t <= 0.0 \
		and tr_kind == "" and busy_msg == "" and intro_t >= INTRO_LEN and not dimmed and running_pid == -1
	if parado == menu_economia:
		return
	menu_economia = parado
	leve_redraw_t = 0.0
	OS.low_processor_usage_mode = parado or store_economia
	queue_redraw()


func _tick_store(delta: float) -> void:
	store_quieto_t += delta
	if bg != null:
		bg.visible = store_t < 1.0   # as ondas ficam escondidas atrás da loja
	store_t = move_toward(store_t, 1.0 if store_open else 0.0, delta * 5.0)
	store_det_t = move_toward(store_det_t, 1.0 if store_det != "" else 0.0, delta * 6.0)
	if store_det == "" and store_det_t <= 0.0:
		store_det_ult = ""
	var alvo := float(store_sel)
	store_scroll = lerp(store_scroll, alvo, 1.0 - exp(-delta * 12.0))
	if store_open and store_det == "" and store_tab == 0:
		store_hero_t += delta
		if store_hero_t > (9.0 if store_row == 0 else 6.0):   # o banner gira sozinho, como na loja do PS5
			store_hero_t = 0.0
			store_hero += 1
			store_quieto_t = 0.0


func _store_input(delta: float) -> void:
	var d := _nav_dir()
	if d != Vector2i.ZERO or Input.is_anything_pressed():
		store_quieto_t = 0.0
	var passo := Vector2i.ZERO
	if d != store_hold:
		store_hold = d
		store_hold_t = 0.38
		passo = d
	elif d != Vector2i.ZERO:
		store_hold_t -= delta
		if store_hold_t <= 0.0:
			store_hold_t = 0.1
			passo = d
	if store_det != "":
		_store_input_item(passo)
		return
	if Input.is_action_just_pressed("sky_back"):
		_store_fechar()
		return
	var aba := 0
	if Input.is_action_just_pressed("sky_l1"):
		aba = -1
	elif Input.is_action_just_pressed("sky_r1"):
		aba = 1
	if aba != 0:
		store_tab = wrapi(store_tab + aba, 0, LOJA_ABAS.size())
		store_sel = 0
		store_row = 0
		store_scroll = 0.0
		_play("tick")
		return
	var lista := _store_lista(store_tab)
	if store_tab == 0 and store_row == 0:
		var dest := _store_destaques()
		if passo.x != 0 and dest.size() > 1:
			store_hero = wrapi(store_hero + passo.x, 0, dest.size())
			store_hero_t = 0.0
			_play("tick")
		elif passo.y > 0 and not lista.is_empty():
			store_row = 1
			_play("tick")
		if Input.is_action_just_pressed("sky_accept") and not dest.is_empty():
			_store_ver(dest[store_hero % dest.size()])
		return
	var cols := 9999 if store_tab == 0 else 6
	var n := lista.size()
	var novo := store_sel
	if passo.x != 0:
		novo = clampi(store_sel + passo.x, 0, maxi(0, n - 1))
	elif passo.y != 0:
		if store_tab == 0:
			if passo.y < 0:
				store_row = 0
				_play("tick")
		else:
			var v := store_sel + passo.y * cols
			if v >= 0 and v < n:
				novo = v
			elif passo.y > 0 and store_sel / cols < (n - 1) / cols:
				novo = n - 1   # última fileira incompleta: vai para o último card
	if novo != store_sel:
		store_sel = novo
		_play("tick")
	if Input.is_action_just_pressed("sky_accept") and n > 0:
		_store_ver(lista[clampi(store_sel, 0, n - 1)])


func _store_ver(i: Dictionary) -> void:
	store_det = str(i.get("slug", ""))
	store_det_ult = store_det
	store_btn = 0
	store_confirm = false
	_play("accept")


func _store_input_item(passo: Vector2i) -> void:
	var i := _loja_item(store_det)
	var bts := _store_botoes(i)
	if Input.is_action_just_pressed("sky_back"):
		store_det = ""
		store_confirm = false
		_play("back")
		return
	if passo.x != 0 and bts.size() > 1:
		var nb := clampi(store_btn + passo.x, 0, bts.size() - 1)
		if nb != store_btn:
			store_btn = nb
			store_confirm = false
			_play("tick")
	store_btn = clampi(store_btn, 0, maxi(0, bts.size() - 1))
	if not Input.is_action_just_pressed("sky_accept") or bts.is_empty():
		return
	var acao := str(bts[store_btn][1])
	if acao == "":
		return
	if busy_msg != "":
		_toast("Espere o download atual terminar", 2.5, "download")
		return
	match acao:
		"baixar":
			store_job = store_det
			_play("accept")
			_loja_acao(store_det, "baixar")
			if busy_msg == "":
				store_job = ""   # não começou (sem SkyNetwork etc.): o aviso já apareceu
		"abrir":
			_loja_acao(store_det, "abrir")   # a transição sai da capa grande desta página
		"reinstalar", "restaurar", "voltar":
			store_job = store_det
			_play("accept")
			_loja_acao(store_det, acao)
		"remover":
			if not store_confirm:
				store_confirm = true
				_play("tick")
				return
			store_job = store_det
			confirm_delete = true   # a confirmação já foi feita aqui na página
			_loja_acao(store_det, "remover")


# ---- desenho

func _capa_gerada(r: Rect2, titulo: String, rotulo: String, col: Color, a: float, icone: Texture2D = null, glyph: String = "") -> void:
	# 13.41: item sem capa (jogo do HD, emulador, app) vira uma "caixa" no estilo do PS: faixa de cima com a
	# plataforma, gradiente da cor do item, ícone do app (quando houver) e o título em até 3 linhas.
	if col.get_luminance() < 0.25:   # capas de jogo de PC vêm com cores quase pretas: clareia para ter volume
		col = col.lightened(0.22)
	_rrect(r, Color(col.darkened(0.55), a), 10)
	_grad(r.grow(-1), Color(col.darkened(0.15), 0.95 * a), Color(col.darkened(0.75), 0.95 * a), false)
	var fh := clampf(r.size.y * 0.13, 12.0, 34.0)
	_rrect(Rect2(r.position, Vector2(r.size.x, fh)), Color(0, 0, 0, 0.45 * a), 10)
	var fs_r := int(clampf(fh * 0.55, 8.0, 18.0))
	_text(_fit(rotulo.to_upper(), fs_r, r.size.x - 10.0, true), Vector2(r.position.x, r.position.y + fh * 0.5 + fs_r * 0.38),
		fs_r, Color(WHITE, 0.85 * a), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var meio := r.position.y + fh + (r.size.y - fh) * 0.36
	var lado := minf(r.size.x * 0.5, (r.size.y - fh) * 0.4)
	if icone != null:
		_cv.draw_texture_rect(icone, Rect2(r.get_center().x - lado / 2.0, meio - lado / 2.0, lado, lado), false, Color(1, 1, 1, a))
	elif glyph != "":
		_icon(glyph, Vector2(r.get_center().x, meio), lado * 0.9, Color(WHITE, 0.85 * a))
	var fs := int(clampf(r.size.x * 0.13 * (0.72 if titulo.length() > 28 else (0.85 if titulo.length() > 16 else 1.0)), 8.0, 26.0))
	var ty := r.position.y + fh + (r.size.y - fh) * 0.68 if (icone != null or glyph != "") else r.get_center().y - fs * 0.4
	_cv.draw_multiline_string(font_bold, Vector2(r.position.x + 6.0, ty), titulo, HORIZONTAL_ALIGNMENT_CENTER,
		r.size.x - 12.0, fs, 3, Color(WHITE, 0.95 * a))


func _rotulo_jogo(g: Dictionary) -> String:
	var gid := str(g.get("id", ""))
	if gid.begins_with("pc-steam-"):
		return "Steam"
	if gid.begins_with("pc-epic-"):
		return "Epic Games"
	if gid.begins_with("pc-gog-"):
		return "GOG"
	if str(g.get("sys", "")) != "" and ROM_SYSTEMS.has(str(g["sys"])):
		return str(ROM_SYSTEMS[str(g["sys"])]["name"])
	return str(TYPE_NAMES.get(str(g.get("type", "")), "SkyStation"))


func _grad(r: Rect2, c1: Color, c2: Color, horizontal: bool = true) -> void:
	var pts := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])
	var cs := PackedColorArray([c1, c2, c2, c1]) if horizontal else PackedColorArray([c1, c1, c2, c2])
	_cv.draw_polygon(pts, cs)


func _fit(s: String, fsize: int, width: float, bold: bool = false) -> String:
	var f := font_bold if bold else font
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= width:
		return s
	while s.length() > 1 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x > width:
		s = s.substr(0, s.length() - 1)
	return s.strip_edges() + "…"


func _store_cor(i: Dictionary) -> Color:
	return Color(str(LOJA_CORES.get(str(i.get("tipo", "jogo")), "2b6cb0")))


func _store_arte(i: Dictionary, r: Rect2, a: float, raio: int = 10) -> void:
	"""Capa do item; sem capa, um ladrilho com a cor do tipo e as iniciais."""
	var tex := _store_capa(i)
	if tex != null:
		_draw_cover(tex, r, a)
		return
	var col := _store_cor(i)
	var tipo := str(i.get("tipo", "jogo"))
	var rot := str(i.get("sistema_curto", ""))
	if rot == "":
		rot = str(i.get("autor", "")) if tipo == "pc" else str(LOJA_TIPOS.get(tipo, "SkyStore"))
	var ic: Texture2D = null
	var ip := str(i.get("icone", ""))
	if ip != "":
		if not store_tex.has(ip):
			store_tex[ip] = _load_tex(ip)
		ic = store_tex[ip]
	var gl := ""
	if ic == null:
		gl = {"emulador": "pad", "app": "apps", "pc": "monitor", "jogo": "pad", "tema": "palette"}.get(tipo, "apps")
	var sid := str(i.get("id_sistema", str(i.get("slug", "")).trim_prefix("sistema-")))
	if CAPAS_SISTEMA.has(sid):
		_capa_sistema(r, i, CAPAS_SISTEMA[sid], a, ic)   # 17/dez: emulador ganha uma "caixa" própria
		return
	_capa_gerada(r, str(i.get("nome", "?")), rot, col, a, ic, gl)


# 17/dez: capas desenhadas para os emuladores e apps do sistema (sem logotipos de marca): o console que o
# emulador abre em letras grandes, a cor da família e um desenho de fundo diferente para cada uma.
# [rótulo grande, cor, desenho, legenda]
const CAPAS_SISTEMA := {
	"rpcs3": ["PS3", "1d4ed8", "ondas", "PlayStation 3"], "pcsx2": ["PS2", "1e3a8a", "linhas", "PlayStation 2"],
	"shadps4": ["PS4", "0b5cd6", "circulos", "PlayStation 4"], "vita3k": ["VITA", "0e7490", "circulos", "PS Vita"],
	"cemu": ["Wii U", "0891b2", "pontos", "Nintendo Wii U"], "switch": ["Switch", "dc2626", "pontos", "Nintendo Switch"],
	"xemu": ["XBOX", "15803d", "grade", "Xbox original"], "xenia": ["360", "16a34a", "grade", "Xbox 360"],
	"xenia-edge": ["360", "65a30d", "grade", "Xbox 360 · Edge"], "nucleos": ["RETRO", "7c3aed", "pixels", "Consoles clássicos"],
	"moonlight": ["STREAM", "4f46e5", "ondas", "Jogos do seu PC"], "geforcenow": ["NUVEM", "65a30d", "circulos", "GeForce Now"],
	"xcloud": ["NUVEM", "16a34a", "circulos", "Xbox Cloud Gaming"], "youtube": ["VÍDEO", "dc2626", "linhas", "YouTube"],
	"lsfg": ["FPS+", "c026d3", "linhas", "Mais quadros"], "mangohud": ["HUD", "ca8a04", "grade", "Medidor de desempenho"],
}


func _capa_sistema(r: Rect2, i: Dictionary, def: Array, a: float, ic: Texture2D) -> void:
	var col := Color(str(def[1]))
	_rrect(r, Color(col.darkened(0.7), a), 10)
	_grad(r.grow(-1), Color(col.darkened(0.05), a), Color(col.darkened(0.78), a), false)
	# desenho de fundo, recortado dentro da caixa
	var c := r.get_center()
	var linha := Color(1, 1, 1, 0.09 * a)
	match str(def[2]):
		"ondas":
			for k in 7:
				var pts := PackedVector2Array()
				for q in 21:
					var x := r.position.x + r.size.x * q / 20.0
					pts.append(Vector2(x, r.position.y + r.size.y * (0.18 + k * 0.1) + sin(q * 0.55 + k) * r.size.y * 0.035))
				_cv.draw_polyline(pts, linha, 1.5, true)
		"linhas":
			var passo := r.size.x / 9.0
			for k in 20:
				var x0 := r.position.x - r.size.y * 0.5 + k * passo
				var p0 := Vector2(maxf(x0, r.position.x), r.position.y + maxf(0.0, r.position.x - x0))
				var p1 := Vector2(minf(x0 + r.size.y, r.end.x), r.end.y - maxf(0.0, x0 + r.size.y - r.end.x))
				if p0.x < p1.x:
					_cv.draw_line(p0, p1, linha, 1.5, true)
		"circulos":
			for k in range(1, 7):
				_cv.draw_arc(Vector2(r.end.x, r.position.y + r.size.y * 0.3), r.size.x * 0.22 * k, PI * 0.5, PI * 1.02,
					24, linha, 1.5, true)
		"pontos":
			var pg := r.size.x / 8.0
			for yy in int(r.size.y / pg):
				for xx in 8:
					_cv.draw_circle(r.position + Vector2(pg * (xx + 0.5), pg * (yy + 0.5)), pg * 0.08, linha)
		"grade":
			var gp := r.size.x / 6.0
			for xx in range(1, 6):
				_cv.draw_line(Vector2(r.position.x + gp * xx, r.position.y), Vector2(r.position.x + gp * xx, r.end.y), linha, 1.0)
			for yy in range(1, int(r.size.y / gp) + 1):
				_cv.draw_line(Vector2(r.position.x, r.position.y + gp * yy), Vector2(r.end.x, r.position.y + gp * yy), linha, 1.0)
		"pixels":
			var px := r.size.x / 10.0
			for yy in int(r.size.y / px):
				for xx in 10:
					if (xx * 7 + yy * 13) % 5 == 0:
						_cv.draw_rect(Rect2(r.position + Vector2(px * xx, px * yy), Vector2(px * 0.8, px * 0.8)), linha)
	_glow(Vector2(c.x, r.position.y + r.size.y * 0.42), r.size.x * 0.7, Color(col.lightened(0.35), 0.35 * a))
	# faixa de cima, como nas caixas de console
	var fh := clampf(r.size.y * 0.1, 10.0, 28.0)
	_rrect(Rect2(r.position, Vector2(r.size.x, fh)), Color(0, 0, 0, 0.5 * a), 10)
	var fs_r := int(clampf(fh * 0.5, 7.0, 14.0))
	_text("SKYSTATION · " + ("EMULADOR" if str(i.get("tipo", "")) == "emulador" else "APP"),
		Vector2(r.position.x, r.position.y + fh * 0.5 + fs_r * 0.38), fs_r, Color(WHITE, 0.8 * a), true, r.size.x,
		HORIZONTAL_ALIGNMENT_CENTER)
	# rótulo grande
	var rot := str(def[0])
	var fs := int(clampf(r.size.x * (0.34 if rot.length() <= 4 else 0.24), 12.0, 92.0))
	var ry := r.position.y + r.size.y * 0.46 + fs * 0.36
	_text(rot, Vector2(r.position.x + 2, ry + 3), fs, Color(0, 0, 0, 0.35 * a), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text(rot, Vector2(r.position.x, ry), fs, Color(WHITE, a), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var fs_l := int(clampf(r.size.x * 0.075, 8.0, 20.0))
	_text(_fit(str(def[3]).to_upper(), fs_l, r.size.x - 12.0, true), Vector2(r.position.x, ry + fs_l * 1.7), fs_l,
		Color(col.lightened(0.6), 0.9 * a), true, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# rodapé: o nome do programa (e o ícone dele, redondo, quando houver)
	var by := r.end.y - r.size.y * 0.13
	_cv.draw_rect(Rect2(r.position.x + 1, by, r.size.x - 2, r.end.y - by - 1), Color(0, 0, 0, 0.35 * a))
	var nome := str(i.get("nome", ""))
	var fs_n := int(clampf(r.size.x * 0.085, 8.0, 20.0))
	var bx := r.position.x
	if ic != null:
		var lado := (r.end.y - by) * 0.7
		_tex_redonda(ic, Vector2(r.position.x + 8.0 + lado / 2.0, by + (r.end.y - by) / 2.0), lado / 2.0, a)
		bx += lado + 8.0
	_text(_fit(nome, fs_n, r.end.x - bx - 10.0, true), Vector2(bx, by + (r.end.y - by) * 0.5 + fs_n * 0.36), fs_n,
		Color(WHITE, 0.92 * a), true, r.end.x - bx, HORIZONTAL_ALIGNMENT_CENTER)


# 17/dez: ícone redondo (Apps e loja): a textura recortada num círculo, com aro fino
# uv_c: centro do recorte na imagem (0 a 1); uv_r: raio do recorte em fração do lado menor da imagem.
func _tex_redonda(tex: Texture2D, c: Vector2, raio: float, a: float, aro: Color = Color(1, 1, 1, 0.22),
		uv_c: Vector2 = Vector2(0.5, 0.5), uv_r: float = 0.5) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var n := 48
	var ts := tex.get_size()
	var cpx := ts * uv_c
	var rpx := minf(ts.x, ts.y) * uv_r
	for q in n:
		var ang := TAU * q / n
		var d := Vector2(cos(ang), sin(ang))
		pts.append(c + d * raio)
		var uv := (cpx + d * rpx) / ts
		uvs.append(Vector2(clampf(uv.x, 0.0, 1.0), clampf(uv.y, 0.0, 1.0)))
	_cv.draw_colored_polygon(pts, Color(1, 1, 1, a), uvs, tex)
	_cv.draw_arc(c, raio, 0, TAU, n, Color(aro, aro.a * a), 1.5, true)


# 17/dez: os apps viram ícones redondos, todos no mesmo padrão (como o círculo da Steam): o desenho do meio
# da capa recortado num círculo, sobre uma placa da cor do app, com o nome embaixo.
func _icone_app(tex: Texture2D, r: Rect2, a: float, col: Color, glyph: String = "") -> void:
	if col.a == 0.0:
		col = accent
	_rrect(r, Color(col.darkened(0.72), 0.92 * a), 12)
	_grad(r.grow(-1), Color(col.darkened(0.35), 0.55 * a), Color(0, 0, 0, 0.0), false)
	var raio := minf(r.size.x * 0.4, r.size.y * 0.4)
	var c := r.get_center()
	_glow(c, raio * 2.1, Color(col.lightened(0.25), 0.45 * a))
	_cv.draw_circle(c + Vector2(0, raio * 0.08), raio * 1.04, Color(0, 0, 0, 0.45 * a))
	if tex != null:
		_tex_redonda(tex, c, raio, a, Color(1, 1, 1, 0.35), Vector2(0.5, 0.42), 0.34)
		return
	# sem capa (o grupo Nuvem): círculo com degradê da cor e o ícone no meio
	var pts := PackedVector2Array()
	var cs := PackedColorArray()
	for q in 48:
		var ang := TAU * q / 48.0
		var d := Vector2(cos(ang), sin(ang))
		pts.append(c + d * raio)
		cs.append(Color(col.lightened(0.25).lerp(col.darkened(0.45), (d.y + 1.0) * 0.5), a))
	_cv.draw_polygon(pts, cs)
	_cv.draw_arc(c, raio, 0, TAU, 48, Color(1, 1, 1, 0.35 * a), 1.5, true)
	if glyph != "":
		_icon(glyph, c, raio * 1.0, Color(WHITE, a))


func _store_chip(txt: String, pos: Vector2, col: Color, a: float, cheio: bool = true) -> float:
	var tw := font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
	_rrect(Rect2(pos, Vector2(tw, 26)), Color(col, (0.9 if cheio else 0.0) * a), 13,
		Color(col.lightened(0.3), (0.0 if cheio else 0.8) * a), 0 if cheio else 1)
	_text(txt, pos + Vector2(11, 18), 13, Color(WHITE, a), true)
	return tw + 8.0


func _store_dicas(dicas: Array, xr: float, y: float, a: float) -> void:
	var x := xr
	for k in range(dicas.size() - 1, -1, -1):
		var label: String = dicas[k][1]
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		x -= lw
		_text(label, Vector2(x, y), 15, Color(MUTED, a))
		var g: String = dicas[k][0]
		var gw := maxf(22.0, font_bold.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 14.0)
		x -= gw + 8.0
		_rrect(Rect2(x, y - 16, gw, 22), Color(WHITE, 0.16 * a), 11)
		_text(g, Vector2(x, y - 1), 12, Color(WHITE, 0.9 * a), true, gw, HORIZONTAL_ALIGNMENT_CENTER)
		x -= 26.0


func _draw_store(w: float, h: float, ua: float) -> void:
	var e := store_t * store_t * (3.0 - 2.0 * store_t)
	var a := e * ua
	var oy := (1.0 - e) * 36.0   # a loja "sobe" ao abrir
	_cv.draw_rect(Rect2(0, 0, w, h), Color(Color("060a14"), e))
	var foco := _store_foco()
	var tex := _store_capa(foco)
	if tex != null:   # a arte do item em foco tinge o fundo inteiro, bem apagada
		_draw_cover(tex, Rect2(0, 0, w, h), 0.16 * a)
		_grad(Rect2(0, 0, w, h), Color(Color("060a14"), 0.3 * e), Color(Color("060a14"), 0.95 * e), false)
	elif not foco.is_empty():
		_glow(Vector2(w * 0.7, h * 0.2), h * 0.9, Color(_store_cor(foco), 0.18 * a))
	# topo: marca e abas
	_icon("store", Vector2(66, 48 + oy), 26.0, Color(accent, a))
	_text("Sky", Vector2(88, 57 + oy), 24, Color(WHITE, a), true)
	_text("Store", Vector2(88 + font_bold.get_string_size("Sky", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x, 57 + oy), 24,
		Color(accent, a), true)
	var larg := 0.0
	for nome in LOJA_ABAS:
		larg += font_bold.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 44.0 + 26.0
	var x := (w - larg) / 2.0
	var tem_atualizacao := false
	for i in loja.get("itens", []):
		tem_atualizacao = tem_atualizacao or bool(i.get("atualizar", false))
	_store_dicas([["L1", ""]], x - 4, 55 + oy, a * (0.0 if store_det != "" else 1.0))
	for k in LOJA_ABAS.size():
		var nome: String = LOJA_ABAS[k]
		var tw := font_bold.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var on := k == store_tab
		# 17/dez: cada seção com seu ícone e a escolhida numa pílula (antes era só o texto sublinhado)
		var pw := tw + 26.0 + 28.0
		if on:
			_rrect(Rect2(x + 8, 34 + oy, pw, 34), Color(accent, 0.22 * a), 17, Color(accent, 0.75 * a), 1)
		var ic_cor := Color(accent.lightened(0.25) if on else MUTED, a * (1.0 if on else 0.7))
		_icon(LOJA_ICONES[k] if k < LOJA_ICONES.size() else "store", Vector2(x + 30, 51 + oy), 18.0, ic_cor)
		_text(nome, Vector2(x + 46, 57 + oy), 18, Color(WHITE if on else MUTED, a * (1.0 if on else 0.75)), on)
		if k == 3 and tem_atualizacao:
			_cv.draw_circle(Vector2(x + 46 + tw + 7, 40 + oy), 4.0, Color(accent, a))
		x += tw + 44.0 + 26.0
	_store_dicas([["R1", ""]], x + 34, 55 + oy, a * (0.0 if store_det != "" else 1.0))
	var online := bool(loja.get("ok", false))
	var st := "SkyNetwork" if online else ("conectando…" if loja.is_empty() else "sem conexão")
	var sw := font.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	_cv.draw_circle(Vector2(w - 70 - sw, 50 + oy), 4.0, Color(Color("48d597") if online else DIM, a))
	_text(st, Vector2(w - 60 - sw, 55 + oy), 14, Color(MUTED, a))
	# conteúdo: vitrine e página do item se cruzam
	var dt := store_det_t * store_det_t * (3.0 - 2.0 * store_det_t)
	if dt < 1.0:
		var va := a * (1.0 - dt)
		if loja.get("itens", []).is_empty():
			var msg := "Abrindo a SkyStore…" if loja.is_empty() else (str(loja.get("erro", "")) if not loja.get("ok", true)
				else "Ainda não há nada publicado na SkyStore.")
			_text(msg, Vector2(0, h * 0.48 + oy), 20, Color(MUTED, va), false, w, HORIZONTAL_ALIGNMENT_CENTER)
		elif store_tab == 0:
			_draw_store_destaques(w, h, va, oy)
		else:
			_draw_store_grade(w, h, va, oy)
	if dt > 0.0 and store_det_ult != "":
		_draw_store_item(w, h, a * dt, oy + (1.0 - dt) * 28.0)
	# rodapé
	var dicas := [["A", "Escolher"], ["B", "Voltar"]] if store_det != "" else \
		[["L1", "R1"], ["A", "Ver"], ["B", "Fechar a loja"]]
	if store_det == "":
		dicas[0] = ["L1/R1", "Seções"]
	_store_dicas(dicas, w - 60.0, h - 34.0, a)


func _store_card(i: Dictionary, r: Rect2, sel: bool, a: float) -> void:
	if sel:
		r = r.grow(r.size.x * 0.05)
		_glow(r.get_center(), r.size.y * 0.8, Color(_store_cor(i).lightened(0.3), 0.35 * a))
	_rrect(Rect2(r.position + Vector2(0, 6), r.size), Color(0, 0, 0, 0.4 * a), 12)
	_store_arte(i, r, a)
	_rrect(r, Color(0, 0, 0, 0), 10, Color(accent if sel else Color(1, 1, 1, 0.12), (1.0 if sel else 1.0) * a), 3 if sel else 1)
	var selo := _store_selo(i)
	_text(_fit(str(i.get("nome", "")), 15, r.size.x, true), Vector2(r.position.x, r.end.y + 24), 15,
		Color(WHITE if sel else MUTED, a), true)
	var sc: Color = accent if bool(selo[1]) else (Color("48d597") if selo[0] == "Instalado" else DIM)
	_text(str(selo[0]), Vector2(r.position.x, r.end.y + 44), 13, Color(sc, a))


func _draw_store_destaques(w: float, h: float, a: float, oy: float) -> void:
	var dest := _store_destaques()
	var lista := _store_lista(0)
	var hero := Rect2(64, 100 + oy, w - 128, h * 0.43)
	if not dest.is_empty():
		var it: Dictionary = dest[store_hero % dest.size()]
		var on := store_row == 0
		var col := _store_cor(it)
		_rrect(Rect2(hero.position + Vector2(0, 10), hero.size), Color(0, 0, 0, 0.45 * a), 14)
		_rrect(hero, Color(col.darkened(0.6), a), 12)
		var tex := _store_capa(it)
		if tex != null:
			_draw_cover(tex, hero, 0.55 * a)   # arte cobrindo o banner
		_grad(hero.grow(-1), Color(Color("05070c"), 0.96 * a), Color(Color("05070c"), 0.05 * a))
		_grad(Rect2(hero.position.x, hero.end.y - hero.size.y * 0.35, hero.size.x, hero.size.y * 0.35),
			Color(0, 0, 0, 0), Color(0, 0, 0, 0.5 * a), false)
		# a capa nítida à direita, como a caixa do jogo
		var ch := hero.size.y - 56.0
		var cr := Rect2(hero.end.x - ch * 0.75 - 40.0, hero.position.y + 28.0, ch * 0.75, ch)
		_rrect(Rect2(cr.position + Vector2(0, 8), cr.size), Color(0, 0, 0, 0.5 * a), 12)
		_store_arte(it, cr, a)
		_rrect(cr, Color(0, 0, 0, 0), 10, Color(1, 1, 1, 0.25 * a), 1)
		var tx := hero.position.x + 44.0
		var tw := cr.position.x - tx - 40.0
		var cx := tx
		cx += _store_chip(str(LOJA_TIPOS.get(str(it.get("tipo", "jogo")), "Item")).to_upper(), Vector2(cx, hero.position.y + 36), col, a)
		if bool(it.get("oficial", false)):
			cx += _store_chip("★ OFICIAL", Vector2(cx, hero.position.y + 36), accent.darkened(0.35), a)
		if bool(it.get("atualizar", false)):
			_store_chip("ATUALIZAÇÃO", Vector2(cx, hero.position.y + 36), Color("b7791f"), a)
		var fs := 46 if hero.size.y > 280 else 36
		_cv.draw_multiline_string(font_bold, Vector2(tx, hero.position.y + 76 + fs), str(it.get("nome", "")),
			HORIZONTAL_ALIGNMENT_LEFT, tw, fs, 2, Color(WHITE, a))
		var ty := hero.position.y + 108 + fs * (2.2 if font_bold.get_string_size(str(it.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > tw else 1.15)
		_cv.draw_multiline_string(font, Vector2(tx, ty), str(it.get("resumo", "")), HORIZONTAL_ALIGNMENT_LEFT, tw, 18, 2,
			Color(WHITE, 0.82 * a))
		# botão principal
		var bts := _store_botoes(it)
		var rot := str(bts[0][0]) if not bts.is_empty() else ""
		var bw := font_bold.get_string_size(rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 56.0
		var br := Rect2(tx, hero.end.y - 76, bw, 48)
		_rrect(br, Color(WHITE, a) if on else Color(1, 1, 1, 0.16 * a), 24)
		_text(rot, br.position + Vector2(0, 31), 17, Color(Color("0a0f1c") if on else WHITE, a), true, bw,
			HORIZONTAL_ALIGNMENT_CENTER)
		# bolinhas do carrossel
		if dest.size() > 1:
			var dx := hero.get_center().x - dest.size() * 9.0
			for k in dest.size():
				var ativo := k == store_hero % dest.size()
				_rrect(Rect2(dx + k * 18.0, hero.end.y - 22, 20.0 if ativo else 8.0, 6), Color(WHITE, (0.95 if ativo else 0.35) * a), 3)
				if ativo:
					dx += 12.0
		if on:
			_rrect(hero.grow(4), Color(0, 0, 0, 0), 16, Color(accent, 0.9 * a), 2)
			if dest.size() > 1:
				_text("‹", Vector2(hero.position.x - 40, hero.get_center().y + 14), 40, Color(WHITE, 0.6 * a), true)
				_text("›", Vector2(hero.end.x + 18, hero.get_center().y + 14), 40, Color(WHITE, 0.6 * a), true)
	# fileira: tudo na loja
	var ry := hero.end.y + 46.0
	_text("Tudo na SkyStore", Vector2(64, ry), 20, Color(WHITE, a), true)
	_text("%d itens" % lista.size(), Vector2(64, ry), 15, Color(DIM, a), false, w - 128, HORIZONTAL_ALIGNMENT_RIGHT)
	var ch2 := clampf(h - ry - 120.0, 110.0, 230.0)
	var cw := ch2 * 0.75
	var gap := 26.0
	var visiveis := (w - 128.0) / (cw + gap)
	var desloc := maxf(0.0, store_scroll - visiveis + 2.0) if store_row == 1 else 0.0
	for k in lista.size():
		var cx2 := 64.0 + (k - desloc) * (cw + gap)
		if cx2 > w or cx2 + cw < 0:
			continue
		_store_card(lista[k], Rect2(cx2, ry + 20, cw, ch2), store_row == 1 and k == store_sel, a)


func _draw_store_grade(w: float, h: float, a: float, oy: float) -> void:
	var lista := _store_lista(store_tab)
	if lista.is_empty():
		var msg: String = ["", "Nenhum jogo publicado ainda.", "Nenhum app publicado ainda.",
			"Os emuladores aparecem depois da próxima atualização do SkyStation.",
			str(loja.get("aviso_pc", "Instale o Heroic (aba Apps) e entre na Epic e na GOG para ver sua biblioteca aqui.")),
			"Nada da SkyStore instalado ainda. Baixe em Destaques, Jogos ou Apps."][store_tab]
		_text(msg, Vector2(0, h * 0.48 + oy), 19, Color(MUTED, a), false, w, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var cols := 6
	var gap := 30.0
	var cw := (w - 128.0 - gap * (cols - 1)) / cols
	var ch := cw * 4.0 / 3.0
	var rh := ch + 74.0
	var top := 112.0 + oy
	var util := h - 80.0 - top
	var linha := floorf(store_scroll / cols)
	var off := maxf(0.0, (linha + 1.0) * rh - util)
	for k in lista.size():
		var r := Rect2(64.0 + (k % cols) * (cw + gap), top + (k / cols) * rh - off, cw, ch)
		if r.end.y < top - 10 or r.position.y > h - 70:
			continue
		_store_card(lista[k], r, k == store_sel, a)


func _draw_store_item(w: float, h: float, a: float, oy: float) -> void:
	var i := _loja_item(store_det_ult)
	if i.is_empty():
		return
	var ch := minf(h * 0.58, (w * 0.3) / 0.75)
	var cr := Rect2(96, 112 + oy, ch * 0.75, ch)
	sel_rect = cr   # se o jogo for aberto daqui, a transição sai desta capa
	_glow(cr.get_center(), ch * 0.85, Color(_store_cor(i).lightened(0.2), 0.3 * a))
	_rrect(Rect2(cr.position + Vector2(0, 10), cr.size), Color(0, 0, 0, 0.5 * a), 14)
	_store_arte(i, cr, a, 12)
	_rrect(cr, Color(0, 0, 0, 0), 12, Color(1, 1, 1, 0.22 * a), 1)
	var x := cr.end.x + 56.0
	var tw := w - x - 96.0
	var y := cr.position.y + 4.0
	var cx := x
	cx += _store_chip(str(LOJA_TIPOS.get(str(i.get("tipo", "jogo")), "Item")).to_upper(), Vector2(cx, y), _store_cor(i), a)
	if bool(i.get("oficial", false)):
		cx += _store_chip("★ OFICIAL", Vector2(cx, y), accent.darkened(0.35), a)
	var selo := _store_selo(i)
	if selo[0] == "Instalado" or bool(selo[1]):
		_store_chip(str(selo[0]).to_upper(), Vector2(cx, y), Color("48d597") if selo[0] == "Instalado" else Color("b7791f"), a, false)
	y += 26.0 + 50.0
	_cv.draw_multiline_string(font_bold, Vector2(x, y), str(i.get("nome", "")), HORIZONTAL_ALIGNMENT_LEFT, tw, 44, 2, Color(WHITE, a))
	y += 34.0
	var info := ["por " + str(i.get("autor", "SkyStation"))]
	var v := _loja_versao(i)
	if v != "":
		info.append("versão " + v)
	if _store_tamanho(i) > 0:
		info.append(_fmt_mb(_store_tamanho(i)))
	if int(i.get("downloads", 0)) > 0:
		info.append("%d downloads" % int(i.get("downloads", 0)))
	_text("  ·  ".join(info), Vector2(x, y), 16, Color(MUTED, a), false, tw)
	y += 30.0
	# botões (ou o download em andamento)
	var baixando := store_job == store_det_ult and busy_msg != "" and job_tool == "sky-store"
	if baixando:
		var br := Rect2(x, y, minf(tw, 520.0), 10)
		_rrect(br, Color(1, 1, 1, 0.12 * a), 5)
		var p := job_p if job_p >= 0.0 else fmod(t * 0.6, 1.0)
		var fill := Rect2(br.position, Vector2(br.size.x * p, br.size.y)) if job_p >= 0.0 else \
			Rect2(br.position.x + br.size.x * p * 0.75, br.position.y, br.size.x * 0.25, br.size.y)
		_rrect(fill, Color(accent, a), 5)
		_text(busy_msg, Vector2(x, y + 38), 16, Color(WHITE, a), false, tw)
		y += 82.0
	else:
		var bts := _store_botoes(i)
		var bx := x
		for k in bts.size():
			var rot := str(bts[k][0])
			var on := k == store_btn and store_det != ""
			var bw := font_bold.get_string_size(rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 56.0
			var br := Rect2(bx, y, bw, 50)
			var perigo := rot.begins_with("Confirmar")
			var fundo: Color = Color(Color("e05260") if perigo else WHITE, a) if on else Color(1, 1, 1, 0.12 * a)
			_rrect(br, fundo, 25)
			_text(rot, br.position + Vector2(0, 32), 17, Color(Color("0a0f1c") if on and not perigo else WHITE, a), true, bw,
				HORIZONTAL_ALIGNMENT_CENTER)
			bx += bw + 14.0
		y += 82.0
	var desc := str(i.get("descricao", ""))
	if desc == "":
		desc = str(i.get("resumo", ""))
	var limite := cr.end.y - y
	var notas := ""
	if typeof(i.get("versao")) == TYPE_DICTIONARY:
		notas = str(i["versao"].get("notas", "")).strip_edges()
	var linhas := maxi(2, int((limite - (90.0 if notas != "" else 0.0)) / 25.0))
	_cv.draw_multiline_string(font, Vector2(x, y), desc, HORIZONTAL_ALIGNMENT_LEFT, tw, 17, linhas, Color(WHITE, 0.85 * a))
	if notas != "":
		var ny := y + minf(linhas, ceilf(font.get_multiline_string_size(desc, HORIZONTAL_ALIGNMENT_LEFT, tw, 17).y / 24.0)) * 24.0 + 30.0
		if ny < h - 120:
			_text("Novidades da versão " + v, Vector2(x, ny), 16, Color(accent, a), true)
			_cv.draw_multiline_string(font, Vector2(x, ny + 26), notas, HORIZONTAL_ALIGNMENT_LEFT, tw, 15,
				maxi(1, int((h - 100 - ny) / 22.0)), Color(MUTED, a))


# ---------------------------------------------------------------- transição abrir/fechar jogo

func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)   # sai rápido e assenta devagar (como os menus de console)


func _rlerp(a: Rect2, b: Rect2, k: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, k), a.size.lerp(b.size, k))


func _splash_rect(w: float, h: float) -> Rect2:
	var ch := h * 0.44
	var cw := ch * 0.75
	return Rect2(w / 2.0 - cw / 2.0, h * 0.40 - ch / 2.0, cw, ch)


func _draw_transicao(w: float, h: float) -> void:
	if tr_kind == "intro":
		if intro_jogo_t >= 0.3:   # o fundo da intro já cobre tudo: a abertura fica pronta por trás
			_draw_splash(w, h, 1.0, 1.0)
		marca.desenhar(w, h, intro_jogo_t)
	elif tr_kind == "abrir":
		var e := _ease(tr_t / TR_ABRIR)
		_draw_splash(w, h, e, e, _rlerp(tr_from, _splash_rect(w, h), e) if tr_from.has_area() else Rect2())
	elif tr_kind == "fechar":
		var e := _ease(tr_t / TR_FECHAR)
		var alvo := sel_rect if sel_rect.has_area() else _splash_rect(w, h)
		_draw_splash(w, h, 1.0 - e, 1.0 - e * 0.85, _rlerp(_splash_rect(w, h), alvo, e))


# Tela de abertura do jogo: fundo escuro com a arte do jogo, capa grande no centro, nome e um anel girando.
# fundo_a: quanto da tela já escureceu; capa_a: opacidade da capa; r: onde a capa está (vazio = centro).
func _draw_splash(w: float, h: float, fundo_a: float, capa_a: float, r: Rect2 = Rect2()) -> void:
	var g := tr_g
	var escuro := Color("05070c")
	_cv.draw_rect(Rect2(0, 0, w, h), Color(escuro, fundo_a))
	if tr_art != null and fundo_a > 0.01:
		_draw_cover(tr_art, Rect2(0, 0, w, h), 0.35 * fundo_a)
		_cv.draw_texture_rect(shade_v, Rect2(0, 0, w, h), false, Color(1, 1, 1, fundo_a))
	if g.is_empty():
		return
	if not r.has_area():
		r = _splash_rect(w, h)
	var col: Color = g.get("color", accent)
	if col.a == 0.0:
		col = accent
	var respira := 0.9 + 0.1 * sin(t * 2.2)
	_glow(r.get_center(), r.size.y * 0.95, Color(col.lightened(0.2), 0.55 * capa_a * respira))
	_rrect(r.grow(3), Color(0, 0, 0, 0.55 * capa_a), 14)
	var cover = g.get("cover")
	if cover is Texture2D:
		_draw_cover(cover, r, capa_a)
	else:
		_rrect(r, Color(col.darkened(0.45), capa_a), 12, Color(col.lightened(0.2), 0.8 * capa_a), 2)
		var ini := ""
		for word in str(g.get("title", "")).split(" ", false).slice(0, 2):
			ini += word.substr(0, 1).to_upper()
		var fs := int(r.size.y * 0.3)
		_text(ini, Vector2(r.position.x, r.get_center().y + fs * 0.35), fs, Color(col.lightened(0.45), capa_a), true,
			r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_rrect(r, Color(0, 0, 0, 0), 12, Color(1, 1, 1, 0.3 * capa_a), 2)
	# nome e anel de carregamento só quando a capa já está no centro
	var na := clampf((fundo_a - 0.6) / 0.4, 0.0, 1.0) * capa_a
	if na <= 0.01:
		return
	var base_y := h * 0.40 + h * 0.22 + 52.0
	_text_shadow(str(g.get("title", "")), Vector2(0, base_y), 30, Color(WHITE, na), true, w, HORIZONTAL_ALIGNMENT_CENTER)
	if running_pid != -1:
		# 15/dez: no lugar do anel de pontos, o símbolo da marca "carregando" (metades respiram, luz na diagonal)
		marca.carregando(Vector2(w / 2.0, base_y + 46.0), 56.0, t - launch_t, na)
		if not abrindo.is_empty():
			_draw_abrindo(w, base_y + 86.0, na)


# 13.16: etapa + barra embaixo do nome do jogo (com % quando o sky-emu sabe; senão um brilho que corre).
func _draw_abrindo(w: float, y: float, a: float) -> void:
	var etapa := str(abrindo.get("etapa", ""))
	var pct := float(abrindo.get("pct", -1.0))
	var dica := str(abrindo.get("dica", ""))
	_text(etapa + ("  %d%%" % int(pct * 100.0) if pct >= 0.0 else "…"), Vector2(0, y), 18, Color(WHITE, 0.92 * a), false,
		w, HORIZONTAL_ALIGNMENT_CENTER)
	var bw := minf(520.0, w * 0.5)
	var x0 := (w - bw) / 2.0
	var by := y + 18.0
	_rrect(Rect2(x0, by, bw, 6), Color(1, 1, 1, 0.16 * a), 3)
	if pct >= 0.0:
		_rrect(Rect2(x0, by, maxf(6.0, bw * clampf(pct, 0.0, 1.0)), 6), Color(accent, a), 3)
	else:
		var px := x0 + fposmod(t * 0.35, 1.0) * (bw - 90.0)
		_rrect(Rect2(px, by, 90, 6), Color(accent, 0.9 * a), 3)
	if dica != "":
		_text(dica, Vector2(0, by + 36.0), 15, Color(1, 1, 1, 0.6 * a), false, w, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- instalar jogos compactados (13.1)

func _check_install() -> void:
	# Procura .zip/.7z/.rar nas pastas de jogos; se achar, instala em segundo plano e abre a tela.
	if inst_pid != -1 or running_pid != -1 or not FileAccess.file_exists(SKY_BIN + "/sky-instalar"):
		return
	var r := _sky_json("sky-instalar", ["procurar"])
	var pend: Array = r.get("pendentes", [])
	if pend.is_empty():
		return
	inst_pid = OS.create_process(SKY_BIN + "/sky-instalar", PackedStringArray(["rodar"]))
	if inst_pid <= 0:
		inst_pid = -1
		_toast("Não consegui começar a instalação", 3.0, "download")
		return
	inst = {"ativo": true, "total": pend.size(), "feitos": 0, "fila": [],
		"atual": {"nome": str(pend[0].get("nome", "")), "sistema_nome": "", "pct": 0.0, "etapa": "Preparando"}}
	inst_shown = 0.0
	inst_open = true
	inst_poll_at = t + 0.6
	_play("chime")


func _tick_install(delta: float) -> void:
	if inst_pid == -1:
		if t >= inst_scan_at:
			inst_scan_at = t + 120.0
			_check_install()
		return
	var alvo := float(inst.get("atual", {}).get("pct", 0.0)) if typeof(inst.get("atual")) == TYPE_DICTIONARY else 1.0
	inst_shown = move_toward(inst_shown, alvo, delta * 0.8)
	if t < inst_poll_at:
		return
	inst_poll_at = t + 0.4
	var txt := _read_text(run_dir + "/instalando.json", "")
	var d = JSON.parse_string(txt) if txt.begins_with("{") else null
	if typeof(d) == TYPE_DICTIONARY:
		var antes := str(inst.get("atual", {}).get("nome", "")) if typeof(inst.get("atual")) == TYPE_DICTIONARY else ""
		inst = d
		var agora := str(inst.get("atual", {}).get("nome", "")) if typeof(inst.get("atual")) == TYPE_DICTIONARY else ""
		if agora != antes:
			inst_shown = 0.0   # jogo novo: a barra começa do zero
	var acabou := typeof(d) == TYPE_DICTIONARY and not bool(d.get("ativo", true))
	if acabou or not OS.is_process_running(inst_pid):
		inst_pid = -1
		inst_open = false
		inst_scan_at = t + 120.0
		var feitos := int(inst.get("feitos", 0))
		var erros: Array = inst.get("erros", [])
		if erros.is_empty():
			_toast("%d jogo(s) instalado(s)" % feitos if feitos != 1 else "Jogo instalado", 3.5, "download")
			_play_file("salvo")
		else:
			var e0: Dictionary = erros[0]
			_toast("%d instalado(s), %d com problema: %s — %s" % [feitos, erros.size(), str(e0.get("nome", "")),
				str(e0.get("erro", ""))], 6.0, "download")
			_play_file("alerta")
		reload_at = t + 0.5
		covers_at = t + 3.0


func _inst_info() -> Array:
	# [nome do jogo, sistema, etapa, n (este é o n-ésimo), total]
	var a = inst.get("atual")
	var nome := ""
	var sist := ""
	var etapa := "Preparando"
	if typeof(a) == TYPE_DICTIONARY:
		nome = str(a.get("nome", ""))
		sist = str(a.get("sistema_nome", ""))
		etapa = str(a.get("etapa", "Instalando"))
	var total := maxi(1, int(inst.get("total", 1)))
	var n := mini(total, int(inst.get("feitos", 0)) + inst.get("erros", []).size() + 1)
	return [nome, sist, etapa, n, total]


func _draw_install(w: float, h: float) -> void:
	# Tela cheia, como a instalação do PlayStation: fundo escurecido, nome do jogo, barra fina no centro.
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.78))
	var info := _inst_info()
	var c := Vector2(w / 2.0, h / 2.0)
	var bw := w * 0.46
	var x0 := c.x - bw / 2.0
	_icon("download", Vector2(c.x, c.y - 150), 44.0, Color(accent, 0.9))
	_text(str(info[2]), Vector2(0, c.y - 100), 18, MUTED, false, w, HORIZONTAL_ALIGNMENT_CENTER)
	_text(str(info[0]), Vector2(0, c.y - 56), 34, WHITE, true, w, HORIZONTAL_ALIGNMENT_CENTER)
	if str(info[1]) != "":
		_text(str(info[1]), Vector2(0, c.y - 24), 18, Color(accent, 0.9), false, w, HORIZONTAL_ALIGNMENT_CENTER)
	# barra
	var by := c.y + 18.0
	_rrect(Rect2(x0, by, bw, 8), Color(WHITE, 0.14), 4)
	var fill := clampf(inst_shown, 0.0, 1.0)
	if fill > 0.002:
		_rrect(Rect2(x0, by, bw * fill, 8), accent, 4)
		_cv.draw_circle(Vector2(x0 + bw * fill, by + 4), 9.0 + sin(t * 5.0) * 1.5, Color(accent, 0.25))
	elif str(info[2]) == "Preparando":
		var px := x0 + fposmod(t * 0.35, 1.0) * (bw - 80.0)   # ainda medindo o compactado: brilho que corre
		_rrect(Rect2(px, by, 80, 8), Color(accent, 0.6), 4)
	_text("%d%%" % int(round(fill * 100.0)), Vector2(x0, by + 42), 18, WHITE, false, 120)
	if int(info[4]) > 1:
		_text("%d de %d" % [int(info[3]), int(info[4])], Vector2(x0 + bw - 200, by + 42), 18, MUTED, false, 200,
			HORIZONTAL_ALIGNMENT_RIGHT)
	var fila: Array = inst.get("fila", [])
	if not fila.is_empty():
		var prox := "A seguir: " + str(fila[0]) + ("  (+%d)" % (fila.size() - 1) if fila.size() > 1 else "")
		_text(prox, Vector2(0, by + 92), 16, DIM, false, w, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Não desligue o console. O compactado é apagado no fim.", Vector2(0, h - 96), 15, DIM, false, w,
		HORIZONTAL_ALIGNMENT_CENTER)
	_text("○  Continuar em segundo plano", Vector2(0, h - 58), 16, MUTED, false, w, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_install_pill(w: float, h: float) -> void:
	# em segundo plano: um aviso pequeno no canto, com a barra
	var info := _inst_info()
	var r := Rect2(w - 380.0, h - 92.0, 340.0, 56.0)
	_rrect(r, Color(0, 0, 0, 0.62), 18, Color(accent, 0.45), 1)
	_icon("download", Vector2(r.position.x + 28, r.position.y + 28), 22.0, accent)
	var nome := str(info[0])
	if nome.length() > 26:
		nome = nome.left(25) + "…"
	_text("Instalando %s" % nome, Vector2(r.position.x + 52, r.position.y + 24), 15, WHITE, false, 270)
	_rrect(Rect2(r.position.x + 52, r.position.y + 36, 220, 5), Color(WHITE, 0.15), 2)
	_rrect(Rect2(r.position.x + 52, r.position.y + 36, 220 * clampf(inst_shown, 0.0, 1.0), 5), accent, 2)
	_text("%d%%" % int(round(inst_shown * 100.0)), Vector2(r.position.x + 280, r.position.y + 43), 13, MUTED, false, 50)


# ---------------------------------------------------------------- ícones vetoriais (originais)

func _avatar_tex(id: String) -> Texture2D:
	# ícones de perfil da SkyNetwork: PNG em /opt/skystation/avatares (gerados por tools/avatares.py)
	if not avatar_cache.has(id):
		var tex: Texture2D = null
		var path := "/opt/skystation/avatares/%s.png" % id
		if id.is_valid_identifier() and FileAccess.file_exists(path):
			var img := Image.load_from_file(path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
		avatar_cache[id] = tex
	return avatar_cache[id]


func _icon(kind: String, c: Vector2, s: float, col: Color) -> void:
	if kind.begins_with("avatar:"):
		var tex := _avatar_tex(kind.substr(7))
		if tex != null:
			var lado := s * 1.05
			_cv.draw_texture_rect(tex, Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, Color(1, 1, 1, col.a))
			return
		kind = "friends"
	var lw: float = max(2.0, s * 0.07)
	match kind:
		"gear":
			for i in 8:
				var ang := i * TAU / 8.0
				var dir := Vector2(cos(ang), sin(ang))
				var p1 := c + dir * s * 0.30
				var p2 := c + dir * s * 0.46
				_cv.draw_line(p1, p2, col, s * 0.16, true)
			_cv.draw_circle(c, s * 0.34, col, true, -1.0, true)
			_cv.draw_circle(c, s * 0.15, Color(palette[1], 1.0) if not palette.is_empty() else Color.BLACK, true, -1.0, true)
		"pad":
			# 11/dez: só contorno + botões na cor do ícone (antes os "furos" eram pintados com a cor do fundo
			# e apareciam como bolinhas quando o ícone ficava transparente)
			var corpo := Geometry2D.merge_polygons(_poli_rrect(Rect2(c.x - s * 0.44, c.y - s * 0.24, s * 0.88, s * 0.32), s * 0.14),
				_poli_circ(c + Vector2(-s * 0.28, s * 0.10), s * 0.17, 20))
			corpo = Geometry2D.merge_polygons(corpo[0], _poli_circ(c + Vector2(s * 0.28, s * 0.10), s * 0.17, 20))
			var borda: PackedVector2Array = corpo[0]
			borda.append(borda[0])
			_cv.draw_polyline(borda, col, lw, true)
			var dx := c + Vector2(-s * 0.24, -s * 0.07)
			_cv.draw_rect(Rect2(dx.x - s * 0.09, dx.y - s * 0.028, s * 0.18, s * 0.056), col)
			_cv.draw_rect(Rect2(dx.x - s * 0.028, dx.y - s * 0.09, s * 0.056, s * 0.062), col)
			_cv.draw_rect(Rect2(dx.x - s * 0.028, dx.y + s * 0.028, s * 0.056, s * 0.062), col)
			var bx := c + Vector2(s * 0.24, -s * 0.07)
			for o in [Vector2(0, -0.075), Vector2(0.075, 0), Vector2(-0.075, 0), Vector2(0, 0.075)]:
				_cv.draw_circle(bx + o * s, s * 0.036, col, true, -1.0, true)
		"disc", "disc1", "disc2", "disc3", "discP", "discG", "discW", "discX", "disc4", "discU", "discXB", "discD", "discS":
			_cv.draw_arc(c, s * 0.42, 0, TAU, 64, col, lw, true)
			_cv.draw_arc(c, s * 0.30, -0.6, 0.9, 24, Color(col, col.a * 0.45), lw * 0.6, true)
			_cv.draw_circle(c, s * 0.10, col, false, lw * 0.8, true)
			if kind != "disc":
				var n := kind.substr(4)
				_cv.draw_circle(c + Vector2(s * 0.30, s * 0.30), s * 0.17, col, true, -1.0, true)
				_text(n, Vector2(c.x + s * 0.30 - s * 0.17, c.y + s * 0.30 + s * 0.09), int(s * 0.24),
					Color(palette[1], 1.0) if not palette.is_empty() else Color.BLACK, true, s * 0.34,
					HORIZONTAL_ALIGNMENT_CENTER)
		"trophy":
			var cup := PackedVector2Array([c + Vector2(-s * 0.26, -s * 0.36), c + Vector2(s * 0.26, -s * 0.36),
				c + Vector2(s * 0.18, s * 0.04), c + Vector2(-s * 0.18, s * 0.04)])
			_cv.draw_colored_polygon(cup, col)
			_cv.draw_arc(c + Vector2(-s * 0.26, -s * 0.2), s * 0.12, PI * 0.5, PI * 1.5, 12, col, lw, true)
			_cv.draw_arc(c + Vector2(s * 0.26, -s * 0.2), s * 0.12, -PI * 0.5, PI * 0.5, 12, col, lw, true)
			_cv.draw_rect(Rect2(c.x - s * 0.04, c.y + s * 0.04, s * 0.08, s * 0.2), col)
			_cv.draw_rect(Rect2(c.x - s * 0.2, c.y + s * 0.24, s * 0.4, s * 0.1), col)
		"cartS", "cart64", "cartD", "cart3", "cartA", "cartB", "cartN", "cartM", "cartNX", "cartV":
			_rrect(Rect2(c.x - s * 0.36, c.y - s * 0.40, s * 0.72, s * 0.80), Color(0, 0, 0, 0), 5, col, int(lw))
			_cv.draw_line(c + Vector2(-s * 0.22, -s * 0.22), c + Vector2(s * 0.22, -s * 0.22), Color(col, col.a * 0.5), lw)
			var ctxt: String = {"cartS": "S", "cart64": "64", "cartD": "DS", "cart3": "3D", "cartA": "A", "cartB": "GB", "cartN": "N", "cartM": "M", "cartNX": "NX", "cartV": "V"}.get(kind, "")
			_text(ctxt, Vector2(c.x - s * 0.36, c.y + s * 0.24), int(s * 0.34), col, true,
				s * 0.72, HORIZONTAL_ALIGNMENT_CENTER)
		"monitor":
			_rrect(Rect2(c.x - s * 0.42, c.y - s * 0.32, s * 0.84, s * 0.52), Color(0, 0, 0, 0), 4, col, int(lw))
			_cv.draw_line(c + Vector2(0, s * 0.2), c + Vector2(0, s * 0.34), col, lw)
			_cv.draw_line(c + Vector2(-s * 0.18, s * 0.36), c + Vector2(s * 0.18, s * 0.36), col, lw, true)
		"apps":
			for ix in 2:
				for iy in 2:
					_rrect(Rect2(c.x - s * 0.36 + ix * s * 0.40, c.y - s * 0.36 + iy * s * 0.40, s * 0.32, s * 0.32),
						col, int(s * 0.08))
		"power":
			_cv.draw_arc(c, s * 0.34, -PI / 2.0 + 0.62, PI * 1.5 - 0.62, 48, col, lw * 1.2, true)
			_cv.draw_line(c + Vector2(0, -s * 0.44), c + Vector2(0, -s * 0.06), col, lw * 1.2, true)
		"wifi":
			for i in 3:
				_cv.draw_arc(c + Vector2(0, s * 0.22), s * (0.18 + i * 0.15), -PI * 0.78, -PI * 0.22, 24, col, lw, true)
			_cv.draw_circle(c + Vector2(0, s * 0.22), s * 0.06, col, true, -1.0, true)
		"bt":
			var pts := PackedVector2Array([c + Vector2(-s * 0.2, -s * 0.18), c + Vector2(s * 0.2, s * 0.16),
				c + Vector2(0, s * 0.36), c + Vector2(0, -s * 0.36), c + Vector2(s * 0.2, -s * 0.16),
				c + Vector2(-s * 0.2, s * 0.18)])
			_cv.draw_polyline(pts, col, lw, true)
		"sound":
			var sp := PackedVector2Array([c + Vector2(-s * 0.36, -s * 0.12), c + Vector2(-s * 0.2, -s * 0.12),
				c + Vector2(0, -s * 0.32), c + Vector2(0, s * 0.32), c + Vector2(-s * 0.2, s * 0.12),
				c + Vector2(-s * 0.36, s * 0.12)])
			_cv.draw_colored_polygon(sp, col)
			_cv.draw_arc(c + Vector2(s * 0.04, 0), s * 0.18, -0.9, 0.9, 16, col, lw, true)
			_cv.draw_arc(c + Vector2(s * 0.04, 0), s * 0.32, -0.9, 0.9, 16, col, lw, true)
		"info":
			_cv.draw_arc(c, s * 0.40, 0, TAU, 48, col, lw, true)
			_cv.draw_circle(c + Vector2(0, -s * 0.18), s * 0.05, col, true, -1.0, true)
			_cv.draw_line(c + Vector2(0, -s * 0.06), c + Vector2(0, s * 0.22), col, lw * 1.2, true)
		"drive":
			_rrect(Rect2(c.x - s * 0.42, c.y - s * 0.2, s * 0.84, s * 0.4), Color(0, 0, 0, 0), int(s * 0.08), col, int(lw))
			_cv.draw_circle(c + Vector2(s * 0.26, 0), s * 0.05, col, true, -1.0, true)
			_cv.draw_line(c + Vector2(-s * 0.28, 0), c + Vector2(s * 0.06, 0), col, lw, true)
		"palette":
			# 11/dez: paleta de pintor em contorno (com o furo do polegar) e três tintas na cor do ícone
			var pal := _poli_circ(c + Vector2(0, s * 0.02), s * 0.40, 40)
			for k in pal.size():   # achata um pouco: fica oval
				pal[k] = c + (pal[k] - c) * Vector2(1.0, 0.86)
			var corte := Geometry2D.clip_polygons(pal, _poli_circ(c + Vector2(s * 0.30, s * 0.22), s * 0.15, 20))
			if not corte.is_empty():
				pal = corte[0]
			pal.append(pal[0])
			_cv.draw_polyline(pal, col, lw, true)
			_cv.draw_arc(c + Vector2(s * 0.09, s * 0.17), s * 0.075, 0, TAU, 20, col, lw * 0.8, true)
			for o in [Vector2(-0.20, -0.06), Vector2(-0.04, -0.20), Vector2(0.16, -0.14)]:
				_cv.draw_circle(c + o * s, s * 0.065, col, true, -1.0, true)
		"note":
			_cv.draw_circle(c + Vector2(-s * 0.14, s * 0.22), s * 0.12, col, true, -1.0, true)
			_cv.draw_line(c + Vector2(-s * 0.03, s * 0.22), c + Vector2(-s * 0.03, -s * 0.34), col, lw, true)
			_cv.draw_line(c + Vector2(-s * 0.03, -s * 0.34), c + Vector2(s * 0.22, -s * 0.22), col, lw, true)
		"gauge":
			_cv.draw_arc(c + Vector2(0, s * 0.1), s * 0.38, PI, TAU, 32, col, lw, true)
			_cv.draw_line(c + Vector2(0, s * 0.1), c + Vector2(s * 0.2, -s * 0.16), col, lw, true)
			_cv.draw_circle(c + Vector2(0, s * 0.1), s * 0.06, col, true, -1.0, true)
		"refresh":
			_cv.draw_arc(c, s * 0.34, -PI * 0.35, PI * 1.45, 40, col, lw * 1.1, true)
			var tip := c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * s * 0.34
			_cv.draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.02, -s * 0.15),
				tip + Vector2(s * 0.14, s * 0.04), tip + Vector2(-s * 0.13, s * 0.06)]), col)
		"search":
			_cv.draw_arc(c + Vector2(-s * 0.06, -s * 0.06), s * 0.24, 0, TAU, 32, col, lw, true)
			_cv.draw_line(c + Vector2(s * 0.12, s * 0.12), c + Vector2(s * 0.34, s * 0.34), col, lw * 1.3, true)
		"speaker":
			_cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.38, -s * 0.13), c + Vector2(-s * 0.2, -s * 0.13),
				c + Vector2(0, -s * 0.33), c + Vector2(0, s * 0.33), c + Vector2(-s * 0.2, s * 0.13),
				c + Vector2(-s * 0.38, s * 0.13)]), col)
			_rrect(Rect2(c.x + s * 0.12, c.y - s * 0.3, s * 0.26, s * 0.6), Color(0, 0, 0, 0), int(s * 0.06), col, int(lw))
		"sun":
			_cv.draw_circle(c, s * 0.17, col, true, -1.0, true)
			for i in 8:
				var ang := i * TAU / 8.0
				var dir := Vector2(cos(ang), sin(ang))
				_cv.draw_line(c + dir * s * 0.27, c + dir * s * 0.40, col, lw, true)
		"battery":
			_rrect(Rect2(c.x - s * 0.38, c.y - s * 0.18, s * 0.68, s * 0.36), Color(0, 0, 0, 0), int(s * 0.07), col, int(lw))
			_cv.draw_rect(Rect2(c.x + s * 0.30, c.y - s * 0.08, s * 0.08, s * 0.16), col)
			_cv.draw_rect(Rect2(c.x - s * 0.30, c.y - s * 0.10, s * 0.38, s * 0.20), col)
		"clock":
			_cv.draw_arc(c, s * 0.38, 0, TAU, 48, col, lw, true)
			_cv.draw_line(c, c + Vector2(0, -s * 0.24), col, lw, true)
			_cv.draw_line(c, c + Vector2(s * 0.17, s * 0.06), col, lw, true)
		"camera":
			_rrect(Rect2(c.x - s * 0.42, c.y - s * 0.22, s * 0.84, s * 0.52), Color(0, 0, 0, 0), int(s * 0.1), col, int(lw))
			_cv.draw_rect(Rect2(c.x - s * 0.16, c.y - s * 0.32, s * 0.32, s * 0.1), col)
			_cv.draw_arc(c + Vector2(0, s * 0.04), s * 0.15, 0, TAU, 32, col, lw, true)
		"usb":
			_cv.draw_line(c + Vector2(0, s * 0.38), c + Vector2(0, -s * 0.28), col, lw, true)
			_cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(-s * 0.09, -s * 0.26),
				c + Vector2(s * 0.09, -s * 0.26)]), col)
			_cv.draw_line(c + Vector2(0, s * 0.12), c + Vector2(-s * 0.2, -s * 0.02), col, lw, true)
			_cv.draw_circle(c + Vector2(-s * 0.2, -s * 0.06), s * 0.06, col, true, -1.0, true)
			_cv.draw_line(c + Vector2(0, s * 0.2), c + Vector2(s * 0.2, s * 0.06), col, lw, true)
			_cv.draw_rect(Rect2(c.x + s * 0.15, c.y - s * 0.02, s * 0.1, s * 0.1), col)
		"moon":
			_cv.draw_circle(c, s * 0.34, col, true, -1.0, true)
			_cv.draw_circle(c + Vector2(s * 0.16, -s * 0.12), s * 0.30,
				Color(palette[1], 1.0) if not palette.is_empty() else Color.BLACK, true, -1.0, true)
		"download":
			_cv.draw_line(c + Vector2(0, -s * 0.36), c + Vector2(0, s * 0.12), col, lw * 1.2, true)
			_cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.18, s * 0.0), c + Vector2(s * 0.18, s * 0.0),
				c + Vector2(0, s * 0.22)]), col)
			_cv.draw_line(c + Vector2(-s * 0.34, s * 0.34), c + Vector2(s * 0.34, s * 0.34), col, lw * 1.2, true)
		"thermo":
			_rrect(Rect2(c.x - s * 0.08, c.y - s * 0.38, s * 0.16, s * 0.5), Color(0, 0, 0, 0), int(s * 0.08), col, int(lw))
			_cv.draw_circle(c + Vector2(0, s * 0.22), s * 0.14, col, true, -1.0, true)
		"friends":
			# duas pessoas: a de trás menor e mais apagada
			var tras := Color(col, col.a * 0.55)
			_cv.draw_circle(c + Vector2(s * 0.20, -s * 0.20), s * 0.13, tras, true, -1.0, true)
			_rrect(Rect2(c.x - s * 0.02, c.y - s * 0.02, s * 0.44, s * 0.30), tras, int(s * 0.13))
			_cv.draw_circle(c + Vector2(-s * 0.12, -s * 0.14), s * 0.17, col, true, -1.0, true)
			_rrect(Rect2(c.x - s * 0.40, c.y + s * 0.08, s * 0.56, s * 0.30), col, int(s * 0.14))
		"bell":
			_cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.30, s * 0.20), c + Vector2(-s * 0.22, s * 0.05),
				c + Vector2(-s * 0.22, -s * 0.12), c + Vector2(-s * 0.12, -s * 0.28), c + Vector2(s * 0.12, -s * 0.28),
				c + Vector2(s * 0.22, -s * 0.12), c + Vector2(s * 0.22, s * 0.05), c + Vector2(s * 0.30, s * 0.20)]), col)
			_cv.draw_circle(c + Vector2(0, -s * 0.17), s * 0.2, col, true, -1.0, true)
			_rrect(Rect2(c.x - s * 0.34, c.y + s * 0.16, s * 0.68, s * 0.08), col, int(s * 0.04))
			_cv.draw_circle(c + Vector2(0, s * 0.31), s * 0.07, col, true, -1.0, true)
		"trash":
			_rrect(Rect2(c.x - s * 0.24, c.y - s * 0.18, s * 0.48, s * 0.5), Color(0, 0, 0, 0), int(s * 0.05), col, int(lw))
			_cv.draw_line(c + Vector2(-s * 0.32, -s * 0.24), c + Vector2(s * 0.32, -s * 0.24), col, lw, true)
			_rrect(Rect2(c.x - s * 0.1, c.y - s * 0.34, s * 0.2, s * 0.08), col, int(s * 0.03))
			_cv.draw_line(c + Vector2(-s * 0.08, -s * 0.06), c + Vector2(-s * 0.08, s * 0.2), col, lw, true)
			_cv.draw_line(c + Vector2(s * 0.08, -s * 0.06), c + Vector2(s * 0.08, s * 0.2), col, lw, true)
		"store":
			# SkyStore: sacola com uma estrela de quatro pontas (o "céu" da marca)
			_cv.draw_arc(c + Vector2(0, -s * 0.16), s * 0.15, PI, TAU, 20, col, lw, true)
			var bag := PackedVector2Array([c + Vector2(-s * 0.34, -s * 0.16), c + Vector2(s * 0.34, -s * 0.16),
				c + Vector2(s * 0.40, s * 0.38), c + Vector2(-s * 0.40, s * 0.38), c + Vector2(-s * 0.34, -s * 0.16)])
			_cv.draw_polyline(bag, col, lw, true)
			_estrela(c + Vector2(0, s * 0.11), s * 0.19, col)
		"skynet":
			# SkyNetwork: órbita com três pontos ligados ao centro
			_cv.draw_arc(c, s * 0.38, 0, TAU, 48, Color(col, col.a * 0.5), lw * 0.8, true)
			for k in 3:
				var ang := -PI / 2.0 + k * TAU / 3.0
				var p := c + Vector2(cos(ang), sin(ang)) * s * 0.38
				_cv.draw_line(c, p, col, lw * 0.9, true)
				_cv.draw_circle(p, s * 0.09, col, true, -1.0, true)
			_cv.draw_circle(c, s * 0.12, col, true, -1.0, true)
		"pc":
			# Jogos de PC: monitor com o gabinete ao lado
			_rrect(Rect2(c.x - s * 0.44, c.y - s * 0.30, s * 0.58, s * 0.42), Color(0, 0, 0, 0), int(s * 0.05), col, int(lw))
			_cv.draw_line(c + Vector2(-s * 0.15, s * 0.12), c + Vector2(-s * 0.15, s * 0.26), col, lw, true)
			_cv.draw_line(c + Vector2(-s * 0.30, s * 0.28), c + Vector2(s * 0.0, s * 0.28), col, lw, true)
			_rrect(Rect2(c.x + s * 0.20, c.y - s * 0.36, s * 0.24, s * 0.66), Color(0, 0, 0, 0), int(s * 0.04), col, int(lw))
			_cv.draw_circle(c + Vector2(s * 0.32, -s * 0.22), s * 0.04, col, true, -1.0, true)
			_cv.draw_line(c + Vector2(s * 0.26, s * 0.16), c + Vector2(s * 0.38, s * 0.16), col, lw * 0.7, true)
		"ps1", "ps2", "ps3", "psp", "vita":
			_selo(kind, c, s, col)
		# 11/dez: ícones das janelas de Configurações (settings.gd)
		"lock":
			_cv.draw_arc(c + Vector2(0, -s * 0.08), s * 0.17, PI, TAU, 18, col, lw, true)
			_cv.draw_line(c + Vector2(-s * 0.17, -s * 0.08), c + Vector2(-s * 0.17, s * 0.02), col, lw, true)
			_cv.draw_line(c + Vector2(s * 0.17, -s * 0.08), c + Vector2(s * 0.17, s * 0.02), col, lw, true)
			_rrect(Rect2(c.x - s * 0.28, c.y, s * 0.56, s * 0.38), col, int(s * 0.07))
		"cloud":
			_cv.draw_circle(c + Vector2(-s * 0.18, s * 0.06), s * 0.17, col, true, -1.0, true)
			_cv.draw_circle(c + Vector2(s * 0.06, -s * 0.06), s * 0.23, col, true, -1.0, true)
			_cv.draw_circle(c + Vector2(s * 0.26, s * 0.08), s * 0.15, col, true, -1.0, true)
			_rrect(Rect2(c.x - s * 0.36, c.y + s * 0.04, s * 0.76, s * 0.19), col, int(s * 0.09))
		"eye":
			var olho := PackedVector2Array()
			for k in 25:
				var tt := float(k) / 24.0 * TAU
				olho.append(c + Vector2(cos(tt) * s * 0.40, sin(tt) * s * 0.22 * (1.0 - absf(cos(tt)) * 0.35)))
			_cv.draw_polyline(olho, col, lw, true)
			_cv.draw_circle(c, s * 0.11, col, true, -1.0, true)
		"link":
			for k in [-1.0, 1.0]:
				var o: Vector2 = Vector2(s * 0.13, -s * 0.13) * k
				_rrect(Rect2(c.x + o.x - s * 0.24, c.y + o.y - s * 0.11, s * 0.48, s * 0.22), Color(0, 0, 0, 0), int(s * 0.11), col, int(lw))
		"exit":
			_cv.draw_polyline(PackedVector2Array([c + Vector2(s * 0.02, -s * 0.34), c + Vector2(-s * 0.34, -s * 0.34),
				c + Vector2(-s * 0.34, s * 0.34), c + Vector2(s * 0.02, s * 0.34)]), col, lw, true)
			_cv.draw_line(c + Vector2(-s * 0.08, 0), c + Vector2(s * 0.38, 0), col, lw, true)
			_cv.draw_polyline(PackedVector2Array([c + Vector2(s * 0.24, -s * 0.14), c + Vector2(s * 0.38, 0), c + Vector2(s * 0.24, s * 0.14)]), col, lw, true)
		"chat":
			_rrect(Rect2(c.x - s * 0.38, c.y - s * 0.30, s * 0.76, s * 0.48), col, int(s * 0.14))
			_cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.18, s * 0.14), c + Vector2(-s * 0.24, s * 0.36),
				c + Vector2(s * 0.02, s * 0.14)]), col)
		"plus":
			_cv.draw_line(c + Vector2(0, -s * 0.32), c + Vector2(0, s * 0.32), col, lw * 1.2, true)
			_cv.draw_line(c + Vector2(-s * 0.32, 0), c + Vector2(s * 0.32, 0), col, lw * 1.2, true)
		"user":
			_cv.draw_circle(c + Vector2(0, -s * 0.14), s * 0.17, col, true, -1.0, true)
			_rrect(Rect2(c.x - s * 0.30, c.y + s * 0.08, s * 0.60, s * 0.30), col, int(s * 0.14))
		"check":
			_cv.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.30, 0), c + Vector2(-s * 0.08, s * 0.22), c + Vector2(s * 0.32, -s * 0.22)]), col, lw * 1.2, true)
		"x":
			_cv.draw_line(c + Vector2(-s * 0.26, -s * 0.26), c + Vector2(s * 0.26, s * 0.26), col, lw * 1.2, true)
			_cv.draw_line(c + Vector2(s * 0.26, -s * 0.26), c + Vector2(-s * 0.26, s * 0.26), col, lw * 1.2, true)
		_:
			_cv.draw_circle(c, s * 0.3, col, false, lw, true)


func _poli_circ(c: Vector2, r: float, n: int = 24) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in n:
		p.append(c + Vector2(cos(TAU * k / n), sin(TAU * k / n)) * r)
	return p


func _poli_rrect(r: Rect2, raio: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var cs := [Vector2(r.end.x - raio, r.position.y + raio), Vector2(r.end.x - raio, r.end.y - raio),
		Vector2(r.position.x + raio, r.end.y - raio), Vector2(r.position.x + raio, r.position.y + raio)]
	for q in 4:
		for k in 7:
			var ang := -PI / 2.0 + q * PI / 2.0 + k * (PI / 2.0) / 6.0
			p.append(cs[q] + Vector2(cos(ang), sin(ang)) * raio)
	return p


## 11/dez: outra tela (as janelas de settings.gd) desenha os mesmos ícones do menu no próprio _draw dela
func icone_em(alvo: CanvasItem, kind: String, c: Vector2, s: float, col: Color) -> void:
	_cv = alvo
	_icon(kind, c, s, col)
	_cv = self


func _estrela(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var ang := -PI / 2.0 + k * PI / 4.0
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if k % 2 == 0 else r * 0.32))
	_cv.draw_colored_polygon(pts, col)


# 11/dez: selos próprios dos consoles PlayStation (não copiam o logo oficial): moldura arredondada
# com "PS" pequeno e a geração em destaque. PSP e Vita têm a moldura de portátil (pílula com os analógicos).
const SELOS := {"ps1": ["PS", "1"], "ps2": ["PS", "2"], "ps3": ["PS", "3"], "psp": ["", "PSP"], "vita": ["PS", "VITA"]}


# 11/dez: logo de arquivo. Se existir logos/<sistema>.png (ex.: ps1.png), ele é usado inteiro; se existir só
# logos/playstation.png, vira logo + número na frente ("1", "2", "3"). Procura em ~/.config/skystation/logos/
# e na pasta logos/ do launcher. Logo branco/cinza é pintado na cor do ícone; logo colorido fica com as cores dele.
const LOGO_SISTEMAS := ["ps1", "ps2", "ps3", "vita"]
const LOGO_NUMERO := {"ps1": "1", "ps2": "2", "ps3": "3", "vita": "VITA"}
var logo_cache: Dictionary = {}   # nome -> [textura, colorido] (ou [] se não há arquivo)


func _logo_arq(nome: String) -> Array:
	if logo_cache.has(nome):
		return logo_cache[nome]
	var out: Array = []
	for d in [conf_dir + "/logos/", ProjectSettings.globalize_path("res://logos/")]:
		var path: String = d + nome + ".png"
		if not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			continue
		var colorido := false
		for k in 64:   # olha uma grade de pixels: tem cor de verdade?
			var px := img.get_pixel(int((k % 8 + 0.5) * img.get_width() / 8.0), int((k / 8 + 0.5) * img.get_height() / 8.0))
			if px.a > 0.5 and px.s > 0.25:
				colorido = true
				break
		img.generate_mipmaps()
		out = [ImageTexture.create_from_image(img), colorido]
		break
	logo_cache[nome] = out
	return out


func _selo_logo(kind: String) -> Array:
	# [textura, colorido, número a desenhar depois ("" se o arquivo já é o logo inteiro)]
	if not LOGO_SISTEMAS.has(kind):
		return []
	var l := _logo_arq(kind)
	if not l.is_empty():
		return [l[0], l[1], ""]
	l = _logo_arq("playstation")
	if not l.is_empty():
		return [l[0], l[1], str(LOGO_NUMERO[kind])]
	return []


func _selo_medidas(kind: String, s: float) -> Array:
	# [largura, altura, tamanho do "PS", tamanho da geração, largura do texto]
	var par: Array = SELOS.get(kind, ["PS", "?"])
	var hh := s * 0.56
	var f1 := int(maxf(7.0, s * 0.25))
	var f2 := int(maxf(9.0, s * (0.30 if str(par[1]).length() > 2 else 0.40)))
	var tw: float = font.get_string_size(str(par[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, f1).x + (s * 0.03 if str(par[0]) != "" else 0.0) \
		+ font_bold.get_string_size(str(par[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, f2).x
	var portatil := kind == "psp" or kind == "vita"
	var ww := tw + s * (0.82 if portatil else 0.32)
	return [ww, hh, f1, f2, tw]


func _selo_largura(kind: String, s: float) -> float:
	var lg := _selo_logo(kind)
	if not lg.is_empty():
		var tex: Texture2D = lg[0]
		var hh := s * 0.62
		var lw := hh * tex.get_width() / maxf(1.0, tex.get_height())
		if str(lg[2]) != "":
			lw += s * 0.06 + font_bold.get_string_size(str(lg[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(maxf(9.0, s * 0.46))).x
		return lw
	return float(_selo_medidas(kind, s)[0])


func _selo(kind: String, c: Vector2, s: float, col: Color) -> void:
	var lg := _selo_logo(kind)
	if not lg.is_empty():
		var tex: Texture2D = lg[0]
		var lh := s * 0.62
		var lw := lh * tex.get_width() / maxf(1.0, tex.get_height())
		var x0 := c.x - _selo_largura(kind, s) / 2.0
		var mod := Color(1, 1, 1, col.a) if bool(lg[1]) else col
		_cv.draw_texture_rect(tex, Rect2(x0, c.y - lh / 2.0, lw, lh), false, mod)
		if str(lg[2]) != "":
			var fs := int(maxf(9.0, s * 0.46))
			_text(str(lg[2]), Vector2(x0 + lw + s * 0.06, c.y + fs * 0.36), fs, col, true)
		return
	var md := _selo_medidas(kind, s)
	var ww: float = md[0]
	var hh: float = md[1]
	var lw: float = maxf(1.5, s * 0.045)
	var portatil := kind == "psp" or kind == "vita"
	var r := Rect2(c.x - ww / 2.0, c.y - hh / 2.0, ww, hh)
	# PS1 de cantos quase retos (caixa cinza dos anos 90); os outros, mais arredondados
	_rrect(r, Color(0, 0, 0, 0), int(hh * (0.5 if portatil else (0.08 if kind == "ps1" else 0.22))), col, int(round(lw)))
	if portatil:   # os dois analógicos nas pontas
		_cv.draw_circle(Vector2(r.position.x + hh * 0.42, c.y), hh * 0.14, col, true, -1.0, true)
		_cv.draw_circle(Vector2(r.end.x - hh * 0.42, c.y), hh * 0.14, col, true, -1.0, true)
	elif kind == "ps2":   # duas linhas finas embaixo, como a pilha de um console de pé
		_cv.draw_line(Vector2(r.position.x + hh * 0.3, r.end.y - hh * 0.16), Vector2(r.end.x - hh * 0.3, r.end.y - hh * 0.16), Color(col, col.a * 0.6), lw * 0.7)
	elif kind == "ps3":   # um brilho diagonal no canto, de acabamento lustroso
		_cv.draw_line(Vector2(r.end.x - hh * 0.42, r.position.y + hh * 0.18), Vector2(r.end.x - hh * 0.18, r.position.y + hh * 0.42), Color(col, col.a * 0.6), lw * 0.8, true)
	var par: Array = SELOS.get(kind, ["PS", "?"])
	var x: float = c.x - float(md[4]) / 2.0
	var base := c.y + float(md[3]) * 0.36
	_text(str(par[0]), Vector2(x, base), int(md[2]), Color(col, col.a * 0.75))
	x += font.get_string_size(str(par[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(md[2])).x + (s * 0.03 if str(par[0]) != "" else 0.0)
	_text(str(par[1]), Vector2(x, base), int(md[3]), col, true)


# 11/dez: selo dos jogos originais SkyStation (DeadZone, SkyDodge, SkySnake): uma etiqueta chanfrada no canto
# de cima da capa, na cor de destaque, com "SKY" e uma estrela. Em capa pequena fica só o canto dobrado.
func _selo_original(r: Rect2, a: float) -> void:
	var lado := minf(r.size.x, r.size.y)
	var cor := Color(accent, 0.95 * a)
	if lado < 70.0:
		var k := lado * 0.34
		_cv.draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(k, 0), r.position + Vector2(0, k)]), cor)
		_estrela(r.position + Vector2(k * 0.3, k * 0.3), k * 0.2, Color(1, 1, 1, a))
		return
	var fs := int(clampf(lado * 0.085, 9.0, 18.0))
	var hh := fs * 1.9
	var txt := "SKY" if lado < 150.0 else "SKYSTATION"
	var ww := font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + hh * 1.45
	var x0 := r.position.x
	var y0 := r.position.y + hh * 0.45
	var ch := hh * 0.5   # o chanfro na ponta direita
	var pts := PackedVector2Array([Vector2(x0, y0), Vector2(x0 + ww, y0), Vector2(x0 + ww - ch, y0 + hh), Vector2(x0, y0 + hh)])
	_cv.draw_colored_polygon(PackedVector2Array([pts[0] + Vector2(0, 3), pts[1] + Vector2(0, 3), pts[2] + Vector2(0, 3), pts[3] + Vector2(0, 3)]),
		Color(0, 0, 0, 0.35 * a))
	_cv.draw_colored_polygon(pts, cor)
	_cv.draw_line(Vector2(x0, y0 + 1), Vector2(x0 + ww - 1, y0 + 1), Color(1, 1, 1, 0.35 * a), 1.0)
	var ink := Color(0.04, 0.05, 0.1, a) if accent.get_luminance() > 0.55 else Color(1, 1, 1, a)
	marca.simbolo(Vector2(x0 + hh * 0.55, y0 + hh * 0.5), hh * 0.72, ink, ink, 1.0)   # 15/dez: o símbolo no lugar da estrela
	_text(txt, Vector2(x0 + hh * 1.0, y0 + hh * 0.5 + fs * 0.36), fs, ink, true)


# ---------------------------------------------------------------- 13.21: Quem vai jogar?

func _controles_ligados() -> int:
	return Input.get_connected_joypads().size()


func _quem_ao_ligar() -> void:
	# como no PS4: com "entrar automaticamente" o Jogador 1 já está escolhido; o 2º controle ainda pergunta
	_load_profile()
	var auto_ok := false
	for p in profiles:
		if str(p["id"]) == profile_auto:
			auto_ok = true
	if auto_ok or FileAccess.file_exists(conf_dir + "/quem.off"):
		if auto_ok and profile_auto != profile_id:
			_load_profile(["usar", profile_auto])
			_reload_games()
		if _controles_ligados() >= 2:
			_quem_abrir(2)
		return
	_quem_abrir()


func _on_joy_mudou(_dev: int, conectado: bool) -> void:
	if not conectado:
		if _controles_ligados() < 2:
			quem_j2_perguntado = false   # o 2º controle saiu: quando voltar, pergunta de novo
		return
	if _controles_ligados() < 2 or quem_j2_perguntado or jogador2_id != "" or quem_open or quem_pendente:
		return
	if running_pid != -1 or intro_t < INTRO_LEN or (settings != null and settings.visible) or store_open:
		return
	_quem_abrir(2)


func _quem_abrir(passo: int = 1) -> void:
	_load_profile()
	quem_open = true
	quem_passo = passo
	if passo == 2:
		quem_j2_perguntado = true
	_quem_montar()
	quem_sel = 0
	for k in quem_opcoes.size():
		if str(quem_opcoes[k].get("id", "")) == profile_id:
			quem_sel = k
	cooldown = 0.3
	hold_dir = _nav_dir()


func _quem_montar() -> void:
	quem_opcoes = []
	for p in profiles:
		var pid := str(p.get("id", ""))
		if quem_passo == 2 and pid == profile_id:
			continue
		var u := _nulo(p.get("usuario"))
		quem_opcoes.append({"tipo": "perfil", "id": pid, "nome": str(p.get("nome", pid)), "cor": str(p.get("cor", "#4fd1ff")),
			"avatar": _nulo(p.get("avatar")), "sub": ("@" + u) if u != "" else ""})
	if quem_passo == 2 and (net.get("online", false) or net.get("convidado", false)):
		quem_opcoes.append({"tipo": "conta", "nome": "Entrar com ID", "sub": "Conta SkyNetwork", "cor": "#3a2d6c"})
	if profiles.size() < 4 and quem_passo == 1:
		quem_opcoes.append({"tipo": "novo", "nome": "Novo usuário", "sub": "", "cor": "#24304d"})
	quem_opcoes.append({"tipo": "convidado", "id": "convidado", "nome": "Convidado",
		"sub": "Sem troféus e sem nuvem", "cor": "#5a6378"})
	if quem_passo == 2:
		quem_opcoes.append({"tipo": "sozinho", "nome": "Ninguém", "sub": "Controle sem usuário", "cor": "#2d3a5c"})


func _quem_input(_delta: float) -> void:
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		if d.x != 0 and not quem_opcoes.is_empty():
			var n := clampi(quem_sel + d.x, 0, quem_opcoes.size() - 1)
			if n != quem_sel:
				quem_sel = n
				_play("tick")
	if Input.is_action_just_pressed("sky_back"):
		_play("back")
		quem_open = false   # passo 1: fica quem já estava; passo 2: o 2º controle fica sem usuário
		cooldown = 0.3
		return
	if not Input.is_action_just_pressed("sky_accept") or quem_opcoes.is_empty():
		return
	var o: Dictionary = quem_opcoes[quem_sel]
	_play("accept")
	if quem_passo == 1:
		match str(o["tipo"]):
			"novo":
				# como no PS4: cria, já entra com ele e pede o nome
				_load_profile(["criar"])
				var novo := str(profiles[profiles.size() - 1]["id"])
				_load_profile(["usar", novo])
				_reload_games()
				quem_open = false
				_open_settings(5)
				if settings != null:
					settings.call("abrir_acao", "usr_abrir:" + novo)
				return
			_:
				if str(o["id"]) != profile_id:
					_load_profile(["usar", str(o["id"])])
					_reload_games()
				if _controles_ligados() < 2:   # um controle só: não há Jogador 2 para perguntar
					_load_profile(["dupla", "nenhum"])
					quem_open = false
					_toast("Olá, " + profile_name + "!", 2.5, "marca")
					cooldown = 0.3
					return
				quem_passo = 2
				quem_j2_perguntado = true
				_quem_montar()
				quem_sel = 0
				for k in quem_opcoes.size():
					if str(quem_opcoes[k].get("id", "")) == jogador2_id:
						quem_sel = k
		return
	match str(o["tipo"]):
		"sozinho":
			_load_profile(["dupla", "nenhum"])
		"perfil", "convidado":
			_load_profile(["dupla", str(o["id"])])
		"conta":
			# um perfil livre (nome padrão, sem conta) vira o do Jogador 2; senão cria um
			var alvo := ""
			for p in profiles:
				if str(p["id"]) != profile_id and _nulo(p.get("usuario")) == "" and str(p.get("nome", "")).begins_with("Jogador "):
					alvo = str(p["id"])
			if alvo == "":
				if profiles.size() >= 4:
					_toast("Já há 4 perfis: use um deles como Jogador 2", 3.5, "pad")
					return
				_load_profile(["criar"])
				alvo = str(profiles[profiles.size() - 1]["id"])
			quem_open = false
			_open_settings(4)
			if settings != null:
				settings.call("abrir_acao", "net_conta_entrar_j2:" + alvo)
			return
	quem_open = false
	_reload_games()
	var msg := "Jogador 1: " + profile_name
	if jogador2_nome != "":
		msg += "  ·  Jogador 2: " + jogador2_nome
	_toast(msg, 3.0, "pad")
	cooldown = 0.3


func _draw_quem(w: float, h: float) -> void:
	var e := quem_t * quem_t * (3.0 - 2.0 * quem_t)
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0.02, 0.03, 0.08, (0.86 if low_gfx else 0.35) * e))
	var titulo := "Quem está usando este controle?" if quem_passo == 1 else "Quem está usando o controle 2?"
	var sub := "Jogador 1" if quem_passo == 1 else "Jogador 2  ·  em dupla, os troféus contam para os dois"
	_text(titulo, Vector2(0, h * 0.32), 30, Color(WHITE, e), true, w, HORIZONTAL_ALIGNMENT_CENTER)
	_text(sub, Vector2(0, h * 0.32 + 30), 15, Color(MUTED, e), false, w, HORIZONTAL_ALIGNMENT_CENTER)
	var n := quem_opcoes.size()
	if n == 0:
		return
	var cw := 124.0
	var gap := 24.0
	var total := n * cw + (n - 1) * gap
	var x0 := (w - total) / 2.0
	if total > w - 120.0:   # muitos: rola para manter o escolhido na tela
		x0 = clampf(w / 2.0 - quem_sel * (cw + gap) - cw / 2.0, w - 60.0 - total, 60.0)
	var y := h * 0.32 + 64.0
	for k in n:
		var o: Dictionary = quem_opcoes[k]
		var on := k == quem_sel
		var x := x0 + k * (cw + gap)
		var cor := Color.from_string(str(o.get("cor", "#4fd1ff")), accent)
		var esc := 1.06 if on else 1.0
		var r := Rect2(x + cw / 2.0 - cw * esc / 2.0, y - (esc - 1.0) * cw / 2.0, cw * esc, cw * esc)
		if on:
			_glow(r.get_center(), cw * 0.9, Color(cor, 0.35 * e))
		_rrect(r, Color(cor, (0.95 if on else 0.55) * e), 18, Color(WHITE, (0.9 if on else 0.0) * e), 2 if on else 0)
		var tex: Texture2D = _avatar_tex(str(o.get("avatar", ""))) if str(o.get("avatar", "")) != "" else null
		if tex != null:   # ícone do usuário (os mesmos da SkyNetwork), como a foto de perfil do PS4
			_cv.draw_texture_rect(tex, r.grow(-4), false, Color(1, 1, 1, e))
			_text(str(o.get("nome", "")), Vector2(x - 20, y + cw * 1.06 + 26), 16, Color(WHITE if on else MUTED, e), on,
				cw + 40, HORIZONTAL_ALIGNMENT_CENTER)
			_text(str(o.get("sub", "")), Vector2(x - 30, y + cw * 1.06 + 46), 12, Color(MUTED, (1.0 if on else 0.6) * e), false,
				cw + 60, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var letra := str(o.get("nome", "?")).substr(0, 1).to_upper()
		match str(o.get("tipo", "")):
			"novo":
				letra = "+"
			"sozinho":
				letra = "1"
			"conta":
				letra = "@"
		_text(letra, Vector2(r.position.x, r.get_center().y + 19), 52, Color(WHITE, e), true, r.size.x,
			HORIZONTAL_ALIGNMENT_CENTER)
		_text(str(o.get("nome", "")), Vector2(x - 20, y + cw * 1.06 + 26), 16, Color(WHITE if on else MUTED, e), on,
			cw + 40, HORIZONTAL_ALIGNMENT_CENTER)
		_text(str(o.get("sub", "")), Vector2(x - 30, y + cw * 1.06 + 46), 12, Color(MUTED, (1.0 if on else 0.6) * e), false,
			cw + 60, HORIZONTAL_ALIGNMENT_CENTER)
	var dica := "Ⓐ Escolher    Ⓑ " + ("Sem usuário neste controle" if quem_passo == 2 else "Continuar com " + profile_name)
	_text(dica, Vector2(0, y + cw * 1.06 + 92), 14, Color(MUTED, e), false, w, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- 17/dez: busca, franquias, gêneros e tipos
# Em Jogos, antes dos sistemas: "Buscar" (teclado na tela, resultado na hora) e "Explorar" (franquias que
# juntam os jogos de várias plataformas, gêneros e tipos). Tudo vira uma lista como a de um sistema, então
# A abre o jogo e B volta um nível (franquia → Explorar → Jogos).
const FRANQUIAS := [
	["Resident Evil", ["resident evil", "biohazard"], "Terror"], ["Silent Hill", ["silent hill"], "Terror"],
	["Dino Crisis", ["dino crisis"], "Terror"], ["Metal Gear", ["metal gear"], "Ação e furtividade"],
	["Grand Theft Auto", ["grand theft auto", "gta "], "Ação"], ["God of War", ["god of war"], "Ação"],
	["Devil May Cry", ["devil may cry"], "Ação"], ["Onimusha", ["onimusha"], "Ação"],
	["Gran Turismo", ["gran turismo"], "Corrida"], ["Need for Speed", ["need for speed"], "Corrida"],
	["Burnout", ["burnout"], "Corrida"], ["Twisted Metal", ["twisted metal"], "Corrida"],
	["Guitar Hero", ["guitar hero"], "Música"], ["Rock Band", ["rock band"], "Música"],
	["Final Fantasy", ["final fantasy"], "RPG"], ["Kingdom Hearts", ["kingdom hearts"], "RPG"],
	["Persona", ["persona", "shin megami tensei persona"], "RPG"], ["Pokémon", ["pokemon"], "RPG"],
	["Dragon Quest", ["dragon quest", "dragon warrior"], "RPG"],
	["Tekken", ["tekken"], "Luta"], ["Mortal Kombat", ["mortal kombat"], "Luta"],
	["Street Fighter", ["street fighter"], "Luta"], ["Dragon Ball", ["dragon ball"], "Luta"],
	["Naruto", ["naruto"], "Luta"], ["Soulcalibur", ["soulcalibur", "soul calibur"], "Luta"],
	["FIFA", ["fifa"], "Esporte"], ["Pro Evolution Soccer", ["pro evolution soccer", "winning eleven", "pes 20"], "Esporte"],
	["Tony Hawk's", ["tony hawk"], "Esporte"],
	["Mario", ["super mario", "mario "], "Plataforma"], ["Crash Bandicoot", ["crash "], "Plataforma"],
	["Spyro", ["spyro"], "Plataforma"], ["Sonic", ["sonic"], "Plataforma"], ["Ratchet & Clank", ["ratchet"], "Plataforma"],
	["Jak and Daxter", ["jak "], "Plataforma"], ["Sly Cooper", ["sly "], "Plataforma"], ["Kirby", ["kirby"], "Plataforma"],
	["Donkey Kong", ["donkey kong"], "Plataforma"], ["Mega Man", ["mega man", "megaman", "rockman"], "Plataforma"],
	["Castlevania", ["castlevania"], "Ação"], ["Metroid", ["metroid"], "Aventura"],
	["Zelda", ["legend of zelda", "zelda"], "Aventura"], ["Uncharted", ["uncharted"], "Aventura"],
	["Call of Duty", ["call of duty"], "Tiro"], ["Medal of Honor", ["medal of honor"], "Tiro"],
	["Halo", ["halo"], "Tiro"], ["Syphon Filter", ["syphon filter"], "Tiro"], ["Metal Slug", ["metal slug"], "Tiro"],
	["Ace Combat", ["ace combat"], "Simulação"], ["The Sims", ["sims "], "Simulação"],
]
const TIPOS_JOGO := [
	["favoritos", "Favoritos", "trophy"], ["mesa", "Consoles de mesa", "monitor"],
	["portateis", "Portáteis", "battery"], ["originais", "Originais SkyStation", "pad"],
]
const PORTATEIS := ["psp", "vita", "gb", "gba", "nds", "3ds"]
var jogos_todos: Array = []
var franquias: Dictionary = {}   # nome -> itens (2 ou mais jogos)
var generos: Dictionary = {}     # gênero -> itens
var busca_txt: String = ""
var busca_open: bool = false
var busca_sel: Vector2i = Vector2i.ZERO
var busca_t: float = 0.0
var busca_kb_quadro: int = -10
const BUSCA_TECLAS := ["1234567890", "QWERTYUIOP", "ASDFGHJKL-", "ZXCVBNM:'&"]


func _jogos_filtro(sid: String) -> bool:
	return sid == "explorar" or sid == "busca" or sid.begins_with("franquia:") or sid.begins_with("genero:") \
		or sid.begins_with("tipo:")


func _jogos_pai(sid: String) -> String:
	return "explorar" if sid.begins_with("franquia:") or sid.begins_with("genero:") or sid.begins_with("tipo:") else ""


func _jogos_titulo(sid: String) -> String:
	if sid == "":
		return "Jogos"
	if ROM_SYSTEMS.has(sid):
		return str(ROM_SYSTEMS[sid]["badge"])
	if sid == "explorar":
		return "Explorar"
	if sid == "busca":
		return "Busca: " + busca_txt if busca_txt != "" else "Busca"
	for t in TIPOS_JOGO:
		if sid == "tipo:" + str(t[0]):
			return str(t[1])
	return sid.get_slice(":", 1)


static func _norm(t: String) -> String:
	# título comparável: minúsculas, sem acento, sem região "(USA)" / "[!]" e sem pontuação
	var s := t.to_lower()
	var re := RegEx.create_from_string("[\\(\\[][^\\)\\]]*[\\)\\]]")
	s = re.sub(s, "", true)
	var de := "áàâãäéèêëíìîïóòôõöúùûüçñ"
	var para := "aaaaaeeeeiiiiooooouuuucn"
	for i in de.length():
		s = s.replace(de[i], para[i])
	for ch in ["★", ":", "-", "_", ".", ",", "!", "?", "'", "\"", "/"]:
		s = s.replace(ch, " ")
	while s.contains("  "):
		s = s.replace("  ", " ")
	s = s.strip_edges()
	if s.begins_with("the "):
		s = s.substr(4)
	return s + " "


func _sys_ordem(it: Dictionary) -> int:
	var sid := str(it.get("game", {}).get("sys", ""))
	var k := 0
	for e in EMPRESAS:
		for x in e[1]:
			if x == sid:
				return k
			k += 1
	return 99


func _franquia_de(titulo: String) -> String:
	var n := _norm(titulo)
	for f in FRANQUIAS:
		for alias in f[1]:
			if n.begins_with(str(alias)):
				return str(f[0])
	return ""


func _franquia_auto(titulo: String) -> String:
	# sem franquia conhecida: o nome sem número/subtítulo ("Spider Man 2" -> "spider man")
	var n := _norm(titulo).strip_edges()
	var re := RegEx.create_from_string("^(.+?)( (\\d+|ii|iii|iv|v|vi|vii|viii|ix|x))?( .*)?$")
	var partes := n.split(" ")
	if partes.size() < 2:
		return ""
	var m2 := re.search(n)
	var base := " ".join(partes.slice(0, 2))
	if m2 != null and m2.get_string(2) != "":
		base = m2.get_string(1)
	return base


func _explorar_montar() -> void:
	franquias = {}
	generos = {}
	var auto := {}
	for it in jogos_todos:
		var g: Dictionary = it.get("game", {})
		var titulo := str(g.get("title", it.get("title", "")))
		var fr := _franquia_de(titulo)
		if fr != "":
			if not franquias.has(fr):
				franquias[fr] = []
			franquias[fr].append(it)
		else:
			var ba := _franquia_auto(titulo)
			if ba != "":
				if not auto.has(ba):
					auto[ba] = []
				auto[ba].append(it)
		# gênero: o da ficha (internet), o do game.json ou o da franquia
		var gs: Array = []
		var f := _ficha(g) if not g.is_empty() else {}
		if typeof(f.get("generos")) == TYPE_ARRAY:
			for x in f["generos"]:
				gs.append(str(x).capitalize())
		if gs.is_empty() and str(g.get("genero", "")) != "":
			gs.append(str(g["genero"]).capitalize())
		if gs.is_empty() and fr != "":
			for ff in FRANQUIAS:
				if ff[0] == fr:
					gs.append(str(ff[2]))
		for x in gs.slice(0, 2):
			if not generos.has(x):
				generos[x] = []
			generos[x].append(it)
	for ba in auto:   # mesmo nome em 2 jogos ou mais vira franquia (com o nome do primeiro jogo, sem o número)
		if auto[ba].size() >= 2:
			var t0 := str(auto[ba][0].get("game", {}).get("title", auto[ba][0].get("title", "")))
			var nome := t0.split(" (")[0].split(" - ")[0].split(":")[0].strip_edges()
			var re := RegEx.create_from_string("\\s+(\\d+|II|III|IV|V|VI)$")
			nome = re.sub(nome, "")
			franquias[nome] = auto[ba]
	for fr in franquias.keys():
		if franquias[fr].size() < 2:
			franquias.erase(fr)
		else:
			franquias[fr].sort_custom(func(x, y):
				var ox := _sys_ordem(x)
				var oy := _sys_ordem(y)
				if ox != oy:
					return ox < oy
				return str(x.get("title", "")).naturalnocasecmp_to(str(y.get("title", ""))) < 0)


func _explorar_raiz() -> Array:
	if jogos_todos.size() < 2:
		return []
	var b := _act("Buscar", "Procure pelo nome em todas as plataformas  ·  %d jogos" % jogos_todos.size(), "busca", "search",
		Color("0ea5e9"))
	b["redondo"] = true
	var partes: Array = []
	if not franquias.is_empty():
		partes.append("%d franquia%s" % [franquias.size(), "" if franquias.size() == 1 else "s"])
	if not generos.is_empty():
		partes.append("%d gênero%s" % [generos.size(), "" if generos.size() == 1 else "s"])
	partes.append("tipos")
	var e := _act("Explorar", "Franquias de várias plataformas, gêneros e tipos  ·  " + ", ".join(partes), "jogos:explorar",
		"apps", Color("a855f7"))
	e["redondo"] = true
	return [b, e]


func _plataformas_txt(lista: Array) -> String:
	var bs: Array = []
	for it in lista:
		var sid := str(it.get("game", {}).get("sys", ""))
		var b := str(ROM_SYSTEMS[sid]["badge"]) if ROM_SYSTEMS.has(sid) else "SkyStation"
		if not bs.has(b):
			bs.append(b)
	return ", ".join(bs)


func _capa_de(lista: Array) -> Texture2D:
	for it in lista:
		if it.get("cover") is Texture2D:
			return it["cover"]
	return null


func _explorar_lista(sid: String) -> Array:
	var out: Array = []
	if sid == "explorar":
		var nomes := franquias.keys()
		nomes.sort_custom(func(x, y): return str(x).naturalnocasecmp_to(str(y)) < 0)
		for fr in nomes:
			var l: Array = franquias[fr]
			var it := _act(str(fr), "Franquia  ·  %d jogos  ·  %s" % [l.size(), _plataformas_txt(l)], "jogos:franquia:" + str(fr),
				"pad", Color("7c3aed"))
			it["cover"] = _capa_de(l)
			it["empresa"] = "Franquia · " + _plataformas_txt(l)
			it["sistema"] = "franquia"   # sem capa baixada: caixa gerada com "Franquia" no topo
			out.append(it)
		var gn := generos.keys()
		gn.sort_custom(func(x, y): return str(x).naturalnocasecmp_to(str(y)) < 0)
		for ge in gn:
			var n: int = generos[ge].size()
			var gi := _act(str(ge), "Gênero  ·  %d jogo%s" % [n, "" if n == 1 else "s"], "jogos:genero:" + str(ge), "note",
				Color("db2777"))
			gi["empresa"] = "Gênero"
			gi["sistema"] = "genero"
			out.append(gi)
		for tp in TIPOS_JOGO:
			var l2 := _jogos_do_tipo(str(tp[0]))
			if not l2.is_empty():
				out.append(_act(str(tp[1]), "Tipo  ·  %d jogo%s" % [l2.size(), "" if l2.size() == 1 else "s"],
					"jogos:tipo:" + str(tp[0]), str(tp[2]), Color("0d9488")))
		out.append(_act("Voltar", "Volta para Jogos (B também volta)", "jogos:", "refresh"))
		return out
	if sid == "busca":
		out = _busca_resultado(busca_txt)
		if out.is_empty():
			out.append(_act("Nada encontrado", "Nenhum jogo com \"%s\" no nome  ·  A: buscar de novo" % busca_txt, "busca", "search"))
		else:
			out.append(_act("Buscar de novo", "Muda o que procurar", "busca", "search"))
		out.append(_act("Voltar", "Volta para Jogos (B também volta)", "jogos:", "refresh"))
		return out
	if sid.begins_with("franquia:"):
		out = franquias.get(sid.substr(9), []).duplicate()
	elif sid.begins_with("genero:"):
		out = generos.get(sid.substr(7), []).duplicate()
	elif sid.begins_with("tipo:"):
		out = _jogos_do_tipo(sid.substr(5))
	out.append(_act("Voltar", "Volta para Explorar (B também volta)", "jogos:explorar", "refresh"))
	return out


func _jogos_do_tipo(tp: String) -> Array:
	var out: Array = []
	for it in jogos_todos:
		var g: Dictionary = it.get("game", {})
		var sid := str(g.get("sys", ""))
		match tp:
			"favoritos":
				if bool(it.get("fav", false)):
					out.append(it)
			"mesa":
				if sid != "" and not PORTATEIS.has(sid):
					out.append(it)
			"portateis":
				if PORTATEIS.has(sid):
					out.append(it)
			"originais":
				if bool(it.get("original", false)):
					out.append(it)
	return out


func _busca_resultado(q: String) -> Array:
	var nq := _norm(q).strip_edges()
	if nq == "":
		return []
	var palavras := nq.split(" ", false)
	var out: Array = []
	for it in jogos_todos:
		var n := _norm(str(it.get("game", {}).get("title", it.get("title", ""))))
		var ok := true
		for p in palavras:
			if not n.contains(p):
				ok = false
				break
		if ok:
			out.append(it)
	out.sort_custom(func(x, y):   # quem começa com o que foi digitado vem primeiro
		var nx := _norm(str(x.get("title", ""))).begins_with(nq)
		var ny := _norm(str(y.get("title", ""))).begins_with(nq)
		if nx != ny:
			return nx
		return str(x.get("title", "")).naturalnocasecmp_to(str(y.get("title", ""))) < 0)
	return out


# ---- teclado da busca

func _busca_abrir() -> void:
	busca_open = true
	busca_sel = Vector2i(0, 1)
	_play("accept")


func _busca_fechar(ver: bool) -> void:
	busca_open = false
	cooldown = 0.2
	if ver and busca_txt.strip_edges() != "":
		_play("accept")
		_jogos_entrar("busca")
	else:
		_play("back")


func _busca_linhas() -> Array:
	var l: Array = []
	for r in BUSCA_TECLAS:
		l.append(r)
	return l


func _busca_input() -> void:
	# ◀▶▲▼ andam nas teclas; A digita; B apaga (com o campo vazio, fecha); Y ou Start mostram o resultado
	var d := _nav_dir()
	if d != hold_dir:
		hold_dir = d
		if d != Vector2i.ZERO:
			var rows := BUSCA_TECLAS.size() + 1
			busca_sel.y = wrapi(busca_sel.y + d.y, 0, rows)
			var cols := 3 if busca_sel.y == BUSCA_TECLAS.size() else 10
			busca_sel.x = wrapi(busca_sel.x + d.x, 0, cols) if d.x != 0 else mini(busca_sel.x, cols - 1)
			_play("tick")
	if Input.is_action_just_pressed("sky_accept"):
		if busca_sel.y < BUSCA_TECLAS.size():
			busca_txt += str(BUSCA_TECLAS[busca_sel.y])[busca_sel.x]
			_play("tick")
		else:
			match busca_sel.x:
				0:
					busca_txt += " "
				1:
					busca_txt = busca_txt.substr(0, maxi(0, busca_txt.length() - 1))
				2:
					_busca_fechar(true)
	elif Input.is_action_just_pressed("sky_back"):
		if busca_txt == "":
			_busca_fechar(false)
		else:
			busca_txt = busca_txt.substr(0, busca_txt.length() - 1)
			_play("back")
	elif Input.is_action_just_pressed("sky_menu"):
		_busca_fechar(true)


func _busca_tecla(ev: InputEventKey) -> bool:
	# teclado físico: letras e números digitam direto; Backspace apaga; Enter mostra; Esc fecha
	if not busca_open or not ev.pressed or ev.echo:
		return false
	match ev.keycode:
		KEY_BACKSPACE:
			busca_txt = busca_txt.substr(0, maxi(0, busca_txt.length() - 1))
			return true
		KEY_ENTER, KEY_KP_ENTER:
			_busca_fechar(true)
			return true
		KEY_ESCAPE:
			_busca_fechar(false)
			return true
	if ev.unicode >= 32 and ev.unicode < 0x2000:
		busca_txt += String.chr(ev.unicode).to_upper()
		return true
	return false


func _draw_busca(w: float, h: float) -> void:
	var e := busca_t * busca_t * (3.0 - 2.0 * busca_t)
	if e <= 0.0:
		return
	_cv.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.62 * e))
	var pw := minf(1080.0, w - 96.0)
	var ph := 440.0
	var p := Rect2((w - pw) / 2.0, (h - ph) / 2.0 + (1.0 - e) * 30.0, pw, ph)
	_rrect(Rect2(p.position + Vector2(0, 12), p.size), Color(0, 0, 0, 0.45 * e), 24)
	_rrect(p, Color(Color("0b1020"), 0.97 * e), 22, Color(accent, 0.55 * e), 1)
	_icon("search", Vector2(p.position.x + 44, p.position.y + 46), 26.0, Color(accent, e))
	_text("Buscar jogos", Vector2(p.position.x + 70, p.position.y + 55), 24, Color(WHITE, e), true)
	var res := _busca_resultado(busca_txt)
	var rt := ("%d resultado%s" % [res.size(), "" if res.size() == 1 else "s"]) if busca_txt.strip_edges() != "" else \
		"%d jogos em todas as plataformas" % jogos_todos.size()
	_text(rt, Vector2(p.position.x, p.position.y + 55), 15, Color(MUTED, e), false, p.size.x - 40, HORIZONTAL_ALIGNMENT_RIGHT)
	# campo de texto
	var campo := Rect2(p.position.x + 36, p.position.y + 82, p.size.x * 0.56 - 36, 50)
	_rrect(campo, Color(1, 1, 1, 0.07 * e), 14, Color(accent, 0.8 * e), 2)
	var cursor := "|" if fmod(t, 1.0) < 0.55 else " "
	_text((busca_txt if busca_txt != "" else "") + cursor, Vector2(campo.position.x + 18, campo.position.y + 33), 22,
		Color(WHITE, e), true, campo.size.x - 30)
	if busca_txt == "":
		_text("Digite o nome do jogo", Vector2(campo.position.x + 30, campo.position.y + 33), 19, Color(DIM, e))
	# teclas
	var kx := campo.position.x
	var ky := campo.end.y + 22.0
	var kw := (campo.size.x - 9 * 6.0) / 10.0
	var kh := 40.0
	for ry in BUSCA_TECLAS.size():
		var linha: String = BUSCA_TECLAS[ry]
		for cx in linha.length():
			var on := busca_sel == Vector2i(cx, ry)
			var kr := Rect2(kx + cx * (kw + 6.0), ky + ry * (kh + 6.0), kw, kh)
			_rrect(kr, Color(accent, e) if on else Color(1, 1, 1, 0.08 * e), 10)
			_text(linha[cx], Vector2(kr.position.x, kr.position.y + 27), 18,
				Color(Color("0a0f1c") if on else WHITE, e), true, kw, HORIZONTAL_ALIGNMENT_CENTER)
	var ly := ky + BUSCA_TECLAS.size() * (kh + 6.0)
	var esp := ["Espaço", "Apagar", "Ver resultado"]
	var bw := (campo.size.x - 12.0) / 3.0
	for k in 3:
		var on := busca_sel == Vector2i(k, BUSCA_TECLAS.size())
		var br := Rect2(kx + k * (bw + 6.0), ly, bw, kh)
		_rrect(br, Color(accent, e) if on else Color(1, 1, 1, 0.08 * e), 10)
		_text(esp[k], Vector2(br.position.x, br.position.y + 26), 16, Color(Color("0a0f1c") if on else WHITE, e), on,
			bw, HORIZONTAL_ALIGNMENT_CENTER)
	# prévia dos resultados à direita
	var rx := p.position.x + p.size.x * 0.56 + 28.0
	var rw := p.end.x - rx - 36.0
	var yy := p.position.y + 100.0
	for k in mini(res.size(), 6):
		var it: Dictionary = res[k]
		var cr := Rect2(rx, yy, 30, 40)
		if it.get("cover") is Texture2D:
			_draw_cover(it["cover"], cr, e)
		else:
			_rrect(cr, Color(Color(it.get("color", accent)).darkened(0.4), e), 5)
		var sid := str(it.get("game", {}).get("sys", ""))
		_text(_fit(str(it.get("title", "")), 17, rw - 110, true), Vector2(rx + 44, yy + 26), 17, Color(WHITE, e), true)
		_text(str(ROM_SYSTEMS[sid]["badge"]) if ROM_SYSTEMS.has(sid) else "SkyStation", Vector2(rx, yy + 26), 13,
			Color(MUTED, e), true, rw, HORIZONTAL_ALIGNMENT_RIGHT)
		yy += 48.0
	if res.size() > 6:
		_text("+ %d" % (res.size() - 6), Vector2(rx + 44, yy + 14), 15, Color(MUTED, e))
	_store_dicas([["A", "Digitar"], ["B", "Apagar"], ["Y", "Ver resultado"]], p.end.x - 36.0, p.end.y - 26.0, e)
