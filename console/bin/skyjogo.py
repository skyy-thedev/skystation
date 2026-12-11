"""SkyStation: base comum dos jogos autorais em pygame (Sky Dodge e Sky Snake, 11/dez/2026).

Tudo o que os dois jogos dividem fica aqui, para eles ficarem leves e iguais no jeito de jogar:
  - tela 1280x720 escalada pela placa de vídeo (SCALED), então o jogo desenha sempre no mesmo tamanho
    e roda liso na Vega 7 em qualquer TV;
  - controles: teclado e até 4 controles, com ações iguais para todos (direcional, analógico, A/B/X/Y,
    Start), e o segundo jogador no teclado (WASD) para testar dupla sem controle;
  - sons e músicas sintetizados na hora (sem arquivos de áudio e sem numpy); a música fica guardada em
    ~/.cache/skystation para abrir na hora da segunda vez;
  - partículas, textos que sobem, tremor de tela e brilho;
  - recordes e estatísticas em ~/skystation/saves/<jogo>.json (troca atômica: desligar não corrompe);
  - troféus: chama o sky-trofeus na hora em que o jogador bate a meta (o aviso e a foto saem durante o jogo).
"""
import array
import json
import math
import os
import random
import subprocess
import sys
import threading

import pygame

LW, LH = 1280, 720
HOME = os.path.expanduser("~")
SAVES = os.path.join(HOME, "skystation/saves")
CONF = os.path.join(HOME, ".config/skystation")
CACHE = os.path.join(HOME, ".cache/skystation")

WHITE = (238, 242, 255)
MUTED = (148, 163, 200)
DIM = (90, 104, 145)
CYAN = (79, 209, 255)
PINK = (244, 114, 182)
AMBER = (251, 191, 36)
GREEN = (74, 222, 128)
VIOLET = (167, 139, 250)
RED = (248, 113, 113)
BG = (6, 9, 24)


# ---------------------------------------------------------------- tela e fontes

def abrir_tela(titulo):
    pygame.mixer.pre_init(22050, -16, 1, 512)
    pygame.init()
    pygame.joystick.init()
    pygame.display.set_caption(titulo)
    janela = os.environ.get("SKY_JANELA") == "1"     # para testar no PC: SKY_JANELA=1 python3 main.py
    flags = pygame.SCALED | (0 if janela else pygame.FULLSCREEN)
    tela = None
    for tentativa in ({"vsync": 1}, {}):
        try:
            tela = pygame.display.set_mode((LW, LH), flags, **tentativa)
            break
        except pygame.error:
            continue
    if tela is None:
        tela = pygame.display.set_mode((LW, LH))
    pygame.mouse.set_visible(False)
    return tela


_fontes = {}


def fonte(tam, bold=True):
    k = (tam, bold)
    if k not in _fontes:
        try:
            _fontes[k] = pygame.font.SysFont("dejavusans", tam, bold=bold)
        except Exception:
            _fontes[k] = pygame.font.Font(None, int(tam * 1.4))
    return _fontes[k]


_txt_cache = {}


def render(txt, tam, cor, bold=True):
    k = (txt, tam, cor, bold)
    s = _txt_cache.get(k)
    if s is None:
        if len(_txt_cache) > 600:
            _txt_cache.clear()
        s = fonte(tam, bold).render(str(txt), True, cor)
        _txt_cache[k] = s
    return s


def texto(dst, txt, tam, cor, pos, ancora="center", bold=True, sombra=True, alpha=255):
    s = render(txt, tam, cor, bold)
    r = s.get_rect()
    setattr(r, ancora, (int(pos[0]), int(pos[1])))
    if sombra:
        sh = render(txt, tam, (0, 0, 0), bold)
        sh.set_alpha(min(140, alpha // 2) if alpha < 255 else 140)
        dst.blit(sh, r.move(2, 3))
    if alpha < 255:
        s.set_alpha(alpha)
        dst.blit(s, r)
        s.set_alpha(255)   # (None desligaria a transparência por pixel e o texto viraria um retângulo)
    else:
        dst.blit(s, r)
    return r


_paineis = {}


def painel(dst, rect, cor, alpha=200, raio=18, borda=None):
    """Retângulo arredondado translúcido (guardado em cache pelo tamanho)."""
    rect = pygame.Rect(rect)
    k = (rect.size, cor, alpha, raio, borda)
    s = _paineis.get(k)
    if s is None:
        s = pygame.Surface(rect.size, pygame.SRCALPHA)
        pygame.draw.rect(s, (*cor, alpha), s.get_rect(), border_radius=raio)
        if borda:
            pygame.draw.rect(s, borda, s.get_rect(), width=2, border_radius=raio)
        if len(_paineis) > 200:
            _paineis.clear()
        _paineis[k] = s
    dst.blit(s, rect.topleft)


_glows = {}


def glow(raio, cor, forca=1.0):
    """Sprite de brilho radial para desenhar com BLEND_ADD (raio arredondado em degraus para o cache)."""
    raio = max(2, int(raio))
    if raio > 24:
        raio = raio // 4 * 4
    k = (raio, cor, round(forca, 1))
    s = _glows.get(k)
    if s is None:
        s = pygame.Surface((raio * 2, raio * 2))
        s.fill((0, 0, 0))
        passos = min(raio, 48)
        for i in range(passos, 0, -1):
            f = i / passos
            a = (1 - f) ** 2 * forca
            c = tuple(min(255, int(cor[j] * a)) for j in range(3))
            pygame.draw.circle(s, c, (raio, raio), max(1, int(raio * f)))
        if len(_glows) > 400:
            _glows.clear()
        _glows[k] = s
    return s


def brilho(dst, pos, raio, cor, forca=1.0):
    g = glow(raio, cor, forca)
    dst.blit(g, (int(pos[0] - g.get_width() / 2), int(pos[1] - g.get_height() / 2)), special_flags=pygame.BLEND_ADD)


def mistura(a, b, k):
    k = max(0.0, min(1.0, k))
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


def fundo_gradiente(topo, base, nebulosas=(), semente=1):
    """Fundo do jogo pré-desenhado uma vez: degradê + nuvens de nebulosa (barato a cada quadro)."""
    s = pygame.Surface((LW, LH))
    for y in range(LH):
        pygame.draw.line(s, mistura(topo, base, y / (LH - 1)), (0, y), (LW, y))
    rnd = random.Random(semente)
    for cor in nebulosas:
        for _ in range(3):
            r = rnd.randint(180, 340)
            brilho(s, (rnd.randint(0, LW), rnd.randint(0, LH)), r, cor, 0.35)
    return s


def vinheta():
    s = pygame.Surface((LW, LH), pygame.SRCALPHA)
    for i in range(40):
        a = int(170 * ((40 - i) / 40) ** 2.4)
        pygame.draw.rect(s, (0, 0, 0, a), s.get_rect().inflate(-i * 18, -i * 10), width=10, border_radius=40)
    return s


# ---------------------------------------------------------------- controles

DIRS = {"up": (0, -1), "down": (0, 1), "left": (-1, 0), "right": (1, 0)}
TECLAS_P1 = {pygame.K_UP: "up", pygame.K_DOWN: "down", pygame.K_LEFT: "left", pygame.K_RIGHT: "right",
             pygame.K_RETURN: "a", pygame.K_KP_ENTER: "a", pygame.K_SPACE: "a", pygame.K_LSHIFT: "x",
             pygame.K_RSHIFT: "x", pygame.K_z: "x", pygame.K_BACKSPACE: "b", pygame.K_ESCAPE: "b",
             pygame.K_p: "start", pygame.K_TAB: "select"}
TECLAS_P2 = {pygame.K_w: "up", pygame.K_s: "down", pygame.K_a: "left", pygame.K_d: "right",
             pygame.K_f: "a", pygame.K_g: "x"}
BOTOES = {0: "a", 1: "b", 2: "x", 3: "y", 4: "lb", 5: "rb", 6: "select", 7: "start",
          11: "up", 12: "down", 13: "left", 14: "right"}


class Controles:
    """Junta teclado e controles. acoes() devolve [(jogador, acao)] do quadro; eixo(j) dá o movimento contínuo.

    Jogador 0 = setas/Enter + 1º controle. Jogador 1 = WASD + 2º controle (e assim por diante)."""

    def __init__(self):
        self.joys = {}        # instance_id -> Joystick
        self.ordem = []       # instance_ids na ordem em que ligaram
        self.eixo_dir = {}    # instance_id -> direção digital do analógico (para não repetir)
        self.fila = []

    def jogador_do_joy(self, iid):
        return self.ordem.index(iid) if iid in self.ordem else 0

    def n_controles(self):
        return len(self.ordem)

    def processar(self, ev):
        """Devolve False se a janela pediu para fechar."""
        if ev.type == pygame.QUIT:
            return False
        if ev.type == pygame.KEYDOWN:
            if ev.key in TECLAS_P1:
                self.fila.append((0, TECLAS_P1[ev.key]))
            elif ev.key in TECLAS_P2:
                self.fila.append((1, TECLAS_P2[ev.key]))
        elif ev.type == pygame.JOYDEVICEADDED:
            j = pygame.joystick.Joystick(ev.device_index)
            iid = j.get_instance_id()
            self.joys[iid] = j
            if iid not in self.ordem:
                self.ordem.append(iid)
        elif ev.type == pygame.JOYDEVICEREMOVED:
            self.joys.pop(ev.instance_id, None)
            if ev.instance_id in self.ordem:
                self.ordem.remove(ev.instance_id)
        elif ev.type == pygame.JOYBUTTONDOWN:
            a = BOTOES.get(ev.button)
            if a:
                self.fila.append((self.jogador_do_joy(ev.instance_id), a))
        elif ev.type == pygame.JOYHATMOTION:
            p = self.jogador_do_joy(ev.instance_id)
            hx, hy = ev.value
            if hx:
                self.fila.append((p, "right" if hx > 0 else "left"))
            elif hy:
                self.fila.append((p, "up" if hy > 0 else "down"))
        elif ev.type == pygame.JOYAXISMOTION and ev.axis in (0, 1):
            j = self.joys.get(ev.instance_id)
            if j:
                ax, ay = j.get_axis(0), j.get_axis(1) if j.get_numaxes() > 1 else 0.0
                d = None
                m = max(abs(ax), abs(ay))
                atual = self.eixo_dir.get(ev.instance_id)
                if m > (0.55 if atual is None else 0.35):
                    if abs(ax) > abs(ay):
                        d = "right" if ax > 0 else "left"
                    else:
                        d = "down" if ay > 0 else "up"
                if d and d != atual:
                    self.fila.append((self.jogador_do_joy(ev.instance_id), d))
                self.eixo_dir[ev.instance_id] = d
        return True

    def acoes(self):
        f, self.fila = self.fila, []
        return f

    def eixo(self, jog):
        """Movimento contínuo (x, y) de -1 a 1 do jogador: teclas, direcional e analógico."""
        k = pygame.key.get_pressed()
        x = y = 0.0
        if jog == 0:
            x += (k[pygame.K_RIGHT]) - (k[pygame.K_LEFT])
            y += (k[pygame.K_DOWN]) - (k[pygame.K_UP])
        if jog == 1 or (jog == 0 and self.modo_um_teclado):
            x += (k[pygame.K_d]) - (k[pygame.K_a])
            y += (k[pygame.K_s]) - (k[pygame.K_w])
        if jog < len(self.ordem):
            j = self.joys.get(self.ordem[jog])
            if j:
                if j.get_numhats():
                    hx, hy = j.get_hat(0)
                    x += hx
                    y -= hy
                for b, (dx, dy) in ((11, (0, -1)), (12, (0, 1)), (13, (-1, 0)), (14, (1, 0))):
                    if j.get_numbuttons() > b and j.get_button(b):
                        x += dx
                        y += dy
                if j.get_numaxes() >= 2:
                    ax, ay = j.get_axis(0), j.get_axis(1)
                    if math.hypot(ax, ay) > 0.22:
                        x += ax
                        y += ay
        return max(-1.0, min(1.0, x)), max(-1.0, min(1.0, y))

    modo_um_teclado = True     # com um jogador só, WASD também move o jogador 1

    def segurando(self, jog, acao):
        """Botão de ação seguro (para o dash do Dodge, por exemplo)."""
        k = pygame.key.get_pressed()
        if jog == 0:
            for tecla, a in TECLAS_P1.items():
                if a == acao and k[tecla]:
                    return True
        if jog == 1:
            for tecla, a in TECLAS_P2.items():
                if a == acao and k[tecla]:
                    return True
        if jog < len(self.ordem):
            j = self.joys.get(self.ordem[jog])
            if j:
                for b, a in BOTOES.items():
                    if a == acao and j.get_numbuttons() > b and j.get_button(b):
                        return True
        return False


# ---------------------------------------------------------------- som sintetizado

RATE = 22050


def _onda(tipo, fase):
    if tipo == "sine":
        return math.sin(fase * 2 * math.pi)
    if tipo == "tri":
        p = fase % 1.0
        return 4 * p - 1 if p < 0.5 else 3 - 4 * p
    if tipo == "saw":
        return 2 * (fase % 1.0) - 1
    if tipo == "pulse":
        return 1.0 if fase % 1.0 < 0.25 else -1.0
    return 1.0 if fase % 1.0 < 0.5 else -1.0      # square


def sintetizar(partes, dur=None):
    """partes: lista de dicts {f0, f1, dur, onda, vol, inicio, ataque}; devolve amostras float."""
    total = dur or max(p.get("inicio", 0) + p["dur"] for p in partes)
    n = int(total * RATE)
    buf = [0.0] * n
    rnd = random.Random(3)
    for p in partes:
        i0 = int(p.get("inicio", 0) * RATE)
        m = int(p["dur"] * RATE)
        f0, f1 = p.get("f0", 440), p.get("f1", p.get("f0", 440))
        vol, onda = p.get("vol", 0.4), p.get("onda", "square")
        ataque = max(1, int(p.get("ataque", 0.005) * RATE))
        fase = 0.0
        ruido, ruido_t = 0.0, 0
        passo_ruido = max(1, int(RATE / max(50, f0)))
        for i in range(m):
            k = i / m
            f = f0 + (f1 - f0) * k
            env = min(1.0, i / ataque) * (1 - k) ** p.get("curva", 1.6)
            if onda == "noise":
                if ruido_t <= 0:
                    ruido = rnd.uniform(-1, 1)
                    ruido_t = passo_ruido if f1 == f0 else max(1, int(RATE / max(50, f)))
                ruido_t -= 1
                v = ruido
            else:
                fase += f / RATE
                v = _onda(onda, fase)
            j = i0 + i
            if j < n:
                buf[j] += v * vol * env
    return buf


def para_sound(buf):
    canais = (pygame.mixer.get_init() or (RATE, -16, 1))[2]
    a = array.array("h", (int(max(-1.0, min(1.0, v)) * 30000) for v in buf))
    if canais == 2:
        b = array.array("h", bytes(len(a) * 4))
        b[0::2] = a
        b[1::2] = a
        a = b
    return pygame.mixer.Sound(buffer=a.tobytes())


NOTAS = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0, "A#": 1, "B": 2}


def nota(n):
    """'A4' -> 440 Hz; None/'-' = pausa."""
    if not n or n == "-":
        return 0
    nome, oit = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((NOTAS[nome] + (oit - 4) * 12) / 12)


class Audio:
    """Efeitos e música de um jogo. Tudo opcional: sem placa de som o jogo roda mudo."""

    def __init__(self, jogo, efeitos):
        self.ok = False
        self.jogo = jogo
        self.sons = {}
        self.musica = None
        self.canal_musica = None
        cfg = ler_json(os.path.join(CONF, "jogos-autorais.json"), {})
        self.musica_on = bool(cfg.get("musica", True))
        self.efeitos_on = bool(cfg.get("efeitos", True))
        try:
            if not pygame.mixer.get_init():
                pygame.mixer.init(22050, -16, 1, 512)
            pygame.mixer.set_num_channels(16)
            pygame.mixer.set_reserved(1)
            self.canal_musica = pygame.mixer.Channel(0)
            self.ok = True
        except pygame.error:
            return
        for nome, partes in efeitos.items():
            try:
                self.sons[nome] = para_sound(sintetizar(partes))
            except Exception:
                pass

    def tocar(self, nome, vol=1.0):
        if self.ok and self.efeitos_on and nome in self.sons:
            s = self.sons[nome]
            s.set_volume(vol)
            s.play()

    def preparar_musica(self, compor, versao=1):
        """compor() -> amostras; roda numa thread e guarda em cache para a próxima vez."""
        if not self.ok:
            return

        def trabalho():
            arq = os.path.join(CACHE, f"{self.jogo}-musica-v{versao}.raw")
            dados = None
            try:
                with open(arq, "rb") as f:
                    dados = f.read()
            except OSError:
                pass
            if not dados:
                buf = compor()
                a = array.array("h", (int(max(-1.0, min(1.0, v)) * 30000) for v in buf))
                dados = a.tobytes()
                try:
                    os.makedirs(CACHE, exist_ok=True)
                    with open(arq + ".tmp", "wb") as f:
                        f.write(dados)
                    os.replace(arq + ".tmp", arq)
                except OSError:
                    pass
            try:
                if (pygame.mixer.get_init() or (0, 0, 1))[2] == 2:
                    a = array.array("h")
                    a.frombytes(dados)
                    b = array.array("h", bytes(len(a) * 4))
                    b[0::2] = a
                    b[1::2] = a
                    dados = b.tobytes()
                self.musica = pygame.mixer.Sound(buffer=dados)
                self.musica.set_volume(0.55)
                if self.musica_on:
                    self.canal_musica.play(self.musica, loops=-1, fade_ms=1200)
            except pygame.error:
                pass

        threading.Thread(target=trabalho, daemon=True).start()

    def volume_musica(self, v):
        if self.musica:
            self.musica.set_volume(v)

    def alternar(self, qual):
        if qual == "musica":
            self.musica_on = not self.musica_on
            if self.canal_musica and self.musica:
                if self.musica_on:
                    self.canal_musica.play(self.musica, loops=-1, fade_ms=600)
                else:
                    self.canal_musica.stop()
        else:
            self.efeitos_on = not self.efeitos_on
        cfg = ler_json(os.path.join(CONF, "jogos-autorais.json"), {})
        cfg.update({"musica": self.musica_on, "efeitos": self.efeitos_on})
        gravar_json(os.path.join(CONF, "jogos-autorais.json"), cfg)


def compor_loop(bpm, compassos, baixo, arpejo, melodia=None, bateria=True, timbre_mel="pulse"):
    """Música em loop simples: baixo (1 nota por tempo), arpejo em semicolcheias, melodia opcional
    (1 nota por colcheia) e bateria de ruído. As listas se repetem até completar os compassos."""
    tempo = 60.0 / bpm
    total = compassos * 4 * tempo
    partes = []
    n_tempos = compassos * 4
    for i in range(n_tempos):
        f = nota(baixo[i % len(baixo)])
        if f:
            partes.append({"f0": f, "dur": tempo * 0.95, "onda": "tri", "vol": 0.32, "inicio": i * tempo, "curva": 0.6})
        if bateria:
            if i % 2 == 0:
                partes.append({"f0": 140, "f1": 40, "dur": 0.16, "onda": "sine", "vol": 0.55, "inicio": i * tempo, "curva": 1.2})
            else:
                partes.append({"f0": 2500, "dur": 0.12, "onda": "noise", "vol": 0.16, "inicio": i * tempo, "curva": 2.5})
            partes.append({"f0": 9000, "dur": 0.035, "onda": "noise", "vol": 0.05, "inicio": i * tempo + tempo / 2})
    for i in range(n_tempos * 4):
        f = nota(arpejo[i % len(arpejo)])
        if f:
            partes.append({"f0": f, "dur": tempo / 4 * 0.9, "onda": "square", "vol": 0.06, "inicio": i * tempo / 4, "curva": 2.0})
    if melodia:
        for i in range(n_tempos * 2):
            f = nota(melodia[i % len(melodia)])
            if f:
                partes.append({"f0": f, "dur": tempo / 2 * 0.95, "onda": timbre_mel, "vol": 0.09,
                               "inicio": i * tempo / 2, "curva": 0.9, "ataque": 0.01})
    buf = sintetizar(partes, total)
    # sem estalo na emenda do loop
    m = int(0.01 * RATE)
    for i in range(m):
        buf[i] *= i / m
        buf[-1 - i] *= i / m
    pico = max(1e-6, max(abs(v) for v in buf))
    return [v * 0.8 / pico for v in buf] if pico > 0.8 else buf


# ---------------------------------------------------------------- efeitos visuais

class Particulas:
    def __init__(self, maximo=700):
        self.p = []
        self.maximo = maximo
        self.rnd = random.Random()

    def explosao(self, x, y, cor, n=24, vel=320, vida=0.7, tam=4, gravidade=0.0):
        for _ in range(n):
            a = self.rnd.uniform(0, math.tau)
            v = self.rnd.uniform(0.25, 1.0) * vel
            self.add(x, y, math.cos(a) * v, math.sin(a) * v, vida * self.rnd.uniform(0.6, 1.2), cor,
                     tam * self.rnd.uniform(0.6, 1.3), gravidade)

    def add(self, x, y, vx, vy, vida, cor, tam, gravidade=0.0):
        if len(self.p) < self.maximo:
            self.p.append([x, y, vx, vy, vida, vida, cor, tam, gravidade])

    def atualizar(self, dt):
        vivos = []
        for q in self.p:
            q[4] -= dt
            if q[4] > 0:
                q[0] += q[2] * dt
                q[1] += q[3] * dt
                q[2] *= 0.985
                q[3] = q[3] * 0.985 + q[8] * dt
                vivos.append(q)
        self.p = vivos

    def desenhar(self, dst, ox=0, oy=0):
        for x, y, _, _, vida, vmax, cor, tam, _ in self.p:
            k = vida / vmax
            r = tam * (0.4 + 0.6 * k)
            brilho(dst, (x + ox, y + oy), r * 3, cor, k)
            if r >= 1.5:
                pygame.draw.circle(dst, mistura(cor, WHITE, 0.5 * k), (int(x + ox), int(y + oy)), int(r * 0.6))


class Textos:
    """Textos que sobem e somem (+10, Por um triz!, x3...)."""

    def __init__(self):
        self.t = []

    def add(self, x, y, txt, cor, tam=26, vida=0.9):
        self.t.append([x, y, txt, cor, tam, vida, vida])

    def atualizar(self, dt):
        for q in self.t:
            q[1] -= 60 * dt
            q[5] -= dt
        self.t = [q for q in self.t if q[5] > 0]

    def desenhar(self, dst, ox=0, oy=0):
        for x, y, txt, cor, tam, vida, vmax in self.t:
            k = vida / vmax
            texto(dst, txt, tam, cor, (x + ox, y + oy), alpha=int(255 * min(1, k * 2)))


class Tremor:
    def __init__(self):
        self.forca = 0.0
        self.rnd = random.Random()

    def chacoalhar(self, f):
        self.forca = max(self.forca, f)

    def offset(self, dt):
        self.forca = max(0.0, self.forca - dt * 40)
        if self.forca <= 0.2:
            return 0, 0
        return self.rnd.uniform(-1, 1) * self.forca, self.rnd.uniform(-1, 1) * self.forca


class Aviso:
    """Faixa no alto da tela (troféu ganho, fase nova...)."""

    def __init__(self):
        self.fila = []
        self.atual = None
        self.t = 0.0

    def mostrar(self, titulo, sub="", cor=AMBER, icone="trofeu"):
        self.fila.append((titulo, sub, cor, icone))

    def desenhar(self, dst, dt):
        if self.atual is None and self.fila:
            self.atual = self.fila.pop(0)
            self.t = 0.0
        if self.atual is None:
            return
        self.t += dt
        dur = 3.4
        if self.t > dur:
            self.atual = None
            return
        titulo, sub, cor, icone = self.atual
        e = min(1.0, self.t / 0.3, (dur - self.t) / 0.3)
        e = e * e * (3 - 2 * e)
        w = 470
        r = pygame.Rect(LW // 2 - w // 2, int(-80 + 186 * e), w, 70)
        painel(dst, r, (10, 14, 32), 225, 16, (*cor, 160))
        cx, cy = r.x + 40, r.centery
        if icone == "trofeu":
            pygame.draw.polygon(dst, cor, [(cx - 13, cy - 16), (cx + 13, cy - 16), (cx + 9, cy + 2), (cx - 9, cy + 2)])
            pygame.draw.rect(dst, cor, (cx - 3, cy + 2, 6, 8))
            pygame.draw.rect(dst, cor, (cx - 10, cy + 10, 20, 5), border_radius=2)
        else:
            estrela(dst, (cx, cy), 17, cor)
        brilho(dst, (cx, cy), 40, cor, 0.5)
        texto(dst, titulo, 22, WHITE, (r.x + 72, cy - 11), "midleft")
        if sub:
            texto(dst, sub, 16, MUTED, (r.x + 72, cy + 14), "midleft", bold=False)


def estrela(dst, centro, raio, cor, pontas=5, interno=0.45, giro=-math.pi / 2):
    cx, cy = centro
    pts = []
    for k in range(pontas * 2):
        a = giro + k * math.pi / pontas
        r = raio if k % 2 == 0 else raio * interno
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    pygame.draw.polygon(dst, cor, pts)


class Fundo:
    """Estrelas em 3 camadas (paralaxe), movendo para baixo ou parado."""

    def __init__(self, n=160, semente=5):
        rnd = random.Random(semente)
        self.e = [(rnd.random() * LW, rnd.random() * LH, rnd.choice((1, 1, 1, 2, 2, 3)), rnd.random() * 6.28)
                  for _ in range(n)]
        self.y = 0.0

    def desenhar(self, dst, dt, vel=40.0, t=0.0, cor=(150, 170, 220)):
        self.y += vel * dt
        for x, y, c, fase in self.e:
            yy = (y + self.y * c * 0.5) % LH
            b = 0.55 + 0.45 * math.sin(t * 2 + fase)
            col = tuple(int(v * (0.4 + 0.2 * c) * b) for v in cor)
            if c == 1:
                dst.set_at((int(x), int(yy)), col)
            else:
                pygame.draw.circle(dst, col, (int(x), int(yy)), c - 1 if c > 2 else 1)
                if c == 3 and vel > 300:
                    pygame.draw.line(dst, col, (int(x), int(yy)), (int(x), int(yy - vel * 0.02)), 1)


# ---------------------------------------------------------------- telas de menu

def menu_vertical(dst, itens, sel, x, y, larg=420, alt=54, cor=CYAN, t=0.0, ancora="center"):
    """itens: [(rotulo, detalhe)]; desenha a lista com o item escolhido destacado."""
    for i, (rot, det) in enumerate(itens):
        r = pygame.Rect(0, 0, larg, alt - 8)
        r.midtop = (x, y + i * alt) if ancora == "center" else (x + larg // 2, y + i * alt)
        if i == sel:
            pulso = 0.5 + 0.5 * math.sin(t * 5)
            brilho(dst, r.center, larg * 0.45, cor, 0.25 + 0.1 * pulso)
            painel(dst, r, (14, 20, 44), 235, 14, (*cor, 220))
            pygame.draw.polygon(dst, cor, [(r.x + 18, r.centery - 8), (r.x + 30, r.centery), (r.x + 18, r.centery + 8)])
            texto(dst, rot, 24, WHITE, (r.x + 44, r.centery), "midleft")
        else:
            painel(dst, r, (10, 14, 32), 150, 14)
            texto(dst, rot, 22, MUTED, (r.x + 44, r.centery), "midleft")
        if det:
            texto(dst, det, 17, cor if i == sel else DIM, (r.right - 18, r.centery), "midright", bold=False)


def dica_botoes(dst, pares, y=LH - 30):
    """Linha de dicas no rodapé: [('A', 'escolher'), ('B', 'voltar')]."""
    cores = {"A": GREEN, "B": RED, "X": CYAN, "Y": AMBER, "START": WHITE, "LB": WHITE, "RB": WHITE}
    larguras = []
    for b, t in pares:
        larguras.append(28 + 8 + render(t, 18, MUTED, False).get_width() + 28)
    x = LW // 2 - sum(larguras) // 2
    for (b, t), w in zip(pares, larguras):
        c = cores.get(b, WHITE)
        bw = max(28, render(b, 14, BG).get_width() + 14)
        r = pygame.Rect(x, y - 14, bw, 28)
        pygame.draw.rect(dst, c, r, border_radius=14)
        texto(dst, b, 14, BG, r.center, sombra=False)
        texto(dst, t, 18, MUTED, (r.right + 8, y), "midleft", bold=False, sombra=False)
        x += w + max(0, bw - 28)


# ---------------------------------------------------------------- saves e troféus

def ler_json(path, padrao):
    try:
        with open(path) as f:
            d = json.load(f)
        return d if isinstance(d, type(padrao)) else padrao
    except (OSError, ValueError):
        return padrao


def gravar_json(path, d):
    try:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path + ".tmp", "w") as f:
            json.dump(d, f, ensure_ascii=False)
        os.replace(path + ".tmp", path)   # troca atômica: desligar no meio não corrompe o recorde
    except OSError:
        pass


class Save:
    """~/skystation/saves/<jogo>.json: {"recordes": {modo: pontos}, "stats": {...}}.
    Os troféus dos jogos (sky-trofeus) leem as mesmas estatísticas."""

    def __init__(self, jogo):
        self.path = os.path.join(SAVES, jogo + ".json")
        self.d = ler_json(self.path, {})
        self.d.setdefault("recordes", {})
        self.d.setdefault("stats", {})

    def recorde(self, modo):
        return int(self.d["recordes"].get(modo, 0))

    def novo_recorde(self, modo, pontos):
        if pontos > self.recorde(modo):
            self.d["recordes"][modo] = int(pontos)
            return True
        return False

    def stat(self, k, padrao=0):
        return self.d["stats"].get(k, padrao)

    def somar(self, k, v):
        self.d["stats"][k] = self.d["stats"].get(k, 0) + v

    def maximo(self, k, v):
        """Guarda o maior valor; True se bateu o anterior."""
        if v > self.d["stats"].get(k, 0):
            self.d["stats"][k] = v
            return True
        return False

    def gravar(self):
        gravar_json(self.path, self.d)


def _sky_trofeus():
    for p in ("/opt/skystation/bin/sky-trofeus",
              os.path.join(os.path.dirname(os.path.abspath(__file__)), "sky-trofeus")):
        if os.path.exists(p):
            return p
    return None


class Trofeus:
    """Pede ao sky-trofeus para conferir (numa thread, sem travar o jogo) e mostra o aviso no jogo."""

    def __init__(self, aviso):
        self.aviso = aviso
        self.rodando = False
        self.de_novo = False

    def conferir(self):
        prog = _sky_trofeus()
        if not prog:
            return
        if self.rodando:
            self.de_novo = True
            return
        self.rodando = True

        def trabalho():
            while True:
                self.de_novo = False
                try:
                    out = subprocess.run([sys.executable, prog, "conferir"], capture_output=True, text=True,
                                         timeout=20).stdout
                    novos = json.loads(out.strip().splitlines()[-1]).get("novos", []) if out.strip() else []
                except (OSError, ValueError, IndexError, subprocess.SubprocessError):
                    novos = []
                for n in novos:
                    self.aviso.mostrar("Troféu desbloqueado", n, AMBER)
                if not self.de_novo:
                    break
            self.rodando = False

        threading.Thread(target=trabalho, daemon=True).start()
