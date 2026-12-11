"""Sky Dodge 2.0: jogo autoral do SkyStation (reformulado em 11/dez/2026).

Pilote a nave entre meteoros, cometas, minas e raios. Cada 30 segundos você entra num setor novo, mais
rápido e com perigos novos. Colete cristais para subir o multiplicador, passe raspando para ganhar o
bônus "Por um triz" e use o impulso (A ou X) para atravessar o perigo sem levar dano.

Modos: Arcade (3 escudos), Um toque (sem escudos, pontos x1,5) e Dupla (dois jogadores, um resgata o
outro juntando cristais).

  Mover:      direcional / analógico / setas (Jogador 2: WASD)
  Impulso:    A ou X / Shift   (Jogador 2: G)
  Pausa:      Start / P / B / Esc
Recordes e estatísticas em ~/skystation/saves/sky-dodge.json; os troféus do jogo aparecem em Troféus.
"""
import math
import os
import random
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.normpath(os.path.join(_aqui, "../../bin")))
sys.path.insert(1, "/opt/skystation/bin")

import pygame  # noqa: E402

import skyjogo as sj  # noqa: E402
from skyjogo import AMBER, CYAN, DIM, GREEN, LH, LW, MUTED, PINK, RED, VIOLET, WHITE  # noqa: E402

DURACAO_SETOR = 30.0
SETORES = [
    {"nome": "Cinturão de Órion", "topo": (6, 9, 24), "base": (20, 16, 52), "neb": [(70, 40, 150), (20, 80, 150)],
     "tipos": {"meteoro": 1.0}, "intervalo": 0.55, "estrelas": (150, 170, 230)},
    {"nome": "Chuva de cometas", "topo": (3, 12, 28), "base": (8, 38, 64), "neb": [(20, 130, 170), (40, 60, 170)],
     "tipos": {"meteoro": 0.6, "cometa": 0.25, "veloz": 0.2}, "intervalo": 0.46, "estrelas": (150, 220, 240)},
    {"nome": "Campo minado", "topo": (18, 5, 22), "base": (50, 12, 42), "neb": [(170, 40, 110), (90, 30, 150)],
     "tipos": {"meteoro": 0.6, "veloz": 0.2, "mina": 0.2}, "intervalo": 0.42, "estrelas": (240, 170, 220)},
    {"nome": "Corredor de raios", "topo": (3, 16, 14), "base": (8, 44, 36), "neb": [(30, 160, 110), (20, 90, 130)],
     "tipos": {"meteoro": 0.55, "cometa": 0.2, "veloz": 0.2, "laser": 0.12}, "intervalo": 0.38,
     "estrelas": (170, 240, 210)},
    {"nome": "Tempestade solar", "topo": (26, 9, 4), "base": (72, 26, 10), "neb": [(210, 90, 20), (170, 40, 20)],
     "tipos": {"meteoro": 0.5, "cometa": 0.2, "veloz": 0.25, "mina": 0.12, "laser": 0.1}, "intervalo": 0.33,
     "estrelas": (255, 210, 160)},
    {"nome": "Vazio profundo", "topo": (2, 2, 8), "base": (16, 10, 34), "neb": [(90, 50, 170), (30, 30, 100)],
     "tipos": {"meteoro": 0.5, "cometa": 0.2, "veloz": 0.25, "mina": 0.14, "laser": 0.12}, "intervalo": 0.30,
     "estrelas": (200, 190, 255)},
]
MODOS = [("arcade", "Arcade", "3 escudos"), ("umtoque", "Um toque", "sem escudos, pontos x1,5"),
         ("dupla", "Dupla", "2 jogadores")]
CORES_NAVE = [CYAN, PINK]
ITENS = {
    "cristal": ("Cristal", "sobe o multiplicador", CYAN),
    "escudo": ("Escudo", "+1 proteção", GREEN),
    "ima": ("Ímã", "puxa os cristais", AMBER),
    "lento": ("Câmera lenta", "o espaço desacelera", VIOLET),
    "pulso": ("Pulso", "limpa a tela", PINK),
}

EFEITOS = {
    "cristal": [{"f0": 1320, "f1": 1760, "dur": 0.09, "onda": "sine", "vol": 0.35},
                {"f0": 1760, "f1": 2350, "dur": 0.12, "onda": "sine", "vol": 0.25, "inicio": 0.05}],
    "triz": [{"f0": 880, "f1": 1320, "dur": 0.1, "onda": "pulse", "vol": 0.22},
             {"f0": 1320, "dur": 0.1, "onda": "pulse", "vol": 0.18, "inicio": 0.08}],
    "dash": [{"f0": 2000, "f1": 300, "dur": 0.25, "onda": "noise", "vol": 0.3, "curva": 1.2},
             {"f0": 300, "f1": 900, "dur": 0.18, "onda": "saw", "vol": 0.12}],
    "hit": [{"f0": 600, "f1": 80, "dur": 0.35, "onda": "square", "vol": 0.3},
            {"f0": 900, "f1": 200, "dur": 0.3, "onda": "noise", "vol": 0.35}],
    "explosao": [{"f0": 700, "f1": 60, "dur": 0.9, "onda": "noise", "vol": 0.55, "curva": 1.3},
                 {"f0": 180, "f1": 30, "dur": 0.7, "onda": "sine", "vol": 0.6}],
    "mina": [{"f0": 400, "f1": 50, "dur": 0.45, "onda": "noise", "vol": 0.35}],
    "item": [{"f0": 523, "dur": 0.08, "onda": "tri", "vol": 0.35}, {"f0": 659, "dur": 0.08, "onda": "tri", "vol": 0.35, "inicio": 0.07},
             {"f0": 784, "dur": 0.08, "onda": "tri", "vol": 0.35, "inicio": 0.14}, {"f0": 1047, "dur": 0.2, "onda": "tri", "vol": 0.35, "inicio": 0.21}],
    "pulso": [{"f0": 80, "f1": 900, "dur": 0.5, "onda": "saw", "vol": 0.25}, {"f0": 3000, "f1": 200, "dur": 0.6, "onda": "noise", "vol": 0.3}],
    "setor": [{"f0": f, "dur": 0.14, "onda": "pulse", "vol": 0.2, "inicio": i * 0.09} for i, f in enumerate((392, 523, 659, 784, 1047))],
    "laser_aviso": [{"f0": 220, "f1": 260, "dur": 0.2, "onda": "pulse", "vol": 0.15}],
    "laser": [{"f0": 140, "f1": 90, "dur": 0.5, "onda": "saw", "vol": 0.22, "curva": 0.8},
              {"f0": 5000, "dur": 0.4, "onda": "noise", "vol": 0.08}],
    "menu": [{"f0": 660, "dur": 0.05, "onda": "square", "vol": 0.12}],
    "ok": [{"f0": 660, "dur": 0.06, "onda": "square", "vol": 0.15}, {"f0": 990, "dur": 0.1, "onda": "square", "vol": 0.15, "inicio": 0.06}],
    "voltar": [{"f0": 500, "f1": 300, "dur": 0.1, "onda": "square", "vol": 0.12}],
    "reviver": [{"f0": f, "dur": 0.16, "onda": "tri", "vol": 0.35, "inicio": i * 0.1} for i, f in enumerate((523, 659, 784, 1047, 1319))],
}


def compor_musica():
    acordes = [("A2", ["A4", "C5", "E5", "C5"]), ("F2", ["F4", "A4", "C5", "A4"]),
               ("C3", ["C5", "E5", "G5", "E5"]), ("G2", ["G4", "B4", "D5", "B4"])]
    baixo, arp = [], []
    for b, notas in acordes:
        baixo += [b, b, b.replace("2", "3") if "2" in b else b, b]
        arp += notas * 4
    mel = ("E5 - E5 D5 C5 - A4 - "
           "C5 - C5 D5 E5 - - - "
           "G5 - E5 - D5 C5 D5 - "
           "B4 - D5 - G5 - - - "
           "A5 - G5 E5 - E5 D5 C5 "
           "A4 - C5 - F5 - E5 - "
           "E5 - G5 - C6 - B5 G5 "
           "D5 - B4 - G4 - - -").split()
    return sj.compor_loop(132, 8, baixo, arp, mel)


# ---------------------------------------------------------------- objetos

class Nave:
    def __init__(self, idx, x, escudos):
        self.idx = idx
        self.cor = CORES_NAVE[idx % 2]
        self.x, self.y = x, LH - 110.0
        self.vx = self.vy = 0.0
        self.escudos = escudos
        self.vivo = True
        self.invul = 1.0
        self.dash = 0.0
        self.dash_cd = 0.0
        self.dash_dir = (0.0, -1.0)
        self.rastro = []

    def atualizar(self, dt, ix, iy):
        alvo_vx, alvo_vy = ix * 560, iy * 460
        k = min(1.0, dt * 14)
        self.vx += (alvo_vx - self.vx) * k
        self.vy += (alvo_vy - self.vy) * k
        if self.dash > 0:
            self.dash -= dt
            self.x += self.dash_dir[0] * 1500 * dt
            self.y += self.dash_dir[1] * 1500 * dt
        self.x += self.vx * dt
        self.y += self.vy * dt
        self.x = max(24, min(LW - 24, self.x))
        self.y = max(300, min(LH - 40, self.y))
        self.invul = max(0.0, self.invul - dt)
        self.dash_cd = max(0.0, self.dash_cd - dt)
        self.rastro.append((self.x, self.y + 16))
        if len(self.rastro) > 14:
            self.rastro.pop(0)

    def impulso(self, ix, iy):
        if self.dash_cd > 0 or not self.vivo:
            return False
        m = math.hypot(ix, iy)
        self.dash_dir = (ix / m, iy / m) if m > 0.2 else (0.0, -1.0)
        self.dash = 0.14
        self.dash_cd = 1.1
        return True

    @property
    def protegida(self):
        return self.invul > 0 or self.dash > 0

    def desenhar(self, dst, t, ox, oy):
        if not self.vivo:
            return
        x, y = self.x + ox, self.y + oy
        # rastro do motor
        for i, (rx, ry) in enumerate(self.rastro):
            k = (i + 1) / len(self.rastro)
            sj.brilho(dst, (rx + ox, ry + oy + (len(self.rastro) - i) * 3), 10 + 10 * k, self.cor, 0.35 * k)
        if self.invul > 0 and self.dash <= 0 and int(t * 16) % 2 == 0:
            return
        incl = max(-1.0, min(1.0, self.vx / 560))
        asa_e = 26 * (1 - 0.35 * max(0, incl))
        asa_d = 26 * (1 - 0.35 * max(0, -incl))
        sj.brilho(dst, (x, y), 70, self.cor, 0.45)
        chama = 14 + 7 * math.sin(t * 40 + self.idx) + (14 if self.dash > 0 else 0) + max(0, -self.vy / 40)
        pygame.draw.polygon(dst, AMBER, [(x - 9, y + 16), (x + 9, y + 16), (x, y + 16 + chama)])
        pygame.draw.polygon(dst, WHITE, [(x - 4, y + 16), (x + 4, y + 16), (x, y + 16 + chama * 0.55)])
        corpo_esc = sj.mistura(self.cor, (10, 14, 40), 0.55)
        pygame.draw.polygon(dst, corpo_esc, [(x, y - 30), (x - asa_e, y + 18), (x, y + 10), (x + asa_d, y + 18)])
        pygame.draw.polygon(dst, self.cor, [(x, y - 30), (x - asa_e * 0.8, y + 14), (x, y + 6), (x + asa_d * 0.8, y + 14)])
        pygame.draw.polygon(dst, sj.mistura(self.cor, WHITE, 0.5), [(x, y - 30), (x - 5, y - 2), (x, y + 6)])
        pygame.draw.ellipse(dst, (14, 22, 50), (x - 5, y - 14, 10, 16))
        pygame.draw.ellipse(dst, WHITE, (x - 3, y - 12, 4, 7))
        if self.escudos > 0:
            a = 0.35 + 0.15 * math.sin(t * 4)
            pygame.draw.circle(dst, sj.mistura((0, 0, 0), GREEN, a), (int(x), int(y)), 38, 2)
        if self.dash > 0:
            sj.brilho(dst, (x, y), 60, WHITE, 0.6)


class Perigo:
    __slots__ = ("tipo", "x", "y", "vx", "vy", "r", "ang", "vang", "forma", "t", "x0", "amp", "freq", "aviso",
                 "ativo", "fuso", "triz", "morto", "cor")

    def __init__(self, tipo, **kw):
        self.tipo = tipo
        self.x = self.y = self.vx = self.vy = 0.0
        self.r = 20.0
        self.ang = self.vang = 0.0
        self.forma = []
        self.t = 0.0
        self.x0 = self.amp = self.freq = 0.0
        self.aviso = self.ativo = 0.0
        self.fuso = 0.0
        self.triz = False
        self.morto = False
        self.cor = (150, 110, 80)
        for k, v in kw.items():
            setattr(self, k, v)


class Item:
    __slots__ = ("tipo", "x", "y", "vy", "t", "pego")

    def __init__(self, tipo, x):
        self.tipo, self.x, self.y, self.vy, self.t, self.pego = tipo, x, -20.0, 150.0, 0.0, False


def desenhar_item(dst, tipo, x, y, t, esc=1.0):
    cor = ITENS[tipo][2]
    sj.brilho(dst, (x, y), 34 * esc, cor, 0.6 + 0.2 * math.sin(t * 6))
    if tipo == "cristal":
        h, w = 15 * esc, 10 * esc
        a = math.sin(t * 3) * 0.6
        w2 = w * abs(math.cos(a)) + 2
        pygame.draw.polygon(dst, cor, [(x, y - h), (x + w2, y), (x, y + h), (x - w2, y)])
        pygame.draw.polygon(dst, WHITE, [(x, y - h), (x + w2 * 0.4, y), (x, y + h * 0.2)])
    else:
        pygame.draw.circle(dst, (12, 16, 36), (int(x), int(y)), int(17 * esc))
        pygame.draw.circle(dst, cor, (int(x), int(y)), int(17 * esc), 3)
        if tipo == "escudo":
            pts = [(x, y - 9 * esc), (x + 8 * esc, y - 5 * esc), (x + 6 * esc, y + 5 * esc), (x, y + 10 * esc),
                   (x - 6 * esc, y + 5 * esc), (x - 8 * esc, y - 5 * esc)]
            pygame.draw.polygon(dst, cor, pts)
        elif tipo == "ima":
            pygame.draw.arc(dst, cor, (x - 8 * esc, y - 9 * esc, 16 * esc, 16 * esc), 0, math.pi, int(4 * esc))
            pygame.draw.rect(dst, cor, (x - 8 * esc, y - 2 * esc, 4 * esc, 9 * esc))
            pygame.draw.rect(dst, cor, (x + 4 * esc, y - 2 * esc, 4 * esc, 9 * esc))
            pygame.draw.rect(dst, WHITE, (x - 8 * esc, y + 5 * esc, 4 * esc, 3 * esc))
            pygame.draw.rect(dst, WHITE, (x + 4 * esc, y + 5 * esc, 4 * esc, 3 * esc))
        elif tipo == "lento":
            pygame.draw.circle(dst, cor, (int(x), int(y)), int(9 * esc), 2)
            pygame.draw.line(dst, cor, (x, y), (x, y - 6 * esc), 2)
            pygame.draw.line(dst, cor, (x, y), (x + 5 * esc, y + 2 * esc), 2)
        elif tipo == "pulso":
            for rr in (4, 8, 12):
                pygame.draw.circle(dst, cor, (int(x), int(y)), int(rr * esc * (0.8 + 0.2 * math.sin(t * 8 + rr))), 2)


def forma_rocha(rnd, n=10):
    return [(i / n * math.tau + rnd.uniform(-0.15, 0.15), rnd.uniform(0.72, 1.0)) for i in range(n)]


def pontos_forma(p, ox, oy, esc=1.0):
    return [(p.x + ox + math.cos(a + p.ang) * p.r * f * esc, p.y + oy + math.sin(a + p.ang) * p.r * f * esc)
            for a, f in p.forma]


# ---------------------------------------------------------------- o jogo

class Partida:
    def __init__(self, jogo, modo):
        self.j = jogo
        self.modo = modo
        self.rnd = random.Random()
        esc = 0 if modo == "umtoque" else 3
        if modo == "dupla":
            self.naves = [Nave(0, LW * 0.38, esc), Nave(1, LW * 0.62, esc)]
        else:
            self.naves = [Nave(0, LW / 2, esc)]
        self.perigos, self.itens = [], []
        self.tempo = 0.0
        self.pontos = 0.0
        self.setor = 0
        self.spawn = 1.0
        self.spawn_item = 1.5
        self.spawn_especial = 9.0
        self.combo = 0
        self.cristais = 0
        self.trizes = 0
        self.lento = 0.0
        self.ima = 0.0
        self.resgate = 0
        self.fim_t = None
        self.flash = 0.0
        self.metas_feitas = set()
        self.cristais_contados = 0
        self.tempo_dupla = 0.0

    @property
    def mult(self):
        return min(5, 1 + self.combo // 6)

    def dados_setor(self):
        s = dict(SETORES[min(self.setor, len(SETORES) - 1)])
        if self.setor >= len(SETORES):
            extra = self.setor - len(SETORES) + 1
            s["nome"] = f"Vazio profundo {extra + 1}"
            s["intervalo"] = max(0.17, s["intervalo"] - 0.02 * extra)
        return s

    def vel(self):
        return 1.0 + 0.13 * self.setor + 0.004 * (self.tempo % DURACAO_SETOR)

    def viva(self):
        return [n for n in self.naves if n.vivo]

    # ---- criação de perigos
    def criar(self, tipo):
        rnd, v = self.rnd, self.vel()
        if tipo == "meteoro":
            r = rnd.uniform(50, 66) if rnd.random() < 0.1 else rnd.uniform(16, 40)
            tom = rnd.choice([(130, 96, 72), (110, 100, 96), (140, 84, 64), (96, 90, 110)])
            self.perigos.append(Perigo("meteoro", x=rnd.uniform(r, LW - r), y=-r, vx=rnd.uniform(-40, 40),
                                       vy=rnd.uniform(170, 260) * v * (0.8 if r > 45 else 1.0), r=r,
                                       vang=rnd.uniform(-2, 2), forma=forma_rocha(rnd), cor=tom))
        elif tipo == "veloz":
            alvo = rnd.choice(self.viva()) if self.viva() else None
            x = (alvo.x + rnd.uniform(-160, 160)) if alvo else rnd.uniform(40, LW - 40)
            self.perigos.append(Perigo("veloz", x=max(20, min(LW - 20, x)), y=-30, vy=rnd.uniform(620, 760) * v,
                                       r=9, cor=(220, 240, 255)))
        elif tipo == "cometa":
            x0 = rnd.uniform(140, LW - 140)
            self.perigos.append(Perigo("cometa", x=x0, x0=x0, y=-30, vy=rnd.uniform(190, 250) * v, r=17,
                                       amp=rnd.uniform(80, 170), freq=rnd.uniform(1.4, 2.4), cor=(120, 220, 255)))
        elif tipo == "mina":
            self.perigos.append(Perigo("mina", x=rnd.uniform(60, LW - 60), y=-24, vy=rnd.uniform(110, 150) * v, r=19,
                                       fuso=rnd.uniform(1.8, 3.0), cor=(255, 90, 120)))
        elif tipo == "laser":
            alvo = rnd.choice(self.viva()) if self.viva() else None
            x = (alvo.x + rnd.uniform(-70, 70)) if alvo else rnd.uniform(80, LW - 80)
            self.perigos.append(Perigo("laser", x=max(40, min(LW - 40, x)), y=0, r=24, aviso=1.15, ativo=0.45,
                                       cor=(255, 80, 80)))
            self.j.audio.tocar("laser_aviso", 0.8)

    def estilhacos(self, p):
        for k in range(8):
            a = k / 8 * math.tau
            self.perigos.append(Perigo("estilhaco", x=p.x, y=p.y, vx=math.cos(a) * 260, vy=math.sin(a) * 260, r=7,
                                       cor=(255, 140, 160)))
        self.j.part.explosao(p.x, p.y, p.cor, 30, 360, 0.6, 5)
        self.j.tremor.chacoalhar(6)
        self.j.audio.tocar("mina")

    # ---- quadro
    def atualizar(self, dt):
        j = self.j
        if self.fim_t is not None:
            self.fim_t -= dt
            dt *= 0.35
        self.tempo += dt
        self.flash = max(0.0, self.flash - dt * 2)
        # setor
        novo = int(self.tempo // DURACAO_SETOR)
        if novo > self.setor and self.fim_t is None:
            self.setor = novo
            s = self.dados_setor()
            j.aviso.mostrar(f"Setor {self.setor + 1}", s["nome"], s["estrelas"], "estrela")
            j.audio.tocar("setor")
            j.trocar_fundo(self.setor)
            self.flash = 0.6
        # pontos pelo tempo
        if self.viva():
            fator = 1.5 if self.modo == "umtoque" else 1.0
            self.pontos += dt * 20 * (1 + 0.15 * self.setor) * fator
        self.lento = max(0.0, self.lento - dt)
        self.ima = max(0.0, self.ima - dt)
        dth = dt * (0.45 if self.lento > 0 else 1.0)    # câmera lenta só nos perigos

        # naves
        for n in self.naves:
            if not n.vivo:
                continue
            ix, iy = j.ctl.eixo(n.idx)
            n.atualizar(dt, ix, iy)
            if self.rnd.random() < 0.6:
                j.part.add(n.x + self.rnd.uniform(-4, 4), n.y + 22, self.rnd.uniform(-20, 20), self.rnd.uniform(160, 260),
                           0.3, AMBER if n.dash <= 0 else WHITE, 3)

        # perigos novos
        if self.fim_t is None:
            s = self.dados_setor()
            self.spawn -= dth
            if self.spawn <= 0:
                self.spawn = s["intervalo"] * self.rnd.uniform(0.7, 1.3) / (1.35 if self.modo == "dupla" else 1.0)
                tipos = s["tipos"]
                self.criar(self.rnd.choices(list(tipos), weights=list(tipos.values()))[0])
            self.spawn_item -= dt
            if self.spawn_item <= 0:
                self.spawn_item = self.rnd.uniform(1.1, 1.9)
                self.itens.append(Item("cristal", self.rnd.uniform(60, LW - 60)))
            self.spawn_especial -= dt
            if self.spawn_especial <= 0:
                self.spawn_especial = self.rnd.uniform(11, 17)
                op = ["ima", "lento", "pulso"]
                if self.modo != "umtoque" and any(n.vivo and n.escudos < 3 for n in self.naves):
                    op += ["escudo", "escudo"]
                self.itens.append(Item(self.rnd.choice(op), self.rnd.uniform(80, LW - 80)))

        # movimento dos perigos
        for p in self.perigos:
            p.t += dth
            if p.tipo == "laser":
                if p.aviso > 0:
                    p.aviso -= dth
                    if p.aviso <= 0:
                        j.audio.tocar("laser")
                        j.tremor.chacoalhar(5)
                else:
                    p.ativo -= dth
                    if p.ativo <= 0:
                        p.morto = True
                continue
            p.y += p.vy * dth
            p.x += p.vx * dth
            p.ang += p.vang * dth
            if p.tipo == "cometa":
                p.x = p.x0 + math.sin(p.t * p.freq) * p.amp
                if self.rnd.random() < 0.5:
                    j.part.add(p.x, p.y - 10, self.rnd.uniform(-30, 30), -40, 0.5, p.cor, 4)
            elif p.tipo == "mina" and p.y > 40:
                p.fuso -= dth
                if p.fuso <= 0:
                    p.morto = True
                    self.estilhacos(p)
            elif p.tipo == "meteoro" and self.rnd.random() < 0.25:
                j.part.add(p.x + self.rnd.uniform(-p.r, p.r) * 0.5, p.y - p.r * 0.6, 0, -30, 0.4, (255, 140, 60), p.r * 0.18)
            if p.y > LH + 80 or p.x < -100 or p.x > LW + 100 or p.y < -200:
                p.morto = True

        # colisões
        for n in self.naves:
            if not n.vivo:
                continue
            for p in self.perigos:
                if p.morto:
                    continue
                if p.tipo == "laser":
                    if p.aviso <= 0 and abs(n.x - p.x) < p.r + 8:
                        self.acerto(n)
                    continue
                d = math.hypot(p.x - n.x, p.y - n.y)
                alcance = p.r * (0.85 if p.tipo == "meteoro" else 1.0) + 13
                if d < alcance:
                    if n.dash > 0 and p.tipo != "estilhaco":
                        continue
                    if self.acerto(n):
                        p.morto = True
                        j.part.explosao(p.x, p.y, p.cor, 16, 260, 0.5, 4)
                elif not p.triz and d < alcance + 32 and not n.protegida and self.fim_t is None:
                    p.triz = True
                    self.trizes += 1
                    ganho = 25 * self.mult
                    self.pontos += ganho
                    j.textos.add(n.x, n.y - 50, f"Por um triz! +{ganho}", AMBER, 20)
                    j.audio.tocar("triz", 0.7)
        self.perigos = [p for p in self.perigos if not p.morto]

        # itens
        for it in self.itens:
            it.t += dt
            alvo = None
            if self.ima > 0 and it.tipo == "cristal":
                vivas = self.viva()
                if vivas:
                    alvo = min(vivas, key=lambda n: math.hypot(n.x - it.x, n.y - it.y))
                    if math.hypot(alvo.x - it.x, alvo.y - it.y) > 330:
                        alvo = None
            if alvo:
                dx, dy = alvo.x - it.x, alvo.y - it.y
                m = max(1.0, math.hypot(dx, dy))
                it.x += dx / m * 620 * dt
                it.y += dy / m * 620 * dt
            else:
                it.y += it.vy * dt
                it.x += math.sin(it.t * 2) * 20 * dt
            for n in self.naves:
                if n.vivo and math.hypot(n.x - it.x, n.y - it.y) < 34:
                    it.pego = True
                    self.pegar(n, it)
                    break
            if it.y > LH + 30:
                it.pego = True
        self.itens = [i for i in self.itens if not i.pego]
        if self.modo == "dupla" and len(self.viva()) == 2:
            self.tempo_dupla += dt
        if self.fim_t is None:
            j.metas(self)

    def acerto(self, n):
        """A nave foi atingida. Devolve True se o perigo deve sumir."""
        j = self.j
        if n.protegida or self.fim_t is not None:
            return False
        self.combo = 0
        if n.escudos > 0:
            n.escudos -= 1
            n.invul = 1.6
            j.tremor.chacoalhar(12)
            j.audio.tocar("hit")
            j.part.explosao(n.x, n.y, GREEN, 26, 300, 0.6, 4)
            j.textos.add(n.x, n.y - 50, "Escudo perdido", RED, 20)
            return True
        n.vivo = False
        j.tremor.chacoalhar(22)
        j.audio.tocar("explosao")
        j.part.explosao(n.x, n.y, n.cor, 60, 480, 1.1, 6)
        j.part.explosao(n.x, n.y, AMBER, 40, 300, 0.9, 5)
        self.flash = 0.8
        self.resgate = 0
        if not self.viva():
            self.fim_t = 1.6
        return True

    def pegar(self, n, it):
        j = self.j
        if it.tipo == "cristal":
            self.combo += 1
            self.cristais += 1
            ganho = 50 * self.mult
            self.pontos += ganho
            j.audio.tocar("cristal", 0.6)
            j.part.explosao(it.x, it.y, CYAN, 12, 200, 0.4, 3)
            j.textos.add(it.x, it.y - 20, f"+{ganho}", CYAN, 18)
            if self.combo % 6 == 0 and self.mult <= 5:
                j.textos.add(n.x, n.y - 70, f"Multiplicador x{self.mult}", AMBER, 24)
            if self.modo == "dupla":
                mortos = [m for m in self.naves if not m.vivo]
                if mortos:
                    self.resgate += 1
                    if self.resgate >= 8:
                        m = mortos[0]
                        m.vivo, m.escudos, m.invul = True, 1, 2.2
                        m.x, m.y = n.x, n.y + 10
                        self.resgate = 0
                        j.aviso.mostrar(f"Jogador {m.idx + 1} de volta!", "resgatado com 8 cristais", m.cor, "estrela")
                        j.audio.tocar("reviver")
            return
        j.audio.tocar("item")
        nome, _, cor = ITENS[it.tipo]
        j.textos.add(it.x, it.y - 20, nome, cor, 24)
        j.part.explosao(it.x, it.y, cor, 24, 260, 0.6, 4)
        if it.tipo == "escudo":
            n.escudos = min(3, n.escudos + 1)
        elif it.tipo == "ima":
            self.ima = 9.0
        elif it.tipo == "lento":
            self.lento = 5.0
        elif it.tipo == "pulso":
            j.audio.tocar("pulso")
            j.tremor.chacoalhar(10)
            self.flash = 0.5
            for p in self.perigos:
                if p.tipo != "laser" or p.aviso > 0:
                    p.morto = True
                    j.part.explosao(p.x, p.y, p.cor, 10, 200, 0.5, 4)
                    self.pontos += 10 * self.mult

    # ---- desenho
    def desenhar(self, dst, t, ox, oy):
        for p in self.perigos:
            x, y = p.x + ox, p.y + oy
            if p.tipo == "meteoro":
                sj.brilho(dst, (x, y - p.r * 0.7), p.r * 2.2, (200, 80, 20), 0.55)
                pygame.draw.polygon(dst, sj.mistura(p.cor, (0, 0, 0), 0.45), pontos_forma(p, ox, oy))
                pygame.draw.polygon(dst, p.cor, pontos_forma(p, ox - p.r * 0.08, oy - p.r * 0.1, 0.86))
                luz = sj.mistura(p.cor, (255, 220, 180), 0.35)
                pygame.draw.circle(dst, luz, (int(x - p.r * 0.3), int(y - p.r * 0.35)), int(p.r * 0.28))
                for k in range(2):
                    a = p.ang + k * 2.4
                    pygame.draw.circle(dst, sj.mistura(p.cor, (0, 0, 0), 0.35),
                                       (int(x + math.cos(a) * p.r * 0.4), int(y + math.sin(a) * p.r * 0.4)), max(2, int(p.r * 0.16)))
            elif p.tipo == "veloz":
                for k in range(8):
                    sj.brilho(dst, (x, y - k * 14), 16 - k, (160, 210, 255), 0.6 - k * 0.07)
                pygame.draw.circle(dst, WHITE, (int(x), int(y)), int(p.r))
            elif p.tipo == "cometa":
                sj.brilho(dst, (x, y), 52, p.cor, 0.8)
                pygame.draw.circle(dst, WHITE, (int(x), int(y)), int(p.r * 0.7))
                pygame.draw.circle(dst, p.cor, (int(x), int(y)), int(p.r), 3)
            elif p.tipo == "mina":
                pisca = p.y > 40 and math.sin(p.t * (6 + 20 / max(0.3, p.fuso))) > 0
                sj.brilho(dst, (x, y), 48, p.cor, 0.9 if pisca else 0.35)
                for k in range(8):
                    a = k / 8 * math.tau + p.t
                    pygame.draw.line(dst, (190, 190, 210), (x, y), (x + math.cos(a) * p.r * 1.3, y + math.sin(a) * p.r * 1.3), 3)
                pygame.draw.circle(dst, (60, 64, 84), (int(x), int(y)), int(p.r))
                pygame.draw.circle(dst, WHITE if pisca else p.cor, (int(x), int(y)), int(p.r * 0.42))
            elif p.tipo == "estilhaco":
                sj.brilho(dst, (x, y), 22, p.cor, 0.9)
                pygame.draw.circle(dst, WHITE, (int(x), int(y)), int(p.r * 0.7))
            elif p.tipo == "laser":
                if p.aviso > 0:
                    a = 0.4 + 0.6 * (int(t * 12) % 2)
                    for yy in range(0, LH, 28):
                        pygame.draw.line(dst, sj.mistura((0, 0, 0), p.cor, a), (x, yy + oy), (x, yy + 14 + oy), 2)
                    sj.texto(dst, "!", 40, p.cor, (x, 40 + oy))
                else:
                    k = min(1.0, p.ativo / 0.15)
                    larg = int(p.r * 2 * k)
                    pygame.draw.rect(dst, sj.mistura((0, 0, 0), p.cor, 0.9), (x - larg / 2, oy, larg, LH))
                    pygame.draw.rect(dst, WHITE, (x - larg / 5, oy, max(2, larg / 2.5), LH))
                    for yy in range(0, LH, 90):
                        sj.brilho(dst, (x, yy + (t * 900) % 90 + oy), 50, p.cor, 0.6)
        for it in self.itens:
            desenhar_item(dst, it.tipo, it.x + ox, it.y + oy, it.t + t)
        for n in self.naves:
            n.desenhar(dst, t, ox, oy)


class Jogo:
    def __init__(self):
        self.tela = sj.abrir_tela("Sky Dodge")
        self.clock = pygame.time.Clock()
        self.ctl = sj.Controles()
        self.audio = sj.Audio("sky-dodge", EFEITOS)
        self.audio.preparar_musica(compor_musica)
        self.save = sj.Save("sky-dodge")
        self.part = sj.Particulas()
        self.textos = sj.Textos()
        self.tremor = sj.Tremor()
        self.aviso = sj.Aviso()
        self.trofeus = sj.Trofeus(self.aviso)
        self.estrelas = sj.Fundo(170)
        self.vinheta = sj.vinheta()
        self.fundos = {}
        self.fundo = self.fundo_setor(0)
        self.fundo_ant, self.fundo_mix = None, 0.0
        self.estado = "titulo"
        self.sel = 0
        self.partida = None
        self.modo = "arcade"
        self.fim_info = {}
        self.t = 0.0
        self.fade = 1.0
        self.demo = [[random.uniform(0, LW), random.uniform(-LH, LH), random.uniform(12, 40), random.uniform(60, 140),
                      forma_rocha(random.Random(i)), random.uniform(0, 6)] for i in range(10)]

    def fundo_setor(self, i):
        i = min(i, len(SETORES) - 1)
        if i not in self.fundos:
            s = SETORES[i]
            self.fundos[i] = sj.fundo_gradiente(s["topo"], s["base"], s["neb"], semente=i + 3)
        return self.fundos[i]

    def trocar_fundo(self, i):
        self.fundo_ant = self.fundo
        self.fundo = self.fundo_setor(i)
        self.fundo_mix = 1.0

    # ---- troféus: estatísticas que o sky-trofeus lê (gravadas na hora em que a meta é batida)
    def metas(self, p):
        st = self.save
        pts = int(p.pontos)
        alvos = set()
        if pts >= 1000:
            alvos.add("1k")
        if pts >= 10000:
            alvos.add("10k")
        if p.setor + 1 >= 5:
            alvos.add("setor5")
        if p.trizes >= 25:
            alvos.add("triz")
        if st.stat("cristais") + p.cristais - p.cristais_contados >= 1000:
            alvos.add("cristais")
        if p.tempo_dupla >= 60:
            alvos.add("dupla")
        novos = alvos - p.metas_feitas
        if not novos:
            return
        p.metas_feitas |= novos
        st.maximo("melhor_pontos", pts)
        st.maximo("maior_setor", p.setor + 1)
        st.maximo("max_triz", p.trizes)
        st.maximo("dupla_seg", int(p.tempo_dupla))
        st.somar("cristais", p.cristais - p.cristais_contados)
        p.cristais_contados = p.cristais
        st.gravar()
        self.trofeus.conferir()

    def encerrar(self, p):
        st = self.save
        pts = int(p.pontos)
        novo = st.novo_recorde(p.modo, pts)
        st.maximo("melhor_pontos", pts)
        st.maximo("maior_setor", p.setor + 1)
        st.maximo("max_triz", p.trizes)
        st.maximo("dupla_seg", int(p.tempo_dupla))
        st.somar("cristais", p.cristais - p.cristais_contados)
        p.cristais_contados = p.cristais
        st.somar("partidas", 1)
        st.somar("segundos", int(p.tempo))
        st.gravar()
        self.trofeus.conferir()
        self.fim_info = {"pontos": pts, "novo": novo and pts > 0, "recorde": st.recorde(p.modo), "tempo": p.tempo,
                         "setor": p.setor + 1, "cristais": p.cristais, "trizes": p.trizes, "modo": p.modo}

    # ---- laço
    def rodar(self):
        while True:
            dt = min(0.05, self.clock.tick(60) / 1000.0)
            self.t += dt
            for ev in pygame.event.get():
                if not self.ctl.processar(ev):
                    return
            if self.tratar(self.ctl.acoes()) is False:
                return
            if self.estado == "jogo":
                self.partida.atualizar(dt)
                if self.partida.fim_t is not None and self.partida.fim_t <= 0:
                    self.encerrar(self.partida)
                    self.estado, self.sel, self.fade = "fim", 0, 0.6
            if self.estado != "pausa":
                self.part.atualizar(dt)
                self.textos.atualizar(dt)
            self.desenhar(dt)
            pygame.display.flip()

    def comecar(self, modo):
        self.modo = modo
        self.ctl.modo_um_teclado = modo != "dupla"
        self.partida = Partida(self, modo)
        self.part.p.clear()
        self.textos.t.clear()
        self.fundo = self.fundo_setor(0)
        self.fundo_ant = None
        self.estado, self.fade = "jogo", 0.8
        self.audio.tocar("ok")

    def itens_titulo(self):
        it = [(nome, f"recorde {self.save.recorde(m):,}".replace(",", ".") if self.save.recorde(m) else det)
              for m, nome, det in MODOS]
        it.append(("Música", "ligada" if self.audio.musica_on else "desligada"))
        it.append(("Efeitos", "ligados" if self.audio.efeitos_on else "desligados"))
        it.append(("Voltar ao SkyStation", ""))
        return it

    def tratar(self, acoes):
        for jog, a in acoes:
            if self.estado == "titulo":
                n = len(self.itens_titulo())
                if a in ("up", "down"):
                    self.sel = (self.sel + (1 if a == "down" else -1)) % n
                    self.audio.tocar("menu")
                elif a in ("a", "start"):
                    if self.sel < len(MODOS):
                        self.comecar(MODOS[self.sel][0])
                    elif self.sel == len(MODOS):
                        self.audio.alternar("musica")
                    elif self.sel == len(MODOS) + 1:
                        self.audio.alternar("efeitos")
                        self.audio.tocar("ok")
                    else:
                        return False
                elif a == "b":
                    return False
            elif self.estado == "jogo":
                p = self.partida
                if a in ("start", "b", "select"):
                    self.estado, self.sel = "pausa", 0
                    self.audio.tocar("voltar")
                    self.audio.volume_musica(0.2)
                elif a in ("a", "x") and jog < len(p.naves):
                    nv = p.naves[jog]
                    ix, iy = self.ctl.eixo(jog)
                    if nv.vivo and nv.impulso(ix, iy):
                        self.audio.tocar("dash", 0.7)
                        self.part.explosao(nv.x, nv.y + 10, WHITE, 10, 180, 0.3, 3)
            elif self.estado == "pausa":
                if a in ("up", "down"):
                    self.sel = (self.sel + (1 if a == "down" else -1)) % 3
                    self.audio.tocar("menu")
                elif a in ("start", "b"):
                    self.estado = "jogo"
                    self.audio.volume_musica(0.55)
                elif a == "a":
                    self.audio.volume_musica(0.55)
                    if self.sel == 0:
                        self.estado = "jogo"
                    elif self.sel == 1:
                        self.comecar(self.modo)
                    else:
                        self.estado, self.sel, self.fade = "titulo", 0, 0.6
                        self.fundo = self.fundo_setor(0)
            elif self.estado == "fim":
                if a in ("up", "down"):
                    self.sel = 1 - self.sel
                    self.audio.tocar("menu")
                elif a in ("a", "start"):
                    if self.sel == 0:
                        self.comecar(self.modo)
                    else:
                        self.estado, self.sel, self.fade = "titulo", [m for m, _, _ in MODOS].index(self.modo), 0.6
                        self.fundo = self.fundo_setor(0)
                        self.audio.tocar("voltar")
                elif a == "b":
                    self.estado, self.sel, self.fade = "titulo", 0, 0.6
                    self.fundo = self.fundo_setor(0)
        return True

    # ---- desenho
    def desenhar(self, dt):
        d = self.tela
        ox, oy = self.tremor.offset(dt)
        d.blit(self.fundo, (0, 0))
        if self.fundo_ant is not None and self.fundo_mix > 0:
            self.fundo_mix = max(0.0, self.fundo_mix - dt * 0.8)
            self.fundo_ant.set_alpha(int(255 * self.fundo_mix))
            d.blit(self.fundo_ant, (0, 0))
            self.fundo_ant.set_alpha(None)
        p = self.partida if self.estado in ("jogo", "pausa", "fim") else None
        vel = 60.0
        cor_e = SETORES[0]["estrelas"]
        if p:
            cor_e = p.dados_setor()["estrelas"]
            vel = 0 if self.estado == "pausa" else 120 * p.vel() * (0.45 if p.lento > 0 else 1.0)
        self.estrelas.desenhar(d, dt, vel, self.t, cor_e)

        if self.estado == "titulo":
            self.desenhar_titulo(d, dt)
        else:
            p.desenhar(d, self.t, ox, oy)
            self.part.desenhar(d, ox, oy)
            self.textos.desenhar(d, ox, oy)
            if p.lento > 0:
                painel(d, (0, 0, LW, LH), (60, 30, 120), int(40 * min(1, p.lento)), 0)
            if p.flash > 0:
                d.fill((int(120 * p.flash),) * 3, special_flags=pygame.BLEND_ADD)
            d.blit(self.vinheta, (0, 0))
            self.desenhar_hud(d, p)
            if self.estado == "pausa":
                self.desenhar_pausa(d)
            elif self.estado == "fim":
                self.desenhar_fim(d)
        self.aviso.desenhar(d, dt)
        if self.fade > 0:
            self.fade = max(0.0, self.fade - dt * 2.5)
            painel(d, (0, 0, LW, LH), (0, 0, 0), int(255 * min(1, self.fade)), 0)

    def desenhar_titulo(self, d, dt):
        t = self.t
        for m in self.demo:   # meteoros de enfeite
            m[1] += m[3] * dt
            m[5] += dt
            if m[1] > LH + 60:
                m[0], m[1] = random.uniform(0, LW), -60
            p = Perigo("meteoro", x=m[0], y=m[1], r=m[2], forma=m[4], ang=m[5], cor=(110, 90, 84))
            sj.brilho(d, (p.x, p.y - p.r * 0.7), p.r * 2, (160, 60, 20), 0.35)
            pygame.draw.polygon(d, (46, 40, 52), pontos_forma(p, 0, 0))
        self.part.desenhar(d)
        d.blit(self.vinheta, (0, 0))
        # logo
        sj.brilho(d, (380, 150), 260, CYAN, 0.35)
        sj.texto(d, "SKY", 96, WHITE, (110, 150), "midleft")
        sj.texto(d, "DODGE", 96, CYAN, (330, 150), "midleft")
        sj.texto(d, "desvie, colete, sobreviva", 22, MUTED, (114, 215), "midleft", bold=False)
        # nave de enfeite
        nv = Nave(0, 1000 + math.sin(t * 0.8) * 120, 0)
        nv.y = 170 + math.sin(t * 1.6) * 24
        nv.vx = math.cos(t * 0.8) * 500
        nv.invul = 0
        if random.random() < 0.7:
            self.part.add(nv.x + random.uniform(-4, 4), nv.y + 22, 0, 220, 0.4, AMBER, 3)
        nv.desenhar(d, t, 0, 0)
        # menu
        sj.menu_vertical(d, self.itens_titulo(), self.sel, 110, 290, 440, 56, CYAN, t, ancora="left")
        # como jogar
        r = pygame.Rect(650, 280, 520, 350)
        painel(d, r, (10, 14, 34), 190, 20, (*CYAN, 60))
        sj.texto(d, "COMO JOGAR", 18, CYAN, (r.x + 28, r.y + 30), "midleft")
        y = r.y + 76
        for tipo, (nome, desc, cor) in ITENS.items():
            desenhar_item(d, tipo, r.x + 48, y, t, 0.85)
            sj.texto(d, nome, 19, WHITE, (r.x + 82, y - 9), "midleft")
            sj.texto(d, desc, 15, MUTED, (r.x + 82, y + 12), "midleft", bold=False)
            y += 52
        sj.texto(d, "A / X: impulso (atravessa o perigo)", 15, MUTED, (r.x + 28, r.bottom - 22), "midleft", bold=False)
        sel_modo = MODOS[self.sel][0] if self.sel < len(MODOS) else ""
        if sel_modo == "dupla":
            sj.texto(d, "Jogador 2: segundo controle ou teclas WASD + G", 16, PINK, (110, 290 + 6 * 56 + 4), "midleft", bold=False)
        sj.dica_botoes(d, [("A", "escolher"), ("B", "voltar ao SkyStation")])

    def desenhar_hud(self, d, p):
        sj.texto(d, f"{int(p.pontos):,}".replace(",", "."), 40, WHITE, (34, 40), "midleft")
        cor_m = [WHITE, CYAN, GREEN, AMBER, PINK, RED][min(5, p.mult)]
        sj.texto(d, f"x{p.mult}", 24, cor_m, (36, 82), "midleft")
        for k in range(6):   # progresso até o próximo multiplicador
            cheio = k < p.combo % 6 or p.mult >= 5
            pygame.draw.rect(d, cor_m if cheio else (40, 48, 80), (80 + k * 14, 76, 10, 12), border_radius=3)
        # escudos
        for n in p.naves:
            x0 = 34 if n.idx == 0 else LW - 34
            y0 = 112 if n.idx == 0 else 82
            if p.modo == "dupla":
                sj.texto(d, f"P{n.idx + 1}", 16, n.cor, (x0, y0), "midleft" if n.idx == 0 else "midright")
            for k in range(3 if p.modo != "umtoque" else 0):
                cx = x0 + (34 + k * 22 if n.idx == 0 else -34 - k * 22) if p.modo == "dupla" else x0 + 8 + k * 22
                cheio = n.vivo and k < n.escudos
                pts = [(cx, y0 - 9), (cx + 8, y0 - 5), (cx + 6, y0 + 5), (cx, y0 + 10), (cx - 6, y0 + 5), (cx - 8, y0 - 5)]
                pygame.draw.polygon(d, GREEN if cheio else (40, 48, 80), pts)
        # setor
        s = p.dados_setor()
        sj.texto(d, f"SETOR {p.setor + 1}", 16, s["estrelas"], (LW / 2, 26))
        sj.texto(d, s["nome"], 20, WHITE, (LW / 2, 50))
        prog = (p.tempo % DURACAO_SETOR) / DURACAO_SETOR
        pygame.draw.rect(d, (30, 38, 70), (LW / 2 - 110, 68, 220, 5), border_radius=3)
        pygame.draw.rect(d, s["estrelas"], (LW / 2 - 110, 68, 220 * prog, 5), border_radius=3)
        rec = self.save.recorde(p.modo)
        sj.texto(d, f"recorde {max(rec, int(p.pontos)):,}".replace(",", "."), 18, MUTED, (LW - 34, 40), "midright", bold=False)
        # poderes ativos
        y = LH - 40
        x = 40
        for tipo, tempo, total in (("ima", p.ima, 9.0), ("lento", p.lento, 5.0)):
            if tempo > 0:
                desenhar_item(d, tipo, x, y, self.t, 0.8)
                pygame.draw.arc(d, ITENS[tipo][2], (x - 20, y - 20, 40, 40), math.pi / 2, math.pi / 2 + math.tau * tempo / total, 3)
                x += 56
        # impulso
        for n in p.naves:
            if n.vivo:
                k = 1 - n.dash_cd / 1.1
                cx = (LW - 60) if n.idx == 0 else (LW - 120)
                pygame.draw.circle(d, (30, 38, 70), (cx, LH - 40), 18)
                pygame.draw.arc(d, n.cor if k >= 1 else DIM, (cx - 18, LH - 58, 36, 36), math.pi / 2, math.pi / 2 + math.tau * k, 4)
                sj.texto(d, "A", 14, n.cor if k >= 1 else DIM, (cx, LH - 40), sombra=False)
        if p.modo == "dupla" and len(p.viva()) == 1 and p.fim_t is None:
            sj.texto(d, f"Junte cristais para resgatar o parceiro: {p.resgate}/8", 18, AMBER, (LW / 2, LH - 40))

    def desenhar_pausa(self, d):
        painel(d, (0, 0, LW, LH), (2, 4, 14), 170, 0)
        sj.texto(d, "PAUSA", 64, WHITE, (LW / 2, 220))
        sj.menu_vertical(d, [("Continuar", ""), ("Recomeçar", ""), ("Sair para o menu", "")], self.sel, LW / 2, 300, 400,
                         58, CYAN, self.t)
        sj.dica_botoes(d, [("A", "escolher"), ("START", "continuar")])

    def desenhar_fim(self, d):
        f = self.fim_info
        painel(d, (0, 0, LW, LH), (2, 4, 14), 150, 0)
        r = pygame.Rect(LW / 2 - 330, 110, 660, 470)
        painel(d, r, (10, 14, 34), 230, 24, (*PINK, 120))
        sj.texto(d, "FIM DE JOGO", 52, PINK, (LW / 2, r.y + 58))
        sj.texto(d, f"{f['pontos']:,}".replace(",", "."), 64, WHITE, (LW / 2, r.y + 140))
        if f["novo"]:
            k = 0.5 + 0.5 * math.sin(self.t * 6)
            sj.brilho(d, (LW / 2, r.y + 192), 120, AMBER, 0.3 + 0.2 * k)
            sj.texto(d, "NOVO RECORDE!", 26, AMBER, (LW / 2, r.y + 192))
        else:
            sj.texto(d, f"recorde {f['recorde']:,}".replace(",", "."), 22, MUTED, (LW / 2, r.y + 192), bold=False)
        m, s = divmod(int(f["tempo"]), 60)
        dados = [("Tempo", f"{m}:{s:02d}"), ("Setor", str(f["setor"])), ("Cristais", str(f["cristais"])),
                 ("Por um triz", str(f["trizes"]))]
        for i, (k, v) in enumerate(dados):
            x = r.x + 95 + i * 157
            sj.texto(d, v, 30, WHITE, (x, r.y + 258))
            sj.texto(d, k, 15, MUTED, (x, r.y + 290), bold=False)
        sj.menu_vertical(d, [("Jogar de novo", ""), ("Menu", "")], self.sel, LW / 2, r.y + 330, 360, 56, PINK, self.t)


def painel(d, rect, cor, alpha, raio, borda=None):
    sj.painel(d, rect, cor, alpha, raio, borda)


def main():
    Jogo().rodar()


if __name__ == "__main__":
    main()
    pygame.quit()
    sys.exit(0)
