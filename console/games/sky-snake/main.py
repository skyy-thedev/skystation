"""Sky Snake 2.0: jogo autoral do SkyStation (reformulado em 11/dez/2026).

Coma as estrelas, cresça e não bata. A cobra desliza entre as casas, os combos multiplicam os pontos e
aparecem estrelas douradas, câmera lenta e o modo fantasma (atravessa o próprio corpo).

Modos:
  Clássico   paredes matam e a cobra acelera a cada estrela
  Jornada    8 fases com obstáculos; junte as estrelas da fase para abrir o portal (3 vidas)
  Infinito   as bordas atravessam para o outro lado, sem pressa
  Duelo      dois jogadores na mesma tela, melhor de 5 rodadas

  Mover:    direcional / analógico / setas (Jogador 2: WASD ou segundo controle)
  Pausa:    Start / P / B / Esc
Recordes e estatísticas em ~/skystation/saves/sky-snake.json; os troféus do jogo aparecem em Troféus.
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
from skyjogo import AMBER, CYAN, GREEN, LH, LW, MUTED, PINK, RED, VIOLET, WHITE  # noqa: E402

COLS, ROWS = 32, 18
CEL = 36
OX = (LW - COLS * CEL) // 2
OY = LH - ROWS * CEL - 8
DIRS = {"up": (0, -1), "down": (0, 1), "left": (-1, 0), "right": (1, 0)}

MODOS = [("classico", "Clássico", "paredes matam"), ("jornada", "Jornada", "8 fases"),
         ("infinito", "Infinito", "bordas atravessam"), ("duelo", "Duelo", "2 jogadores")]
FASES = [("Jardim", (12, 30, 24), GREEN), ("Pilares", (14, 22, 44), CYAN), ("Encruzilhada", (34, 18, 44), VIOLET),
         ("Corredores", (40, 24, 14), AMBER), ("Fortaleza", (18, 30, 44), (125, 211, 252)),
         ("Zigue-zague", (42, 14, 30), PINK), ("Floresta de pedra", (14, 34, 22), (134, 239, 172)),
         ("Labirinto final", (40, 12, 12), RED)]
TEMAS = {"classico": ((12, 18, 42), CYAN), "infinito": ((28, 14, 46), VIOLET), "duelo": ((14, 18, 36), AMBER)}
CORES_COBRA = [CYAN, PINK]
ITENS = {
    "estrela": ("Estrela", "+10 vezes o combo", AMBER),
    "dourada": ("Estrela dourada", "+50, some rápido", (255, 215, 90)),
    "lento": ("Câmera lenta", "5 segundos mais calmos", VIOLET),
    "fantasma": ("Fantasma", "atravessa o próprio corpo", (186, 230, 253)),
}

EFEITOS = {
    "comer": [{"f0": 520, "f1": 880, "dur": 0.08, "onda": "square", "vol": 0.2},
              {"f0": 880, "f1": 1100, "dur": 0.06, "onda": "square", "vol": 0.14, "inicio": 0.05}],
    "dourada": [{"f0": f, "dur": 0.09, "onda": "tri", "vol": 0.3, "inicio": i * 0.06} for i, f in enumerate((784, 988, 1175, 1568))],
    "item": [{"f0": 330, "f1": 660, "dur": 0.2, "onda": "sine", "vol": 0.35}, {"f0": 990, "dur": 0.15, "onda": "tri", "vol": 0.2, "inicio": 0.12}],
    "virar": [{"f0": 240, "dur": 0.025, "onda": "tri", "vol": 0.1}],
    "bater": [{"f0": 300, "f1": 60, "dur": 0.5, "onda": "square", "vol": 0.3}, {"f0": 800, "f1": 100, "dur": 0.45, "onda": "noise", "vol": 0.4}],
    "portal": [{"f0": 200, "f1": 1200, "dur": 0.6, "onda": "sine", "vol": 0.3}, {"f0": 300, "f1": 1800, "dur": 0.6, "onda": "tri", "vol": 0.12, "inicio": 0.05}],
    "abrir": [{"f0": f, "dur": 0.12, "onda": "pulse", "vol": 0.2, "inicio": i * 0.08} for i, f in enumerate((523, 659, 784, 1047, 1319))],
    "vitoria": [{"f0": f, "dur": 0.22, "onda": "pulse", "vol": 0.22, "inicio": i * 0.14} for i, f in enumerate((523, 523, 784, 784, 1047, 988, 1047))],
    "rodada": [{"f0": 660, "dur": 0.12, "onda": "square", "vol": 0.15}, {"f0": 660, "dur": 0.12, "onda": "square", "vol": 0.15, "inicio": 0.4},
               {"f0": 1320, "dur": 0.3, "onda": "square", "vol": 0.18, "inicio": 0.8}],
    "menu": [{"f0": 660, "dur": 0.05, "onda": "square", "vol": 0.12}],
    "ok": [{"f0": 660, "dur": 0.06, "onda": "square", "vol": 0.15}, {"f0": 990, "dur": 0.1, "onda": "square", "vol": 0.15, "inicio": 0.06}],
    "voltar": [{"f0": 500, "f1": 300, "dur": 0.1, "onda": "square", "vol": 0.12}],
}


def compor_musica():
    acordes = [("C3", ["C5", "E5", "G5", "E5"]), ("A2", ["A4", "C5", "E5", "C5"]),
               ("F2", ["F4", "A4", "C5", "A4"]), ("G2", ["G4", "B4", "D5", "B4"])]
    baixo, arp = [], []
    for b, notas in acordes:
        baixo += [b, "-", b, b]
        arp += (notas[:2] + ["-", notas[2]]) * 4
    mel = ("G5 - E5 - C5 - E5 G5 "
           "A5 - - - E5 - - - "
           "F5 - A5 - C6 - A5 F5 "
           "G5 - - - D5 - B4 - "
           "C5 - E5 G5 C6 - B5 - "
           "A5 - E5 - C5 - - - "
           "F5 - E5 - D5 - C5 - "
           "D5 - - - G4 - - -").split()
    return sj.compor_loop(112, 8, baixo, arp, mel, timbre_mel="tri")


def layout(f):
    """Obstáculos da fase f da Jornada (conjunto de casas)."""
    o = set()

    def ret(x0, y0, x1, y1):
        for x in range(x0, x1 + 1):
            for y in range(y0, y1 + 1):
                o.add((x, y))

    if f == 1:
        for x, y in ((7, 3), (23, 3), (7, 13), (23, 13), (15, 8)):
            ret(x, y, x + 1, y + 1)
    elif f == 2:
        ret(15, 1, 16, 5)
        ret(15, 12, 16, 16)
        ret(3, 8, 9, 9)
        ret(22, 8, 28, 9)
    elif f == 3:
        ret(3, 4, 13, 4)
        ret(18, 4, 28, 4)
        ret(3, 13, 13, 13)
        ret(18, 13, 28, 13)
        ret(10, 8, 21, 9)
    elif f == 4:
        ret(9, 3, 22, 3)
        ret(9, 14, 22, 14)
        ret(9, 3, 9, 14)
        ret(22, 3, 22, 14)
        for c in ((15, 3), (16, 3), (15, 14), (16, 14), (9, 8), (9, 9), (22, 8), (22, 9)):
            o.discard(c)
        ret(14, 8, 17, 9)
    elif f == 5:
        for i, x in enumerate(range(6, 29, 5)):
            if i % 2 == 0:
                ret(x, 0, x, 11)
            else:
                ret(x, 6, x, 17)
    elif f == 6:
        for x in range(4, 30, 4):
            for y in range(2, 17, 4):
                if (x // 4 + y // 4) % 2 == 0:
                    ret(x, y, x, y + 1)
                else:
                    ret(x - 1, y + 1, x, y + 1)
    elif f == 7:
        ret(4, 3, 27, 3)
        ret(4, 14, 27, 14)
        for c in ((15, 3), (16, 3), (15, 14), (16, 14)):
            o.discard(c)
        ret(8, 6, 8, 11)
        ret(23, 6, 23, 11)
        ret(12, 8, 19, 9)
        ret(15, 5, 16, 6)
        ret(15, 11, 16, 12)
    # o começo da cobra fica sempre livre
    for x in range(1, 14):
        for y in range(8, 11):
            o.discard((x, y))
    return o


class Cobra:
    def __init__(self, idx, cabeca, direcao, tam=4):
        self.idx = idx
        self.cor = CORES_COBRA[idx % 2]
        dx, dy = direcao
        self.corpo = [(cabeca[0] - dx * i, cabeca[1] - dy * i) for i in range(tam)]
        self.anterior = list(self.corpo)
        self.dir = direcao
        self.fila = []
        self.crescer = 0
        self.viva = True
        self.fantasma = 0.0
        self.piscar = random.uniform(1, 4)

    def virar(self, d):
        ult = self.fila[-1] if self.fila else self.dir
        if d != ult and (d[0] != -ult[0] or d[1] != -ult[1]) and len(self.fila) < 3:
            self.fila.append(d)
            return True
        return False


class Item:
    __slots__ = ("pos", "tipo", "t", "vida")

    def __init__(self, pos, tipo, vida=None):
        self.pos, self.tipo, self.t, self.vida = pos, tipo, 0.0, vida


def centro(c):
    return OX + c[0] * CEL + CEL / 2, OY + c[1] * CEL + CEL / 2


def desenhar_item(d, tipo, x, y, t, esc=1.0, vida=None):
    cor = ITENS[tipo][2]
    if vida is not None and vida < 2.0 and int(t * 10) % 2 == 0:
        return
    pulso = 0.85 + 0.15 * math.sin(t * 6)
    sj.brilho(d, (x, y), 36 * esc, cor, 0.55 * pulso)
    if tipo in ("estrela", "dourada"):
        r = (16 if tipo == "estrela" else 19) * esc * pulso
        sj.estrela(d, (x, y), r, cor, giro=-math.pi / 2 + math.sin(t * 2) * 0.25)
        sj.estrela(d, (x - r * 0.12, y - r * 0.12), r * 0.45, sj.mistura(cor, WHITE, 0.6), giro=-math.pi / 2 + math.sin(t * 2) * 0.25)
        if tipo == "dourada":
            for k in range(4):
                a = t * 2 + k * math.pi / 2
                pygame.draw.circle(d, WHITE, (int(x + math.cos(a) * 24 * esc), int(y + math.sin(a) * 24 * esc)), 2)
    elif tipo == "lento":
        pygame.draw.circle(d, (16, 12, 36), (int(x), int(y)), int(14 * esc))
        pygame.draw.circle(d, cor, (int(x), int(y)), int(14 * esc), 3)
        pygame.draw.line(d, cor, (x, y), (x, y - 8 * esc), 3)
        pygame.draw.line(d, cor, (x, y), (x + 6 * esc, y + 3 * esc), 3)
    elif tipo == "fantasma":
        w, h = 13 * esc, 15 * esc
        pygame.draw.circle(d, cor, (int(x), int(y - h * 0.2)), int(w))
        pygame.draw.rect(d, cor, (x - w, y - h * 0.2, w * 2, h * 0.9))
        for k in range(3):
            pygame.draw.circle(d, (10, 14, 32), (int(x - w + w / 3 + k * w * 2 / 3), int(y + h * 0.75)), int(w / 3))
        pygame.draw.circle(d, (10, 14, 32), (int(x - w * 0.35), int(y - h * 0.25)), max(2, int(3 * esc)))
        pygame.draw.circle(d, (10, 14, 32), (int(x + w * 0.35), int(y - h * 0.25)), max(2, int(3 * esc)))


def desenhar_tubo(d, pts, cor, raio_cab, t, fantasma=False, sombra=True):
    """Corpo liso da cobra: círculos encadeados, afinando até a cauda, com escamas claras de vez em quando."""
    n = len(pts)
    if n == 0:
        return
    amostras = []
    for i in range(n):
        amostras.append((pts[i], i))
        if i + 1 < n:
            a, b = pts[i], pts[i + 1]
            if abs(a[0] - b[0]) <= CEL * 1.2 and abs(a[1] - b[1]) <= CEL * 1.2:
                for k in (1 / 3, 2 / 3):
                    amostras.append(((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k), i + k))
    escuro = sj.mistura(cor, (0, 0, 0), 0.55)
    if sombra:
        for (x, y), i in reversed(amostras):
            k = i / max(1, n - 1)
            r = raio_cab * (1 - 0.4 * k)
            pygame.draw.circle(d, (0, 0, 0), (int(x + 3), int(y + 5)), int(r))
    for (x, y), i in reversed(amostras):
        k = i / max(1, n - 1)
        r = raio_cab * (1 - 0.4 * k)
        pygame.draw.circle(d, escuro, (int(x), int(y)), int(r) + 2)
    for (x, y), i in reversed(amostras):
        k = i / max(1, n - 1)
        r = raio_cab * (1 - 0.4 * k)
        c = sj.mistura(cor, sj.mistura(cor, (20, 24, 60), 0.6), k)
        if fantasma and int(t * 8) % 2 == 0:
            c = sj.mistura(c, (186, 230, 253), 0.6)
        pygame.draw.circle(d, c, (int(x), int(y)), int(r))
        if float(i).is_integer() and int(i) % 3 == 1:
            pygame.draw.circle(d, sj.mistura(c, WHITE, 0.35), (int(x - r * 0.25), int(y - r * 0.3)), max(2, int(r * 0.32)))


class Partida:
    def __init__(self, jogo, modo, fase=0, pontos=0, vidas=3, vitorias=None):
        self.j = jogo
        self.modo = modo
        self.fase = fase
        self.pontos = pontos
        self.vidas = vidas
        self.vitorias = vitorias or [0, 0]
        self.rnd = random.Random()
        self.obst = layout(fase) if modo == "jornada" else set()
        self.portal = None
        self.meta = 6 + fase * 2 if modo == "jornada" else 0
        self.comidas_fase = 0
        if modo == "duelo":
            self.cobras = [Cobra(0, (6, 4), (1, 0)), Cobra(1, (COLS - 7, ROWS - 5), (-1, 0))]
        else:
            self.cobras = [Cobra(0, (6, 9), (1, 0))]
        self.passo = {"classico": 0.125, "jornada": 0.12 - 0.004 * fase, "infinito": 0.105, "duelo": 0.11}[modo]
        self.acc = 0.0
        self.itens = []
        self.estrelas = 0
        self.combo = 0
        self.combo_t = 0.0
        self.max_combo = 0
        self.lento = 0.0
        self.t = 0.0
        self.fim_t = None          # contagem até a tela seguinte depois de bater/terminar
        self.resultado = None      # "morte", "fase", "vitoria", "rodada"
        self.espera = 1.2          # "Prepare-se" no começo
        self.novo_item("estrela")
        if modo == "duelo":
            self.novo_item("estrela")
        self.metas_feitas = set()
        self.estrelas_contadas = 0

    def vivas(self):
        return [c for c in self.cobras if c.viva]

    def ocupadas(self):
        occ = set(self.obst)
        for c in self.cobras:
            occ.update(c.corpo)
        occ.update(i.pos for i in self.itens)
        if self.portal:
            occ.add(self.portal)
        return occ

    def livre(self, longe_de=None, dist=3):
        occ = self.ocupadas()
        cab = [c.corpo[0] for c in self.vivas()]
        op = [(x, y) for x in range(COLS) for y in range(ROWS) if (x, y) not in occ
              and all(abs(x - h[0]) + abs(y - h[1]) >= dist for h in cab)]
        if longe_de is not None:
            op = [c for c in op if abs(c[0] - longe_de[0]) + abs(c[1] - longe_de[1]) >= 9] or op
        return self.rnd.choice(op) if op else None

    def novo_item(self, tipo, vida=None):
        pos = self.livre()
        if pos:
            self.itens.append(Item(pos, tipo, vida))

    # ---- lógica por passo (casa a casa)
    def avancar(self):
        vivas = self.vivas()
        wrap = self.modo == "infinito"
        novas = {}
        for c in vivas:
            c.anterior = list(c.corpo)
            if c.fila:
                c.dir = c.fila.pop(0)
            hx, hy = c.corpo[0]
            nh = (hx + c.dir[0], hy + c.dir[1])
            if wrap:
                nh = (nh[0] % COLS, nh[1] % ROWS)
            novas[c] = nh
        mortas = []
        for c in vivas:
            nh = novas[c]
            if not (0 <= nh[0] < COLS and 0 <= nh[1] < ROWS) or nh in self.obst:
                mortas.append(c)
                continue
            for o in vivas:
                corpo = o.corpo if o.crescer else o.corpo[:-1]
                if o is c and c.fantasma > 0:
                    continue
                if nh in corpo or (o is not c and novas[o] == nh):
                    mortas.append(c)
                    break
        for c in vivas:
            if c in mortas:
                continue
            c.corpo.insert(0, novas[c])
            if c.crescer:
                c.crescer -= 1
                c.anterior.append(c.anterior[-1])
            else:
                c.corpo.pop()
        for c in mortas:
            self.morrer(c)
        for c in self.vivas():
            h = c.corpo[0]
            for it in list(self.itens):
                if it.pos == h:
                    self.itens.remove(it)
                    self.comer(c, it)
            if self.portal and h == self.portal and self.resultado is None:
                self.entrar_portal()

    def morrer(self, c):
        j = self.j
        c.viva = False
        j.audio.tocar("bater")
        j.tremor.chacoalhar(16)
        for i, cel in enumerate(c.corpo[:80]):
            x, y = centro(cel)
            j.part.explosao(x, y, c.cor if i else WHITE, 5, 200 + 3 * i, 0.9, 4)
        self.combo = 0
        if self.modo == "duelo":
            if self.resultado is None:
                self.resultado = "rodada"
                self.fim_t = 1.1
        elif self.resultado is None:
            self.resultado = "morte"
            self.fim_t = 1.6

    def comer(self, c, it):
        j = self.j
        x, y = centro(it.pos)
        if it.tipo in ("estrela", "dourada"):
            self.combo = min(5, self.combo + 1) if self.combo_t > 0 else 1
            self.combo_t = 3.0
            self.max_combo = max(self.max_combo, self.combo)
            ganho = (10 if it.tipo == "estrela" else 50) * self.combo
            self.pontos += ganho
            self.estrelas += 1
            c.crescer += 2 if it.tipo == "estrela" else 3
            cor = ITENS[it.tipo][2]
            j.part.explosao(x, y, cor, 18 if it.tipo == "estrela" else 34, 240, 0.6, 4)
            j.textos.add(x, y - 24, f"+{ganho}" + (f"  x{self.combo}" if self.combo > 1 else ""), cor, 22)
            if it.tipo == "dourada":
                j.audio.tocar("dourada")
            else:
                j.audio.tocar("comer", 0.7 + 0.06 * self.combo)
            if self.modo == "classico":
                self.passo = max(0.055, self.passo * 0.97)
            elif self.modo == "infinito":
                self.passo = max(0.075, self.passo * 0.99)
            elif self.modo == "duelo":
                self.passo = max(0.07, self.passo * 0.985)
            else:
                self.passo = max(0.07, self.passo * 0.99)
            if it.tipo == "estrela":
                self.novo_item("estrela")
            if self.modo == "jornada":
                self.comidas_fase += 1
                if self.comidas_fase >= self.meta and self.portal is None:
                    self.portal = self.livre(longe_de=c.corpo[0])
                    j.audio.tocar("abrir")
                    j.aviso.mostrar("Portal aberto!", "entre nele para ir à próxima fase", FASES[self.fase][2], "estrela")
            # surpresas
            tipos = [i.tipo for i in self.itens]
            if "dourada" not in tipos and self.rnd.random() < 0.16:
                self.novo_item("dourada", 7.0)
            if self.rnd.random() < 0.08 and "lento" not in tipos:
                self.novo_item("lento", 9.0)
            if self.modo != "duelo" and self.rnd.random() < 0.07 and "fantasma" not in tipos and len(c.corpo) > 12:
                self.novo_item("fantasma", 9.0)
            return
        j.audio.tocar("item")
        nome, _, cor = ITENS[it.tipo]
        j.textos.add(x, y - 24, nome, cor, 22)
        j.part.explosao(x, y, cor, 24, 260, 0.6, 4)
        if it.tipo == "lento":
            self.lento = 5.0
        elif it.tipo == "fantasma":
            c.fantasma = 6.0

    def entrar_portal(self):
        j = self.j
        j.audio.tocar("portal")
        x, y = centro(self.portal)
        j.part.explosao(x, y, FASES[self.fase][2], 60, 400, 1.0, 5)
        self.pontos += 100 * (self.fase + 1)
        j.textos.add(x, y - 30, f"Fase completa! +{100 * (self.fase + 1)}", WHITE, 26)
        self.resultado = "vitoria" if self.fase == len(FASES) - 1 else "fase"
        self.fim_t = 1.4
        for c in self.cobras:
            c.viva = False if self.resultado == "fase" else c.viva

    def atualizar(self, dt):
        self.t += dt
        for c in self.cobras:
            c.fantasma = max(0.0, c.fantasma - dt)
            c.piscar -= dt
            if c.piscar < -0.12:
                c.piscar = random.uniform(2, 5)
        for it in self.itens:
            it.t += dt
            if it.vida is not None:
                it.vida -= dt
        self.itens = [i for i in self.itens if i.vida is None or i.vida > 0]
        if self.fim_t is not None:
            self.fim_t -= dt
            return
        if self.espera > 0:
            self.espera -= dt
            return
        self.combo_t = max(0.0, self.combo_t - dt)
        if self.combo_t <= 0:
            self.combo = 0
        self.lento = max(0.0, self.lento - dt)
        passo = self.passo * (1.6 if self.lento > 0 else 1.0)
        self.acc += dt
        while self.acc >= passo and self.fim_t is None:
            self.acc -= passo
            self.avancar()
        self.j.metas(self)

    def k_interp(self):
        if self.fim_t is not None or self.espera > 0:
            return 1.0
        passo = self.passo * (1.6 if self.lento > 0 else 1.0)
        return min(1.0, self.acc / passo)

    # ---- desenho
    def desenhar(self, d, t, ox, oy):
        k = self.k_interp()
        if self.portal:
            x, y = centro(self.portal)
            cor = FASES[self.fase][2]
            sj.brilho(d, (x + ox, y + oy), 70, cor, 0.8)
            for i in range(3):
                r = 8 + i * 7 + 3 * math.sin(t * 5 + i)
                pygame.draw.circle(d, sj.mistura(cor, WHITE, i * 0.3), (int(x + ox), int(y + oy)), int(r), 2)
            a = t * 4
            for i in range(4):
                aa = a + i * math.pi / 2
                pygame.draw.circle(d, WHITE, (int(x + ox + math.cos(aa) * 22), int(y + oy + math.sin(aa) * 22)), 2)
        for it in self.itens:
            x, y = centro(it.pos)
            desenhar_item(d, it.tipo, x + ox, y + oy, it.t + t, 1.0, it.vida)
        for c in self.cobras:
            if not c.viva and self.resultado not in ("fase", "vitoria"):
                continue
            if not c.viva and self.resultado == "fase":
                continue
            pts = []
            for i, b in enumerate(c.corpo):
                a = c.anterior[i] if i < len(c.anterior) else c.anterior[-1]
                bx, by = centro(b)
                ax, ay = centro(a)
                if abs(ax - bx) > CEL * 1.5 or abs(ay - by) > CEL * 1.5:
                    ax, ay = bx, by
                pts.append((ax + (bx - ax) * k + ox, ay + (by - ay) * k + oy))
            # cabeça que atravessa a borda no Infinito aparece do outro lado já no passo seguinte
            cor = c.cor
            sj.brilho(d, pts[0], 60, cor, 0.45)
            desenhar_tubo(d, pts, cor, CEL * 0.46, t, c.fantasma > 0)
            hx, hy = pts[0]
            dx, dy = c.dir
            for lado in (-1, 1):
                ex = hx + dx * CEL * 0.12 + (-dy) * lado * CEL * 0.2
                ey = hy + dy * CEL * 0.12 + dx * lado * CEL * 0.2
                if c.piscar < 0:
                    pygame.draw.line(d, (10, 14, 32), (ex - 4, ey), (ex + 4, ey), 2)
                else:
                    pygame.draw.circle(d, WHITE, (int(ex), int(ey)), 6)
                    pygame.draw.circle(d, (10, 14, 32), (int(ex + dx * 2), int(ey + dy * 2)), 3)
            if int(t * 3 + c.idx) % 5 == 0 and (t * 3) % 1 < 0.3:   # língua de vez em quando
                lx, ly = hx + dx * CEL * 0.5, hy + dy * CEL * 0.5
                pygame.draw.line(d, RED, (lx, ly), (lx + dx * 10, ly + dy * 10), 2)


class Jogo:
    def __init__(self):
        self.tela = sj.abrir_tela("Sky Snake")
        self.clock = pygame.time.Clock()
        self.ctl = sj.Controles()
        self.audio = sj.Audio("sky-snake", EFEITOS)
        self.audio.preparar_musica(compor_musica)
        self.save = sj.Save("sky-snake")
        if "best" in self.save.d and not self.save.recorde("classico"):   # recorde da versão antiga
            self.save.d["recordes"]["classico"] = int(self.save.d.get("best", 0)) * 10
        self.part = sj.Particulas()
        self.textos = sj.Textos()
        self.tremor = sj.Tremor()
        self.aviso = sj.Aviso()
        self.trofeus = sj.Trofeus(self.aviso)
        self.estrelas_fundo = sj.Fundo(120, 9)
        self.vinheta = sj.vinheta()
        self.fundo = sj.fundo_gradiente((6, 8, 22), (14, 12, 38), [(40, 60, 150), (90, 40, 140)], 4)
        self.tabuleiros = {}
        self.estado = "titulo"
        self.sel = 0
        self.partida = None
        self.modo = "classico"
        self.fim_info = {}
        self.t = 0.0
        self.fade = 1.0

    def tabuleiro(self, p):
        """Tabuleiro pré-desenhado (quadriculado, borda e obstáculos com relevo)."""
        if p.modo == "jornada":
            base, cor = FASES[p.fase][1], FASES[p.fase][2]
        else:
            base, cor = TEMAS[p.modo]
        k = (p.modo, p.fase)
        if k in self.tabuleiros:
            return self.tabuleiros[k]
        w, h = COLS * CEL, ROWS * CEL
        s = pygame.Surface((w + 40, h + 40), pygame.SRCALPHA)
        r = pygame.Rect(20, 20, w, h)
        for i in range(20, 0, -2):
            pygame.draw.rect(s, (*cor, int(5 * (20 - i) / 20 * 3)), r.inflate(i * 2, i * 2), border_radius=14 + i)
        pygame.draw.rect(s, (*base, 255), r, border_radius=12)
        claro = sj.mistura(base, WHITE, 0.035)
        for x in range(COLS):
            for y in range(ROWS):
                if (x + y) % 2 == 0:
                    pygame.draw.rect(s, claro, (20 + x * CEL, 20 + y * CEL, CEL, CEL))
        for x in range(COLS):
            for y in range(ROWS):
                if (x, y) in p.obst:
                    rr = pygame.Rect(20 + x * CEL, 20 + y * CEL, CEL, CEL)
                    pygame.draw.rect(s, sj.mistura(base, (0, 0, 0), 0.6), rr.move(0, 4))
                    pygame.draw.rect(s, sj.mistura(base, cor, 0.32), rr)
                    pygame.draw.rect(s, sj.mistura(base, cor, 0.48), rr.inflate(-8, -8), border_radius=4)
                    pygame.draw.line(s, sj.mistura(base, cor, 0.85), rr.topleft, (rr.right - 1, rr.top), 2)
        if p.modo == "infinito":
            for i in range(0, w, 24):
                pygame.draw.line(s, (*cor, 160), (20 + i, 20), (20 + i + 12, 20), 2)
                pygame.draw.line(s, (*cor, 160), (20 + i, 20 + h - 2), (20 + i + 12, 20 + h - 2), 2)
            for i in range(0, h, 24):
                pygame.draw.line(s, (*cor, 160), (20, 20 + i), (20, 20 + i + 12), 2)
                pygame.draw.line(s, (*cor, 160), (20 + w - 2, 20 + i), (20 + w - 2, 20 + i + 12), 2)
        else:
            pygame.draw.rect(s, (*cor, 200), r, width=2, border_radius=12)
        self.tabuleiros[k] = s
        return s

    # ---- troféus
    def metas(self, p):
        st = self.save
        alvos = set()
        if p.estrelas >= 20:
            alvos.add("20")
        if p.estrelas >= 50:
            alvos.add("50")
        if p.max_combo >= 5:
            alvos.add("combo")
        if st.stat("estrelas") + p.estrelas - p.estrelas_contadas >= 500:
            alvos.add("total")
        novos = alvos - p.metas_feitas
        if not novos:
            return
        p.metas_feitas |= novos
        self.gravar_stats(p)
        self.trofeus.conferir()

    def gravar_stats(self, p):
        st = self.save
        if p.modo != "duelo":
            st.maximo("melhor_partida", p.estrelas)
        st.maximo("max_combo", p.max_combo)
        st.somar("estrelas", p.estrelas - p.estrelas_contadas)
        p.estrelas_contadas = p.estrelas
        st.gravar()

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
            self.quadro(dt)
            pygame.display.flip()

    def quadro(self, dt):
        if self.estado == "jogo":
            p = self.partida
            p.atualizar(dt)
            if p.fim_t is not None and p.fim_t <= 0:
                self.depois(p)
        if self.estado != "pausa":
            self.part.atualizar(dt)
            self.textos.atualizar(dt)
        self.desenhar(dt)

    def depois(self, p):
        """O que acontece quando a partida para (bateu, passou de fase, rodada do duelo)."""
        if p.resultado == "fase":
            self.gravar_stats(p)
            self.nova_partida(p.modo, p.fase + 1, p.pontos, p.vidas, herdar=p)
            self.aviso.mostrar(f"Fase {p.fase + 2}", FASES[p.fase + 1][0], FASES[p.fase + 1][2], "estrela")
            return
        if p.resultado == "morte" and p.modo == "jornada" and p.vidas > 1:
            self.gravar_stats(p)
            self.nova_partida(p.modo, p.fase, p.pontos, p.vidas - 1, herdar=p)
            self.aviso.mostrar(f"Restam {p.vidas - 1} vidas", f"Fase {p.fase + 1}: {FASES[p.fase][0]}", RED, "estrela")
            return
        if p.resultado == "rodada":
            vivas = p.vivas()
            v = list(p.vitorias)
            if len(vivas) == 1:
                v[vivas[0].idx] += 1
                vencedor = vivas[0].idx
            else:
                vencedor = None
            if max(v) >= 3:
                self.save.somar("duelos", 1)
                self.save.somar("partidas", 1)
                self.save.gravar()
                self.trofeus.conferir()
                self.fim_info = {"duelo": True, "vitorias": v, "vencedor": v.index(3)}
                self.audio.tocar("vitoria")
                self.estado, self.sel, self.fade = "fim", 0, 0.5
                return
            self.nova_partida("duelo", vitorias=v)
            self.audio.tocar("rodada")
            txt = f"Jogador {vencedor + 1} venceu a rodada" if vencedor is not None else "Empate"
            self.aviso.mostrar(txt, f"placar {v[0]} x {v[1]}", CORES_COBRA[vencedor] if vencedor is not None else WHITE, "estrela")
            return
        # fim de verdade (morte ou vitória da Jornada)
        st = self.save
        if p.resultado == "vitoria":
            st.d["stats"]["jornada_completa"] = 1
            self.audio.tocar("vitoria")
        self.gravar_stats(p)
        novo = st.novo_recorde(p.modo, p.pontos)
        st.somar("partidas", 1)
        st.gravar()
        self.trofeus.conferir()
        self.fim_info = {"pontos": p.pontos, "novo": novo and p.pontos > 0, "recorde": st.recorde(p.modo),
                         "estrelas": p.estrelas,
                         "tamanho": len(p.cobras[0].corpo), "combo": p.max_combo, "fase": p.fase + 1,
                         "vitoria": p.resultado == "vitoria", "modo": p.modo}
        self.estado, self.sel, self.fade = "fim", 0, 0.5

    def nova_partida(self, modo, fase=0, pontos=0, vidas=3, vitorias=None, herdar=None):
        self.modo = modo
        self.ctl.modo_um_teclado = modo != "duelo"
        p = Partida(self, modo, fase, pontos, vidas, vitorias)
        if herdar is not None:     # Jornada: estatísticas seguem de uma fase para a outra
            p.estrelas = herdar.estrelas
            p.estrelas_contadas = herdar.estrelas_contadas
            p.max_combo = herdar.max_combo
            p.metas_feitas = herdar.metas_feitas
        self.partida = p
        self.estado = "jogo"

    def comecar(self, modo):
        self.part.p.clear()
        self.textos.t.clear()
        self.nova_partida(modo)
        self.fade = 0.8
        self.audio.tocar("ok")
        if modo == "jornada":
            self.aviso.mostrar("Fase 1", FASES[0][0], FASES[0][2], "estrela")

    def itens_titulo(self):
        it = []
        for m, nome, det in MODOS:
            r = self.save.recorde(m)
            it.append((nome, f"recorde {r:,}".replace(",", ".") if r and m != "duelo" else det))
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
                elif a in DIRS:
                    alvo = jog if p.modo == "duelo" else 0
                    if alvo < len(p.cobras) and p.cobras[alvo].viva and p.cobras[alvo].virar(DIRS[a]):
                        self.audio.tocar("virar", 0.5)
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
            elif self.estado == "fim":
                if a in ("up", "down"):
                    self.sel = 1 - self.sel
                    self.audio.tocar("menu")
                elif a in ("a", "start"):
                    if self.sel == 0:
                        self.comecar(self.modo)
                    else:
                        self.estado, self.sel, self.fade = "titulo", [m for m, _, _ in MODOS].index(self.modo), 0.6
                        self.audio.tocar("voltar")
                elif a == "b":
                    self.estado, self.sel, self.fade = "titulo", 0, 0.6
        return True

    # ---- desenho
    def desenhar(self, dt):
        d = self.tela
        d.blit(self.fundo, (0, 0))
        self.estrelas_fundo.desenhar(d, dt, 8, self.t)
        if self.estado == "titulo":
            self.desenhar_titulo(d)
        else:
            p = self.partida
            ox, oy = self.tremor.offset(dt)
            d.blit(self.tabuleiro(p), (OX - 20 + ox, OY - 20 + oy))
            p.desenhar(d, self.t, ox, oy)
            self.part.desenhar(d, ox, oy)
            self.textos.desenhar(d, ox, oy)
            if p.lento > 0:
                sj.painel(d, (0, 0, LW, LH), (60, 30, 120), int(36 * min(1, p.lento)), 0)
            d.blit(self.vinheta, (0, 0))
            self.desenhar_hud(d, p)
            if p.espera > 0 and self.estado == "jogo":
                sj.texto(d, "Prepare-se", 44, WHITE, (LW / 2, LH / 2 - 40), alpha=int(255 * min(1, p.espera * 2)))
                if p.modo == "duelo":
                    sj.texto(d, "P1: setas ou 1º controle      P2: WASD ou 2º controle", 18, MUTED, (LW / 2, LH / 2 + 10),
                             bold=False, alpha=int(255 * min(1, p.espera * 2)))
            if self.estado == "pausa":
                self.desenhar_pausa(d)
            elif self.estado == "fim":
                self.desenhar_fim(d)
        self.aviso.desenhar(d, dt)
        if self.fade > 0:
            self.fade = max(0.0, self.fade - dt * 2.5)
            sj.painel(d, (0, 0, LW, LH), (0, 0, 0), int(255 * min(1, self.fade)), 0)

    def desenhar_titulo(self, d):
        t = self.t
        # cobra de enfeite deslizando no rodapé e subindo pela direita
        pts = []
        for i in range(26):
            u = t * 2.2 - i * 0.16
            pts.append((760 + 330 * math.cos(u * 0.45), 160 + 70 * math.sin(u * 0.9)))
        sj.brilho(d, pts[0], 70, CYAN, 0.5)
        desenhar_tubo(d, pts, CYAN, 18, t, sombra=False)
        hx, hy = pts[0]
        vx, vy = pts[0][0] - pts[1][0], pts[0][1] - pts[1][1]
        m = max(0.01, math.hypot(vx, vy))
        vx, vy = vx / m, vy / m
        for lado in (-1, 1):
            ex, ey = hx + vx * 4 - vy * lado * 7, hy + vy * 4 + vx * lado * 7
            pygame.draw.circle(d, WHITE, (int(ex), int(ey)), 5)
            pygame.draw.circle(d, (10, 14, 32), (int(ex + vx * 2), int(ey + vy * 2)), 2)
        alvo = (760 + 330 * math.cos((t * 2.2 + 1.2) * 0.45), 160 + 70 * math.sin((t * 2.2 + 1.2) * 0.9))
        desenhar_item(d, "estrela", alvo[0], alvo[1], t)
        d.blit(self.vinheta, (0, 0))
        sj.brilho(d, (330, 150), 250, AMBER, 0.25)
        sj.texto(d, "SKY", 96, WHITE, (110, 150), "midleft")
        sj.texto(d, "SNAKE", 96, AMBER, (330, 150), "midleft")
        sj.texto(d, "coma as estrelas, cresça e não bata", 22, MUTED, (114, 215), "midleft", bold=False)
        sj.menu_vertical(d, self.itens_titulo(), self.sel, 110, 270, 440, 54, AMBER, t, ancora="left")
        r = pygame.Rect(650, 280, 520, 330)
        sj.painel(d, r, (10, 14, 34), 190, 20, (*AMBER, 60))
        sel_modo = MODOS[self.sel][0] if self.sel < len(MODOS) else ""
        descr = {"classico": "Paredes matam e a cobra acelera a cada estrela.",
                 "jornada": "8 fases com obstáculos. Junte as estrelas e entre no portal. 3 vidas.",
                 "infinito": "As bordas levam para o outro lado. Para jogar sem pressa.",
                 "duelo": "Dois jogadores: setas ou 1º controle contra WASD ou 2º controle."}.get(sel_modo, "")
        sj.texto(d, "COMO JOGAR", 18, AMBER, (r.x + 28, r.y + 30), "midleft")
        y = r.y + 78
        for tipo, (nome, desc, cor) in ITENS.items():
            desenhar_item(d, tipo, r.x + 48, y, t, 0.85)
            sj.texto(d, nome, 19, WHITE, (r.x + 82, y - 9), "midleft")
            sj.texto(d, desc, 15, MUTED, (r.x + 82, y + 12), "midleft", bold=False)
            y += 52
        sj.texto(d, "Comer seguido (até 3 s) sobe o combo até x5.", 15, MUTED, (r.x + 28, r.bottom - 54), "midleft", bold=False)
        if descr:
            sj.texto(d, descr, 15, AMBER, (r.x + 28, r.bottom - 26), "midleft", bold=False)
        sj.dica_botoes(d, [("A", "escolher"), ("B", "voltar ao SkyStation")])

    def desenhar_hud(self, d, p):
        y = OY - 30
        if p.modo == "duelo":
            for i, c in enumerate(p.cobras):
                x = OX + 4 if i == 0 else OX + COLS * CEL - 4
                sj.texto(d, f"P{i + 1}", 26, c.cor, (x, y), "midleft" if i == 0 else "midright")
                for k in range(3):
                    cx = x + 60 + k * 26 if i == 0 else x - 60 - k * 26
                    sj.estrela(d, (cx, y), 10, c.cor if k < p.vitorias[i] else (40, 48, 80))
            sj.texto(d, "DUELO  ·  melhor de 5", 18, WHITE, (LW / 2, y))
            return
        sj.texto(d, f"{p.pontos:,}".replace(",", "."), 32, WHITE, (OX + 4, y), "midleft")
        if p.combo > 1:
            cx = OX + 170
            sj.texto(d, f"x{p.combo}", 24, AMBER, (cx, y), "midleft")
            pygame.draw.rect(d, (40, 48, 80), (cx + 44, y - 3, 70, 6), border_radius=3)
            pygame.draw.rect(d, AMBER, (cx + 44, y - 3, 70 * p.combo_t / 3.0, 6), border_radius=3)
        if p.modo == "jornada":
            nome, _, cor = FASES[p.fase]
            sj.texto(d, f"FASE {p.fase + 1}  ·  {nome}", 18, cor, (LW / 2, y - 8))
            prog = min(1.0, p.comidas_fase / p.meta)
            pygame.draw.rect(d, (40, 48, 80), (LW / 2 - 90, y + 10, 180, 6), border_radius=3)
            pygame.draw.rect(d, cor, (LW / 2 - 90, y + 10, 180 * prog, 6), border_radius=3)
            sj.texto(d, f"{min(p.comidas_fase, p.meta)}/{p.meta}", 14, MUTED, (LW / 2 + 100, y + 13), "midleft", bold=False)
            for k in range(3):
                cx = OX + COLS * CEL - 220 - k * 26
                cheio = k < p.vidas
                c = RED if cheio else (40, 48, 80)
                pygame.draw.circle(d, c, (cx - 5, y - 3), 6)
                pygame.draw.circle(d, c, (cx + 5, y - 3), 6)
                pygame.draw.polygon(d, c, [(cx - 11, y - 1), (cx + 11, y - 1), (cx, y + 11)])
        else:
            nome = dict((m, n) for m, n, _ in MODOS)[p.modo]
            sj.texto(d, nome.upper(), 18, TEMAS[p.modo][1], (LW / 2, y))
        rec = max(self.save.recorde(p.modo), p.pontos)
        sj.texto(d, f"recorde {rec:,}".replace(",", "."), 18, MUTED, (OX + COLS * CEL - 4, y), "midright", bold=False)
        x = OX + 380
        for c in p.cobras:
            if c.fantasma > 0:
                desenhar_item(d, "fantasma", x, y, self.t, 0.7)
                pygame.draw.arc(d, ITENS["fantasma"][2], (x - 16, y - 16, 32, 32), math.pi / 2, math.pi / 2 + math.tau * c.fantasma / 6, 3)
                x += 44
        if p.lento > 0:
            desenhar_item(d, "lento", x, y, self.t, 0.7)
            pygame.draw.arc(d, VIOLET, (x - 16, y - 16, 32, 32), math.pi / 2, math.pi / 2 + math.tau * p.lento / 5, 3)

    def desenhar_pausa(self, d):
        sj.painel(d, (0, 0, LW, LH), (2, 4, 14), 170, 0)
        sj.texto(d, "PAUSA", 64, WHITE, (LW / 2, 220))
        sj.menu_vertical(d, [("Continuar", ""), ("Recomeçar", ""), ("Sair para o menu", "")], self.sel, LW / 2, 300, 400,
                         58, AMBER, self.t)
        sj.dica_botoes(d, [("A", "escolher"), ("START", "continuar")])

    def desenhar_fim(self, d):
        f = self.fim_info
        sj.painel(d, (0, 0, LW, LH), (2, 4, 14), 150, 0)
        r = pygame.Rect(LW / 2 - 330, 110, 660, 470)
        if f.get("duelo"):
            v = f["vencedor"]
            cor = CORES_COBRA[v]
            sj.painel(d, r, (10, 14, 34), 230, 24, (*cor, 140))
            sj.brilho(d, (LW / 2, r.y + 150), 200, cor, 0.35)
            sj.texto(d, f"JOGADOR {v + 1} VENCEU!", 48, cor, (LW / 2, r.y + 80))
            sj.texto(d, f"{f['vitorias'][0]}  x  {f['vitorias'][1]}", 72, WHITE, (LW / 2, r.y + 190))
            sj.texto(d, "placar do duelo", 18, MUTED, (LW / 2, r.y + 245), bold=False)
            sj.menu_vertical(d, [("Revanche", ""), ("Menu", "")], self.sel, LW / 2, r.y + 320, 360, 56, cor, self.t)
            return
        cor = GREEN if f["vitoria"] else PINK
        sj.painel(d, r, (10, 14, 34), 230, 24, (*cor, 120))
        sj.texto(d, "JORNADA COMPLETA!" if f["vitoria"] else "FIM DE JOGO", 48, cor, (LW / 2, r.y + 58))
        sj.texto(d, f"{f['pontos']:,}".replace(",", "."), 64, WHITE, (LW / 2, r.y + 140))
        if f["novo"]:
            k = 0.5 + 0.5 * math.sin(self.t * 6)
            sj.brilho(d, (LW / 2, r.y + 192), 120, AMBER, 0.3 + 0.2 * k)
            sj.texto(d, "NOVO RECORDE!", 26, AMBER, (LW / 2, r.y + 192))
        else:
            sj.texto(d, f"recorde {f['recorde']:,}".replace(",", "."), 22, MUTED, (LW / 2, r.y + 192), bold=False)
        dados = [("Estrelas", str(f["estrelas"])), ("Tamanho", str(f["tamanho"])), ("Maior combo", f"x{max(1, f['combo'])}")]
        if f["modo"] == "jornada":
            dados.append(("Fase", f"{f['fase']}/8"))
        larg = 600 / len(dados)
        for i, (k, v) in enumerate(dados):
            x = r.x + 30 + larg * (i + 0.5)
            sj.texto(d, v, 30, WHITE, (x, r.y + 258))
            sj.texto(d, k, 15, MUTED, (x, r.y + 290), bold=False)
        sj.menu_vertical(d, [("Jogar de novo", ""), ("Menu", "")], self.sel, LW / 2, r.y + 330, 360, 56, cor, self.t)


def main():
    Jogo().rodar()


if __name__ == "__main__":
    main()
    pygame.quit()
    sys.exit(0)
