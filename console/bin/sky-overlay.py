#!/usr/bin/env python3
"""SkyStation: tela do menu Home dentro do jogo (só desenha). Fase 8.1: visual no padrão do launcher.

13.58: o desenho segue o estilo escolhido em Temas (~/.config/skystation/estilo). Névoa, Cinema, Mosaico,
Neon, Terminal e Holo abrem uma janela no design do tema (classe Janela, mais abaixo); o Clássico (PS3)
continua com a barra cruzada descrita a seguir. SKY_OVERLAY_XMB=1 força a barra cruzada.

No tema Clássico, como no PS3, apertar Home no meio do jogo abre a barra cruzada por cima da imagem congelada:
categorias na horizontal (Jogo, Troféus, Notificações, Amigos, Ajustes, Energia) e itens na
vertical. Tudo é desenhado com antialiasing: ícones, cantos e brilhos são feitos em tamanho
4x e reduzidos (supersampling) e ficam guardados em cache, então o custo por quadro é baixo.

Quem lê os controles é o sky-home.py (que "segura" todos os dispositivos enquanto o menu
está aberto); ele manda para cá, pela entrada padrão, uma linha por comando:
    cats [json]      -> categorias: [{"id","title","icon","items":[{"t","sub"?,"kind"?,"acao"?,...}]}]
                        kind: "acao" (padrão) | "slider" | "trofeu" | "info" | "notif"
    sel <c> <i>      -> categoria e item selecionados
    vol <0-100> <0|1>-> volume atual e mudo
    bri <0-100|-1>   -> brilho atual (-1 = sem controle de brilho)
    info {json}      -> bateria, controles, temperatura e hora
    msg <texto>      -> aviso rápido (ex.: "Estado salvo")
    kb {json}        -> teclado virtual aberto (estado do skyteclado.Teclado.estado()); "kb" sozinho fecha
    quit             -> fechar
Uso: sky-overlay.py <título do jogo> [foto da tela congelada]
Teste sem tela:  SDL_VIDEODRIVER=dummy SKY_OVERLAY_PNG=/tmp/x.png sky-overlay.py "Jogo" < comandos
"""
import json
import math
import os
import queue
import sys
import threading
import time

import pygame

WHITE = (242, 246, 255)
MUTED = (169, 182, 216)
DIM = (109, 123, 163)
WARN = (255, 170, 90)
NIVEIS = {"bronze": (214, 140, 80), "prata": (205, 214, 230), "ouro": (255, 205, 70), "platina": (170, 220, 255)}
THEMES = {  # cores dos temas do launcher: (destaque, fundo escuro, fundo claro)
    "noite": ((79, 209, 255), (4, 8, 23), (13, 26, 74)),
    "oceano": ((95, 220, 255), (2, 18, 32), (6, 60, 92)),
    "aurora": ((84, 240, 184), (3, 16, 22), (10, 58, 60)),
    "crepusculo": ((255, 122, 208), (18, 6, 28), (70, 22, 80)),
    "brasa": ((255, 154, 82), (22, 8, 6), (84, 30, 14)),
    "grafite": ((207, 216, 234), (10, 11, 15), (38, 42, 54)),
}
SS = 4   # supersampling dos ícones e formas
ACOES_ICONE = {"resume": "play", "save": "save", "load": "load", "shot": "camera", "close": "x",
               "suspend": "moon", "reboot": "refresh", "poweroff": "power", "limpar": "trash",
               "volume": "speaker", "brilho": "sun", "amigo": "friends", "voltar_amigos": "friends",
               "escrever": "bell", "rapida": "bell", "convidar": "pad"}


def reader(q):
    for line in sys.stdin:
        q.put(line.rstrip("\n"))
    q.put("quit")


def theme():
    try:
        with open(os.path.expanduser("~/.config/skystation/tema")) as f:
            key = f.read().strip()
    except OSError:
        key = "auto"
    if key not in THEMES:
        h = time.localtime().tm_hour
        key = "oceano" if 6 <= h < 11 else "aurora" if 11 <= h < 17 else "crepusculo" if 17 <= h < 20 else "noite"
    return THEMES[key]


def mix(a, b, k):
    return tuple(int(a[i] + (b[i] - a[i]) * k) for i in range(3))


def blur(surf, k=8):
    """Desfoque barato: reduz e amplia duas vezes (smoothscale é bilinear)."""
    w, h = surf.get_size()
    for f in (k, max(1, k // 2)):
        small = pygame.transform.smoothscale(surf, (max(1, w // f), max(1, h // f)))
        surf = pygame.transform.smoothscale(small, (w, h))
    return surf


# ------------------------------------------------------------------ formas com antialiasing (cache)
_cache = {}


def rrect(w, h, r, color, alpha=255, border=None, bw=0):
    """Retângulo arredondado suave (desenhado em 4x e reduzido)."""
    key = ("rr", w, h, r, color, alpha, border, bw)
    if key not in _cache:
        big = pygame.Surface((max(1, w * SS), max(1, h * SS)), pygame.SRCALPHA)
        pygame.draw.rect(big, (*color, alpha), (0, 0, w * SS, h * SS), border_radius=r * SS)
        if border and bw:
            pygame.draw.rect(big, border, (0, 0, w * SS, h * SS), width=bw * SS, border_radius=r * SS)
        _cache[key] = pygame.transform.smoothscale(big, (max(1, w), max(1, h)))
    return _cache[key]


def glow(w, h, color, alpha):
    """Mancha de luz suave (fundo do item e da categoria selecionados)."""
    key = ("gl", w, h, color, alpha)
    if key not in _cache:
        pad = h
        s = pygame.Surface((w + pad * 2, h + pad * 2), pygame.SRCALPHA)
        pygame.draw.rect(s, (*color, alpha), (pad, pad, w, h), border_radius=h // 2)
        _cache[key] = blur(s, 8)
    return _cache[key]


def icon(kind, size, color):
    """Ícones no mesmo desenho do launcher (preenchidos), com antialiasing."""
    key = ("ic", kind, size, color)
    if key in _cache:
        return _cache[key]
    S = size * SS
    sf = pygame.Surface((S, S), pygame.SRCALPHA)
    c = (S / 2, S / 2)
    col = (*color, 255)
    hole = (0, 0, 0, 0)
    lw = max(2, int(S * 0.08))

    def P(x, y):
        return (c[0] + x * S, c[1] + y * S)

    def circ(x, y, r, colr=col, w=0):
        pygame.draw.circle(sf, colr, P(x, y), r * S, w)

    def rect(x, y, w, h, colr=col, r=0, width=0):
        pygame.draw.rect(sf, colr, pygame.Rect(P(x, y), (w * S, h * S)), width, border_radius=int(r * S))

    def line(a, b, w=lw, colr=col):
        pygame.draw.line(sf, colr, P(*a), P(*b), w)
        pygame.draw.circle(sf, colr, P(*a), w / 2)
        pygame.draw.circle(sf, colr, P(*b), w / 2)

    def arc(x, y, r, a0, a1, w=lw):
        n = 40
        pts = [P(x + math.cos(a0 + (a1 - a0) * i / n) * r, y - math.sin(a0 + (a1 - a0) * i / n) * r)
               for i in range(n + 1)]
        pygame.draw.lines(sf, col, False, pts, w)
        for p in (pts[0], pts[-1]):
            pygame.draw.circle(sf, col, p, w / 2)

    if kind == "pad":
        rect(-0.44, -0.20, 0.88, 0.40, r=0.18)
        circ(-0.28, 0.14, 0.17)
        circ(0.28, 0.14, 0.17)
        rect(-0.33, -0.03, 0.16, 0.05, hole)
        rect(-0.275, -0.085, 0.05, 0.16, hole)
        for ox, oy in ((0.25, -0.06), (0.33, 0.01), (0.17, 0.01), (0.25, 0.08)):
            circ(ox, oy, 0.035, hole)
    elif kind == "trophy":
        pygame.draw.polygon(sf, col, [P(-0.26, -0.36), P(0.26, -0.36), P(0.18, 0.04), P(-0.18, 0.04)])
        arc(-0.26, -0.2, 0.12, math.pi * 0.5, math.pi * 1.5)
        arc(0.26, -0.2, 0.12, -math.pi * 0.5, math.pi * 0.5)
        rect(-0.045, 0.04, 0.09, 0.2)
        rect(-0.2, 0.23, 0.4, 0.1, r=0.03)
    elif kind == "gear":
        for i in range(8):
            a = i * math.tau / 8
            line((math.cos(a) * 0.3, math.sin(a) * 0.3), (math.cos(a) * 0.44, math.sin(a) * 0.44), int(S * 0.14))
        circ(0, 0, 0.33)
        circ(0, 0, 0.14, hole)
    elif kind == "power":
        arc(0, 0.02, 0.33, math.pi / 2 + 0.62, math.pi / 2 - 0.62 + math.tau, int(lw * 1.25))
        line((0, -0.42), (0, -0.04), int(lw * 1.25))
    elif kind == "bell":
        pygame.draw.polygon(sf, col, [P(-0.30, 0.20), P(-0.22, 0.05), P(-0.22, -0.12), P(-0.12, -0.28),
                                      P(0.12, -0.28), P(0.22, -0.12), P(0.22, 0.05), P(0.30, 0.20)])
        circ(0, -0.17, 0.2)
        rect(-0.34, 0.16, 0.68, 0.08, r=0.04)
        circ(0, 0.31, 0.07)
        circ(0, -0.39, 0.045)
    elif kind == "friends":
        circ(-0.14, -0.16, 0.15)
        pygame.draw.ellipse(sf, col, pygame.Rect(P(-0.38, 0.04), (0.48 * S, 0.42 * S)))
        rect(-0.38, 0.25, 0.48, 0.2, hole)
        circ(0.2, -0.1, 0.12)
        pygame.draw.ellipse(sf, col, pygame.Rect(P(0.02, 0.08), (0.38 * S, 0.34 * S)))
        rect(0.02, 0.26, 0.38, 0.2, hole)
    elif kind == "lock":
        rect(-0.24, -0.04, 0.48, 0.38, r=0.06)
        arc(0, -0.04, 0.15, 0, math.pi)
        circ(0, 0.13, 0.05, hole)
    elif kind == "info":
        pygame.draw.circle(sf, col, P(0, 0), 0.4 * S, lw)
        circ(0, -0.18, 0.055)
        line((0, -0.04), (0, 0.22), int(lw * 1.2))
    elif kind == "disc":
        pygame.draw.circle(sf, col, P(0, 0), 0.42 * S, lw)
        circ(0, 0, 0.1, col, lw)
    elif kind == "drive":
        rect(-0.42, -0.2, 0.84, 0.4, r=0.08, width=lw)
        circ(0.26, 0, 0.05)
        line((-0.28, 0), (0.06, 0))
    elif kind == "battery":
        rect(-0.38, -0.18, 0.68, 0.36, r=0.07, width=lw)
        rect(0.3, -0.08, 0.08, 0.16)
        rect(-0.3, -0.1, 0.38, 0.2)
    elif kind == "download":
        line((0, -0.36), (0, 0.1), int(lw * 1.2))
        pygame.draw.polygon(sf, col, [P(-0.18, 0.0), P(0.18, 0.0), P(0, 0.22)])
        line((-0.34, 0.34), (0.34, 0.34), int(lw * 1.2))
    elif kind == "monitor":
        rect(-0.42, -0.32, 0.84, 0.52, r=0.05, width=lw)
        line((0, 0.2), (0, 0.34))
        line((-0.18, 0.36), (0.18, 0.36))
    elif kind == "usb":
        line((0, 0.38), (0, -0.26))
        pygame.draw.polygon(sf, col, [P(0, -0.42), P(-0.1, -0.24), P(0.1, -0.24)])
        line((0, 0.12), (-0.2, -0.02))
        circ(-0.2, -0.06, 0.06)
        line((0, 0.2), (0.2, 0.06))
        rect(0.15, -0.02, 0.1, 0.1)
    elif kind == "thermo":
        rect(-0.08, -0.38, 0.16, 0.5, r=0.08, width=lw)
        circ(0, 0.22, 0.14)
    elif kind == "speaker":
        pygame.draw.polygon(sf, col, [P(-0.36, -0.12), P(-0.18, -0.12), P(0.02, -0.32), P(0.02, 0.32),
                                      P(-0.18, 0.12), P(-0.36, 0.12)])
        arc(0.06, 0, 0.18, -0.9, 0.9)
        arc(0.06, 0, 0.32, -0.9, 0.9)
    elif kind == "sun":
        circ(0, 0, 0.17)
        for i in range(8):
            a = i * math.tau / 8
            line((math.cos(a) * 0.28, math.sin(a) * 0.28), (math.cos(a) * 0.4, math.sin(a) * 0.4))
    elif kind == "play":
        pygame.draw.polygon(sf, col, [P(-0.16, -0.3), P(0.3, 0), P(-0.16, 0.3)])
    elif kind == "x":
        line((-0.22, -0.22), (0.22, 0.22), int(lw * 1.2))
        line((0.22, -0.22), (-0.22, 0.22), int(lw * 1.2))
    elif kind == "save":
        rect(-0.32, -0.34, 0.64, 0.68, r=0.06, width=lw)
        rect(-0.16, -0.34, 0.32, 0.2)
        rect(-0.2, 0.08, 0.4, 0.2, r=0.03, width=lw)
    elif kind == "load":
        arc(0, 0, 0.32, math.pi * 0.35, math.pi * 1.9, int(lw * 1.1))
        tip = P(math.cos(math.pi * 0.35) * 0.32, -math.sin(math.pi * 0.35) * 0.32)
        pygame.draw.polygon(sf, col, [(tip[0] - S * 0.14, tip[1] - S * 0.06), (tip[0] + S * 0.06, tip[1] - S * 0.14),
                                      (tip[0] + S * 0.04, tip[1] + S * 0.08)])
    elif kind == "camera":
        rect(-0.42, -0.2, 0.84, 0.5, r=0.1, width=lw)
        rect(-0.16, -0.3, 0.32, 0.1)
        pygame.draw.circle(sf, col, P(0, 0.05), 0.14 * S, lw)
    elif kind == "moon":
        circ(0, 0, 0.33)
        circ(0.15, -0.12, 0.29, hole)
    elif kind == "refresh":
        arc(0, 0, 0.32, math.pi * 0.65, math.pi * 2.45, int(lw * 1.1))
    elif kind == "trash":
        rect(-0.24, -0.18, 0.48, 0.5, r=0.05, width=lw)
        line((-0.32, -0.24), (0.32, -0.24))
        rect(-0.1, -0.34, 0.2, 0.08, r=0.03)
        line((-0.08, -0.06), (-0.08, 0.2))
        line((0.08, -0.06), (0.08, 0.2))
    else:
        pygame.draw.circle(sf, col, P(0, 0), 0.3 * S, lw)
    out = pygame.transform.smoothscale(sf, (size, size))
    _cache[key] = out
    return out


def make_background(path, size, base_dark, base_light, accent):
    """Jogo congelado desfocado + véu escuro + a "onda" do XMB, desenhados uma vez só."""
    W, H = size
    surf = pygame.Surface(size)
    ok = False
    try:
        if path and os.path.exists(path):
            img = pygame.image.load(path).convert()
            surf = blur(pygame.transform.smoothscale(img, size), 10)
            ok = True
    except pygame.error:
        pass
    veil = pygame.Surface(size, pygame.SRCALPHA)
    for y in range(H):
        k = y / max(1, H - 1)
        veil.fill((*mix(base_dark, base_light, 0.30 + 0.5 * k), 205 if ok else 255), (0, y, W, 1))
    surf.blit(veil, (0, 0))
    # onda: várias curvas finas desenhadas em 2x e reduzidas (antialiasing), com um brilho em volta
    ow, oh = W * 2, H * 2
    wave = pygame.Surface((ow, oh), pygame.SRCALPHA)
    for i in range(9):
        pts = []
        amp = oh * (0.045 + 0.011 * i)
        ph = i * 0.38
        for x in range(0, ow + 16, 16):
            u = x / ow
            y = oh * 0.80 + math.sin(u * 5.2 + ph) * amp + math.sin(u * 11.0 + ph * 2.1) * amp * 0.25 - i * oh * 0.008
            pts.append((x, y))
        forte = i in (3, 4)
        pygame.draw.lines(wave, (*mix(accent, WHITE, 0.3), 70 if forte else 28), False, pts, 3 if forte else 2)
    wave = pygame.transform.smoothscale(wave, size)
    surf.blit(blur(wave.copy(), 6), (0, 0))
    surf.blit(wave, (0, 0))
    return surf


_txt = {}


def render(font, text, color):
    """8.1.3: texto renderizado uma vez e reaproveitado (render de fonte é o que mais pesava por quadro)."""
    key = (id(font), text, color)
    sf = _txt.get(key)
    if sf is None:
        if len(_txt) > 600:
            _txt.clear()
        sf = _txt[key] = font.render(text, True, color)
    return sf


def fit(font, text, max_w):
    if font.size(text)[0] <= max_w:
        return text
    while text and font.size(text + "…")[0] > max_w:
        text = text[:-1]
    return text + "…"


def ease(cur, target, dt, speed=13.0):
    return target + (cur - target) * math.exp(-speed * dt)


def shadow_text(screen, font, txt, color, pos, alpha=255):
    sh = render(font, txt, (0, 0, 0))
    sh.set_alpha(int(alpha * 0.45))
    screen.blit(sh, (pos[0], pos[1] + 2))
    sf = render(font, txt, color)
    sf.set_alpha(alpha)
    screen.blit(sf, pos)
    return sf.get_width()


_AVATARES = {}


def avatar_img(id_, tamanho):
    """Ícone de perfil da SkyNetwork (PNG em ../avatares), já no tamanho; None se não existe."""
    chave = (id_, tamanho)
    if chave not in _AVATARES:
        img = None
        if id_.isidentifier():
            p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "avatares", id_ + ".png")
            try:
                img = pygame.transform.smoothscale(pygame.image.load(p).convert_alpha(), (tamanho, tamanho))
            except (pygame.error, FileNotFoundError, OSError):
                img = None
        _AVATARES[chave] = img
    return _AVATARES[chave]


def quebrar(font, texto, largura):
    """Quebra o texto em linhas que cabem na largura (por palavra; palavra enorme é cortada)."""
    linhas, atual = [], ""
    for palavra in str(texto).split():
        while font.size(palavra)[0] > largura and len(palavra) > 1:
            corte = len(palavra)
            while corte > 1 and font.size(palavra[:corte])[0] > largura:
                corte -= 1
            if atual:
                linhas.append(atual)
                atual = ""
            linhas.append(palavra[:corte])
            palavra = palavra[corte:]
        tentativa = (atual + " " + palavra).strip()
        if font.size(tentativa)[0] <= largura:
            atual = tentativa
        else:
            linhas.append(atual)
            atual = palavra
    if atual:
        linhas.append(atual)
    return linhas or [""]


def desenhar_conversa(screen, msgs, x0, y0, x1, y1, s, accent, F):
    """Fase 10: a conversa com um amigo, em balões, de baixo para cima (a mais nova embaixo)."""
    f_msg, f_q = F(18), F(12)
    largura = x1 - x0
    screen.blit(rrect(largura, y1 - y0, int(20 * s), (0, 0, 0), 90, (*accent, 50), 1), (x0, y0))
    pad = int(16 * s)
    max_b = int(largura * 0.8)
    y = y1 - pad
    for m in reversed(msgs):
        linhas = quebrar(f_msg, m.get("texto", ""), max_b - 2 * pad)[:6]
        lh = f_msg.get_linesize()
        bw = min(max_b, max(f_msg.size(l)[0] for l in linhas) + 2 * pad)
        bh = len(linhas) * lh + int(16 * s)
        quando = m.get("quando", "")
        qh = f_q.get_linesize() if quando else 0
        if y - bh - qh - int(10 * s) < y0 + pad:
            break
        y -= qh
        if m.get("sistema"):
            bx, cor_f, cor_t, alfa = x0 + (largura - bw) // 2, (255, 255, 255), MUTED, 0
        elif m.get("minha"):
            bx, cor_f, cor_t, alfa = x1 - pad - bw, accent, WHITE, 70
        else:
            bx, cor_f, cor_t, alfa = x0 + pad, (255, 255, 255), WHITE, 34
        if quando:
            q = render(f_q, quando, DIM)
            screen.blit(q, (bx + (bw - q.get_width() if m.get("minha") else 0), y))
        y -= bh
        if alfa:
            screen.blit(rrect(bw, bh, int(14 * s), cor_f, alfa), (bx, y))
        for i, l in enumerate(linhas):
            screen.blit(render(f_msg, l, cor_t), (bx + pad, y + int(8 * s) + i * lh))
        y -= int(10 * s)


def desenhar_teclado(screen, kb, W, H, s, accent, dark, F):
    """Teclado virtual (Fase 10): painel na parte de baixo, com o texto em cima e as teclas embaixo."""
    linhas = kb.get("linhas", [])
    if not linhas:
        return
    f_tit, f_txt, f_key, f_cnt = F(16), F(26), F(22, True), F(13)
    cols = max(len(r) for r in linhas)
    kw, kh, gap = int(74 * s), int(54 * s), int(8 * s)
    grid_w = cols * kw + (cols - 1) * gap
    pad = int(26 * s)
    campo_h = int(70 * s)
    painel_w = grid_w + 2 * pad
    painel_h = pad + int(22 * s) + campo_h + int(16 * s) + len(linhas) * (kh + gap) - gap + pad
    px = (W - painel_w) // 2
    py = H - painel_h - int(70 * s)
    # escurece o menu atrás: o teclado é o foco
    sombra = pygame.Surface((W, H), pygame.SRCALPHA)
    sombra.fill((0, 0, 0, 120))
    screen.blit(sombra, (0, 0))
    screen.blit(rrect(painel_w, painel_h, int(22 * s), mix(dark, (0, 0, 0), 0.25), 235, (*accent, 120), 1), (px, py))
    y = py + pad
    screen.blit(render(f_tit, fit(f_tit, kb.get("titulo", ""), painel_w - 2 * pad), MUTED), (px + pad, y))
    cnt = render(f_cnt, f"{len(kb.get('texto', ''))}/{kb.get('limite', 280)}", DIM)
    screen.blit(cnt, (px + painel_w - pad - cnt.get_width(), y + int(3 * s)))
    y += int(22 * s)
    screen.blit(rrect(grid_w, campo_h, int(14 * s), (255, 255, 255), 22, (*accent, 90), 1), (px + pad, y))
    texto = kb.get("texto", "")
    # mostra o fim do texto (onde está o cursor) quando ele não cabe
    vis = texto
    while vis and f_txt.size(vis + "|")[0] > grid_w - int(36 * s):
        vis = vis[1:]
    piscando = int(time.monotonic() * 2) % 2 == 0
    ts = render(f_txt, (("…" if vis != texto else "") + vis) + ("|" if piscando else " "), WHITE)
    if not texto:
        ts = render(f_txt, "Escreva com o controle…" if not piscando else "|", DIM)
    screen.blit(ts, (px + pad + int(18 * s), y + (campo_h - ts.get_height()) // 2))
    y += campo_h + int(16 * s)
    r_sel, c_sel = kb.get("r", 0), kb.get("c", 0)
    for r, row in enumerate(linhas):
        n = len(row)
        # linhas com menos teclas (a última) usam teclas mais largas, ocupando a mesma largura
        w_k = (grid_w - (n - 1) * gap) / n
        for c, k in enumerate(row):
            x = px + pad + int(c * (w_k + gap))
            on = r == r_sel and c == c_sel
            especial = r == len(linhas) - 1
            ativo = (k == "⇧" and kb.get("shift")) or (k == "ABC" and kb.get("simbolos"))
            if on:
                gl = glow(int(w_k), kh, accent, 70)
                screen.blit(gl, (x - kh, y - kh))
                fundo = rrect(int(w_k), kh, int(12 * s), accent, 255)
                cor = dark
            else:
                fundo = rrect(int(w_k), kh, int(12 * s), (255, 255, 255), 46 if ativo else (20 if especial else 30))
                cor = accent if ativo else (MUTED if especial else WHITE)
            screen.blit(fundo, (x, y))
            if k == "Enviar" and not on:
                screen.blit(rrect(int(w_k), kh, int(12 * s), accent, 70), (x, y))
                cor = WHITE
            ks = render(f_key, k, cor)
            screen.blit(ks, (x + (int(w_k) - ks.get_width()) // 2, y + (kh - ks.get_height()) // 2))
        y += kh + gap


def dicas(kb, cats, sc, items, si):
    """Os botões do rodapé para o que está em foco (os mesmos nos dois desenhos)."""
    sel_kind = items[si].get("kind", "acao") if items else ""
    sel_acao = items[si].get("acao", "") if items else ""
    if kb:
        return [("✕", "Tecla"), ("□", "Apagar"), ("△", "Símbolos"), ("L2", "Maiúsc."), ("R1", "Espaço"),
                ("R2", "Enviar"), ("○", "Cancelar")]
    if sel_acao == "amigo":
        return [("◀ ▶", "Categorias"), ("A", "Conversar"), ("B", "Voltar ao jogo")]
    if cats[sc].get("id") == "amigos" and sel_acao in ("voltar_amigos", "escrever", "rapida", "convidar", "nada"):
        return [("A", "Escrever" if sel_acao == "escrever" else "Confirmar"), ("B", "Voltar aos amigos")]
    if sel_kind == "slider":
        return [("◀ ▶", "Ajustar"), ("L1 R1", "Categorias"), ("B", "Voltar ao jogo")]
    return [("◀ ▶", "Categorias"), ("A", "Apagar" if sel_kind == "notif" else "Confirmar"), ("B", "Voltar ao jogo")]


def desenhar_aviso(screen, msg, msg_t, now, W, H, s, accent, f_item):
    if msg and now - msg_t < 2.5:
        fade = min(1.0, (2.5 - (now - msg_t)) / 0.3)
        surf = render(f_item, msg, WHITE)
        bw_, bh_ = surf.get_width() + int(56 * s), surf.get_height() + int(24 * s)
        box = rrect(bw_, bh_, bh_ // 2, (0, 0, 0), 170, (*accent, 140), 1).copy()
        box.set_alpha(int(255 * fade))
        bxp, byp = (W - bw_) // 2, H - int(130 * s)
        screen.blit(box, (bxp, byp))
        surf = surf.copy()
        surf.set_alpha(int(255 * fade))
        screen.blit(surf, (bxp + int(28 * s), byp + int(12 * s)))


# ------------------------------------------------------------------ 13.58: menu Home no design de cada tema
# Até a 13.57 o menu Home era sempre a barra cruzada do PS3 (com as cores do "Tema" antigo), mesmo com a tela
# inicial em Névoa, Holo, Neon… Agora ele segue o estilo escolhido em Temas (~/.config/skystation/estilo):
#   ps3       -> a barra cruzada de sempre (o tema Clássico continua igual);
#   os outros -> uma janela por cima do jogo, igual às janelas de Configurações/SkyNetwork daquele tema
#                (abas de ícones com L1/R1, linhas com ícone, rodapé com os botões), cada uma com o seu toque:
#                Névoa clara e macia, Holo com cantos chanfrados e grade, Terminal em fósforo verde com
#                linhas de varredura, Neon com chão quadriculado e brilho, Mosaico em blocos e Cinema com o
#                jogo congelado em tela cheia (como a pausa de um app de filmes).
ESTILOS = ("nevoa", "cinema", "mosaico", "neon", "terminal", "holo", "ps3")
DESTAQUE = {"cinema": "e8463c", "holo": "22d3ee", "mosaico": "c6f432", "nevoa": "0e7490", "terminal": "4ade80",
            "neon": "ff4fd8"}
PALETAS = {   # as mesmas cores das janelas do launcher (settings.gd, _tema)
    "nevoa": {"claro": True, "veu": (219, 227, 237, 204), "jan": (251, 252, 253), "barra": (238, 241, 245),
              "tinta": (16, 21, 28), "mudo": (91, 101, 115), "linha": (221, 227, 234, 255),
              "perigo": (212, 60, 76), "ok": (31, 158, 102), "raio": 26},
    "terminal": {"veu": (0, 5, 0, 219), "jan": (4, 11, 6), "barra": (11, 26, 14), "tinta": (184, 255, 200),
                 "mudo": (95, 168, 112), "linha": None, "perigo": (255, 107, 94), "ok": (60, 207, 142), "raio": 0},
    "neon": {"veu": (8, 0, 20, 184), "jan": (21, 12, 44), "barra": (33, 20, 63), "tinta": (246, 240, 255),
             "mudo": (171, 158, 216), "linha": None, "perigo": (255, 93, 108), "ok": (60, 207, 142), "raio": 22},
    "holo": {"veu": (0, 8, 15, 189), "jan": (7, 20, 30), "barra": (12, 33, 48), "tinta": (226, 247, 255),
             "mudo": (126, 167, 189), "linha": None, "perigo": (255, 93, 108), "ok": (60, 207, 142), "raio": 6},
    "mosaico": {"veu": (0, 0, 0, 158), "jan": (17, 22, 31), "barra": (26, 33, 48), "tinta": (242, 246, 255),
                "mudo": (154, 166, 196), "linha": (255, 255, 255, 26), "perigo": (255, 93, 108), "ok": (60, 207, 142),
                "raio": 18},
    "cinema": {"veu": (0, 0, 0, 158), "jan": (11, 12, 15), "barra": (30, 32, 38), "tinta": (245, 245, 247),
               "mudo": (170, 172, 182), "linha": (255, 255, 255, 26), "perigo": (255, 93, 108), "ok": (60, 207, 142),
               "raio": 6},
}
PERIGO_ACOES = {"close", "poweroff", "reboot", "pad_off"}
ICONE_ACAO_JAN = dict(ACOES_ICONE, shot_post="friends", pad_off="pad", pad_p1="pad", nada="info")


def _hex(h, padrao):
    try:
        h = h.strip().lstrip("#")
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    except (ValueError, AttributeError):
        return padrao


def _lum(c):
    return (0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]) / 255


def estilo_atual():
    """O estilo da tela inicial e a cor de destaque, como o launcher lê (main.gd: estilo, cor)."""
    conf = os.path.expanduser("~/.config/skystation")
    try:
        est = open(os.path.join(conf, "estilo")).read().strip()
    except OSError:
        est = "nevoa"
    est = {"linha": "cinema"}.get(est, est)
    if est not in ESTILOS:
        est = "nevoa"
    try:
        cor = open(os.path.join(conf, "cor")).read().strip()
    except OSError:
        cor = ""
    acc = _hex(cor or DESTAQUE.get(est, "4fd1ff"), (79, 209, 255))
    if est == "terminal":
        acc = (125, 255, 154)                     # as janelas do Terminal são sempre fósforo verde
    if est == "nevoa" and _lum(acc) > 0.45:
        acc = mix(acc, (0, 0, 0), 0.4)            # destaque claro some no fundo claro
    return est, acc


def chanfro(w, h, c, color, alpha=255, border=None, bw=0, cantos=(1, 0, 1, 0)):
    """Caixa com cantos cortados (Holo): cantos = (sup. esq., sup. dir., inf. dir., inf. esq.)."""
    key = ("ch", w, h, c, color, alpha, border, bw, cantos)
    if key not in _cache:
        S = SS
        big = pygame.Surface((max(1, w * S), max(1, h * S)), pygame.SRCALPHA)
        W_, H_, C = w * S, h * S, c * S
        a, b, d, e = (C * k for k in cantos)
        pts = [(a, 0), (W_ - b, 0), (W_, b), (W_, H_ - d), (W_ - d, H_), (e, H_), (0, H_ - e), (0, a)]
        pygame.draw.polygon(big, (*color, alpha), pts)
        if border and bw:
            pygame.draw.polygon(big, border, pts, bw * S)
        _cache[key] = pygame.transform.smoothscale(big, (max(1, w), max(1, h)))
    return _cache[key]


def botao_ps(kind, tam):
    """Os símbolos do controle desenhados (a fonte pode não ter ✕ ○ △ □): círculo claro com o símbolo."""
    key = ("ps", kind, tam)
    if key in _cache:
        return _cache[key]
    S = tam * SS
    sf = pygame.Surface((S, S), pygame.SRCALPHA)
    c = S / 2
    pygame.draw.circle(sf, (238, 242, 250, 255), (c, c), S / 2)
    pygame.draw.circle(sf, (190, 198, 214, 255), (c, c), S / 2, max(1, S // 22))
    lw = max(2, int(S * 0.12))
    r = S * 0.24
    if kind == "cruz":
        cor = (63, 120, 235, 255)
        pygame.draw.line(sf, cor, (c - r, c - r), (c + r, c + r), lw)
        pygame.draw.line(sf, cor, (c - r, c + r), (c + r, c - r), lw)
    elif kind == "bola":
        pygame.draw.circle(sf, (226, 58, 82, 255), (c, c), r * 1.05, lw)
    elif kind == "triangulo":
        pts = [(c, c - r * 1.1), (c + r * 1.1, c + r * 0.8), (c - r * 1.1, c + r * 0.8)]
        pygame.draw.polygon(sf, (36, 168, 120, 255), pts, lw)
    else:
        pygame.draw.rect(sf, (214, 84, 170, 255), (c - r, c - r, 2 * r, 2 * r), lw)
    _cache[key] = pygame.transform.smoothscale(sf, (tam, tam))
    return _cache[key]


BOTAO_DICA = {"A": "cruz", "✕": "cruz", "B": "bola", "○": "bola", "△": "triangulo", "□": "quadrado"}


def _miniatura(shot, w, h, raio):
    """A tela congelada do jogo, recortada no tamanho (cobre a área) e com os cantos arredondados."""
    try:
        img = pygame.image.load(shot).convert()
    except (pygame.error, FileNotFoundError, TypeError):
        return None
    iw, ih = img.get_size()
    k = max(w / iw, h / ih)
    img = pygame.transform.smoothscale(img, (max(1, int(iw * k)), max(1, int(ih * k))))
    sf = pygame.Surface((w, h), pygame.SRCALPHA)
    sf.blit(img, ((w - img.get_width()) // 2, (h - img.get_height()) // 2))
    if raio > 0:
        mask = pygame.Surface((w, h), pygame.SRCALPHA)
        mask.blit(rrect(w, h, raio, (255, 255, 255)), (0, 0))
        sf.blit(mask, (0, 0), special_flags=pygame.BLEND_RGBA_MIN)
    return sf


def _tela_congelada(shot, W, H):
    """A tela do jogo pausado, do tamanho da tela (primeiro quadro do menu, sem piscar preto)."""
    try:
        if shot and os.path.exists(shot):
            return pygame.transform.smoothscale(pygame.image.load(shot).convert(), (W, H))
    except pygame.error:
        pass
    return None


class Janela:
    """Desenha o menu Home como uma janela do tema (todos os estilos menos o Clássico PS3)."""

    def __init__(self, estilo, acc, W, H, s, F, shot, title):
        self.est, self.acc, self.W, self.H, self.s, self.F = estilo, acc, W, H, s, F
        p = dict(PALETAS.get(estilo, PALETAS["mosaico"]))
        p["linha"] = p["linha"] or (*acc, 95)
        self.p = p
        self.claro = p.get("claro", False)
        self.sobre_acc = (255, 255, 255) if _lum(acc) < 0.5 else (11, 15, 22)
        self.title, self.shot = title, shot
        self.mono = estilo == "terminal"
        S = int
        self.r = S(p["raio"] * s)
        if self.mono:
            nomes = "dejavusansmono,liberationmono,notosansmono,monospace"
            F = lambda px, b=False: pygame.font.SysFont(nomes, max(10, int(px * 0.92 * s)), bold=b)  # noqa: E731
            self.F = F
        self.f_tit, self.f_sub, self.f_item, self.f_item_on = F(26, True), F(15), F(19), F(19, True)
        self.f_small, self.f_tag, self.f_hint, self.f_big = F(14), F(12, True), F(15), F(30, True)
        self.f_hora = F(34, True)
        self.bg = self._fundo()
        self.cru = _tela_congelada(shot, W, H)   # 17/dez: o desfoque entra aos poucos sobre a tela do jogo
        m = int(48 * s)
        if estilo == "cinema":
            self.J = pygame.Rect(0, 0, W, H)
        else:
            self.J = pygame.Rect(m, int(36 * s), W - 2 * m, H - int(72 * s))
        self.janela = self._moldura() if estilo != "cinema" else None
        lado = int(300 * s) if estilo != "mosaico" else int(330 * s)
        self.lado = lado
        self.mini = None
        if shot and os.path.exists(shot):
            self.mini = _miniatura(shot, lado - int(40 * s), int((lado - int(40 * s)) * 9 / 16), max(0, self.r - int(6 * s)))
        self.rolagem = 0.0

    # ---------------------------------------------------------------- fundo e moldura (uma vez só)
    def _fundo(self):
        W, H, s, p, acc = self.W, self.H, self.s, self.p, self.acc
        surf = pygame.Surface((W, H))
        ok = False
        try:
            if self.shot and os.path.exists(self.shot):
                img = pygame.transform.smoothscale(pygame.image.load(self.shot).convert(), (W, H))
                surf = img if self.est == "cinema" else blur(img, 10)
                ok = True
        except pygame.error:
            pass
        if not ok:
            for y in range(H):
                surf.fill(mix(p["jan"], p["barra"], y / max(1, H - 1)), (0, y, W, 1))
        if self.est == "cinema":
            # a pausa de um app de filmes: o jogo inteiro, escurecido da esquerda e de baixo
            veu = pygame.Surface((W, H), pygame.SRCALPHA)
            for x in range(0, W, 2):
                k = max(0.0, 1 - x / (W * 0.72))
                veu.fill((*p["jan"], int(255 * min(1.0, 0.30 + 0.70 * k ** 0.8))), (x, 0, 2, H))
            surf.blit(veu, (0, 0))
            baixo = pygame.Surface((W, H), pygame.SRCALPHA)
            for y in range(H // 2, H):
                k = (y - H / 2) / (H / 2)
                baixo.fill((*p["jan"], int(230 * k ** 1.6)), (0, y, W, 1))
            surf.blit(baixo, (0, 0))
            cima = pygame.Surface((W, int(H * 0.22)), pygame.SRCALPHA)   # o cabeçalho sempre legível
            for y in range(cima.get_height()):
                cima.fill((*p["jan"], int(220 * (1 - y / cima.get_height()) ** 1.4)), (0, y, W, 1))
            surf.blit(cima, (0, 0))
            return surf
        veu = pygame.Surface((W, H), pygame.SRCALPHA)
        veu.fill(p["veu"] if ok else (*p["veu"][:3], 255))
        surf.blit(veu, (0, 0))
        if self.est == "neon":   # chão quadriculado do Neon, com o horizonte brilhando
            chao = pygame.Surface((W, H), pygame.SRCALPHA)
            hz = int(H * 0.58)
            for i in range(-16, 17):
                pygame.draw.line(chao, (*acc, 70), (W / 2 + i * W * 0.03, hz), (W / 2 + i * W * 0.22, H), 1)
            y, d = hz, 6 * s
            while y < H:
                pygame.draw.line(chao, (*acc, 60), (0, int(y)), (W, int(y)), 1)
                d *= 1.25
                y += d
            pygame.draw.line(chao, (*acc, 150), (0, hz), (W, hz), 2)
            surf.blit(blur(chao.copy(), 4), (0, 0))
            surf.blit(chao, (0, 0))
        elif self.est == "holo":  # grade técnica bem fraca
            grade = pygame.Surface((W, H), pygame.SRCALPHA)
            passo = int(40 * s)
            for x in range(0, W, passo):
                pygame.draw.line(grade, (*acc, 16), (x, 0), (x, H))
            for y in range(0, H, passo):
                pygame.draw.line(grade, (*acc, 16), (0, y), (W, y))
            surf.blit(grade, (0, 0))
        return surf

    def _moldura(self):
        J, s, p, acc = self.J, self.s, self.p, self.acc
        sf = pygame.Surface((self.W, self.H), pygame.SRCALPHA)
        w, h = J.size
        if self.est == "holo":
            c = int(22 * s)
            sf.blit(chanfro(w, h, c, (0, 0, 0), 110), (J.x, J.y + int(14 * s)))
            sf.blit(chanfro(w, h, c, p["jan"], 246, (*acc, 120), 1), J.topleft)
            pygame.draw.line(sf, (*acc, 200), (J.x + c + int(20 * s), J.y + 1), (J.right - int(40 * s), J.y + 1), 2)
            return sf
        if self.est == "neon":   # contorno com brilho, como as capas do carrossel
            brilho = pygame.Surface((self.W, self.H), pygame.SRCALPHA)
            brilho.blit(rrect(w, h, self.r, (0, 0, 0), 0, (*acc, 200), max(2, int(3 * s))), J.topleft)
            sf.blit(blur(brilho, 6), (0, 0))
        sombra = (0, 0, 0, 26) if self.claro else (0, 0, 0, 102)
        sf.blit(rrect(w, h, self.r + int(8 * s), sombra[:3], sombra[3]), (J.x, J.y + int(18 * s)))
        lin = p["linha"]
        sf.blit(rrect(w, h, self.r, p["jan"], 255, lin if len(lin) == 4 else (*lin, 255), 1), J.topleft)
        if not self.claro and self.r > 0 and self.est != "terminal":
            pygame.draw.line(sf, (*acc, 140), (J.x + self.r + int(20 * s), J.y + 1), (J.right - self.r - int(20 * s), J.y + 1), 2)
        return sf

    # ---------------------------------------------------------------- pedaços
    def _t(self, screen, font, txt, cor, pos, alpha=255):
        sf = render(font, txt, cor)
        if alpha < 255:
            sf = sf.copy()
            sf.set_alpha(alpha)
        screen.blit(sf, pos)
        return sf

    def _caixa(self, screen, rect, cor, alpha=255, borda=None, bw=0, raio=None):
        raio = self.r if raio is None else raio
        if self.est == "holo":
            screen.blit(chanfro(rect.w, rect.h, max(4, int(10 * self.s)), cor, alpha, borda, bw), rect.topleft)
        else:
            screen.blit(rrect(rect.w, rect.h, raio, cor, alpha, borda, bw), rect.topleft)

    def _tint(self, k):
        """Fundo do item em foco: a cor de destaque misturada com a janela."""
        return mix(self.p["jan"], self.acc, k)

    def _abas(self, screen, cats, sc, y, xd):
        """L1 [ícones das categorias, a atual com o nome] R1, alinhados à direita até xd. Devolve a largura."""
        s, p, acc = self.s, self.p, self.acc
        ic = int(28 * s)
        gap = int(14 * s)
        pill_h = int(46 * s)
        partes = []
        for k, c in enumerate(cats):
            if k == sc:
                lbl = render(self.f_item_on, c["title"], acc if not self.claro else acc)
                partes.append(("on", c, lbl, ic + int(10 * s) + lbl.get_width() + int(36 * s)))
            else:
                partes.append(("off", c, None, ic + int(16 * s)))
        l1 = render(self.f_tag, "L1", p["mudo"])
        larg_tecla = max(int(40 * s), l1.get_width() + int(18 * s))
        total = sum(w for *_, w in partes) + gap * (len(partes) - 1) + 2 * (larg_tecla + gap)
        x = xd - total
        x0 = x

        def tecla(txt):
            nonlocal x
            t_ = render(self.f_tag, txt, p["mudo"])
            r_ = pygame.Rect(x, y - int(18 * s), larg_tecla, int(36 * s))
            self._caixa(screen, r_, p["jan"], 255, (*p["mudo"], 120), 1, raio=min(self.r, int(9 * s)))
            screen.blit(t_, (r_.centerx - t_.get_width() // 2, r_.centery - t_.get_height() // 2))
            x += larg_tecla + gap

        tecla("L1")
        for modo, c, lbl, w in partes:
            if modo == "on":
                r_ = pygame.Rect(x, y - pill_h // 2, w, pill_h)
                self._caixa(screen, r_, self._tint(0.16 if not self.claro else 0.12), 255,
                            raio=pill_h // 2 if self.r >= int(14 * s) else self.r)
                screen.blit(icon(c.get("icon", "pad"), ic, acc), (x + int(16 * s), y - ic // 2))
                screen.blit(lbl, (x + int(16 * s) + ic + int(10 * s), y - lbl.get_height() // 2))
            else:
                screen.blit(icon(c.get("icon", "pad"), ic, p["mudo"]), (x + int(8 * s), y - ic // 2))
            x += w + gap
        tecla("R1")
        return xd - x0

    def _dicas(self, screen, hints, y):
        s, p = self.s, self.p
        x = self.J.right - int(40 * s)
        tam = int(30 * s)
        for k, label in reversed(hints):
            lt = render(self.f_hint, label, p["tinta"])
            x -= lt.get_width()
            screen.blit(lt, (x, y - lt.get_height() // 2))
            x -= int(10 * s)
            if k in BOTAO_DICA:
                b = botao_ps(BOTAO_DICA[k], tam)
                x -= tam
                screen.blit(b, (x, y - tam // 2))
            else:
                ks = render(self.f_tag, k, p["mudo"])
                pw = max(int(30 * s), ks.get_width() + int(16 * s))
                x -= pw
                self._caixa(screen, pygame.Rect(x, y - int(14 * s), pw, int(28 * s)), p["barra"], 255,
                            (*p["mudo"], 90), 1, raio=min(self.r, int(8 * s)))
                screen.blit(ks, (x + (pw - ks.get_width()) // 2, y - ks.get_height() // 2))
            x -= int(30 * s)

    def _chip(self, screen, rect, kind, valor, rotulo, alerta=False):
        s, p = self.s, self.p
        self._caixa(screen, rect, p["jan"] if self.est != "mosaico" else p["barra"], 255, p["linha"], 1,
                    raio=min(self.r, int(14 * s)))
        cor = WARN if alerta else self.acc
        ic = icon(kind, int(26 * s), cor)
        screen.blit(ic, (rect.x + int(12 * s), rect.centery - ic.get_height() // 2))
        tx = rect.x + int(48 * s)
        v = render(self.f_item_on, valor, WARN if alerta else p["tinta"])
        screen.blit(v, (tx, rect.centery - v.get_height() // 2))
        rt = render(self.f_small, fit(self.f_small, rotulo, rect.right - tx - v.get_width() - int(26 * s)), p["mudo"])
        screen.blit(rt, (rect.right - int(14 * s) - rt.get_width(), rect.centery - rt.get_height() // 2))

    def _cartao(self, screen, area, info):
        """O cartão da esquerda: o jogo congelado, o título, a hora e os chips (bateria, controles, temperatura)."""
        s, p, acc = self.s, self.p, self.acc
        if self.est != "mosaico":
            self._caixa(screen, area, p["barra"], 255 if not self.claro else 255)
        pad = int(20 * s)
        x, y = area.x + pad, area.y + pad
        larg = area.w - 2 * pad
        if self.mini is not None:
            if self.est == "mosaico":
                self._caixa(screen, pygame.Rect(area.x, area.y, area.w, self.mini.get_height() + 2 * pad), p["barra"])
            screen.blit(self.mini, (x, y))
            mh = self.mini.get_height()
            if self.est == "holo":
                for cx, cy, dx, dy in ((x, y, 1, 1), (x + larg, y, -1, 1), (x, y + mh, 1, -1), (x + larg, y + mh, -1, -1)):
                    L = int(16 * s)
                    pygame.draw.line(screen, acc, (cx, cy), (cx + dx * L, cy), 2)
                    pygame.draw.line(screen, acc, (cx, cy), (cx, cy + dy * L), 2)
            y += mh + int(18 * s) + (pad if self.est == "mosaico" else 0)
        tag = "> EM JOGO" if self.mono else ("[ EM JOGO ]" if self.est == "holo" else "EM JOGO")
        if not self.title:
            tag = "SKYSTATION"
        tg = render(self.f_tag, tag, acc)
        screen.blit(tg, (x, y))
        y += tg.get_height() + int(4 * s)
        for linha in quebrar(self.f_item_on, self.title or "Menu do sistema", larg)[:2]:
            screen.blit(render(self.f_item_on, linha, p["tinta"]), (x, y))
            y += self.f_item_on.get_linesize()
        y += int(10 * s)
        lt = time.localtime()
        dias = ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
        meses = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]
        hr = render(self.f_hora, info.get("hora", time.strftime("%H:%M")), p["tinta"])
        screen.blit(hr, (x, y))
        dt = render(self.f_small, f"{dias[lt.tm_wday]}, {lt.tm_mday} de {meses[lt.tm_mon - 1]}", p["mudo"])
        screen.blit(dt, (x + hr.get_width() + int(12 * s), y + hr.get_height() - dt.get_height() - int(4 * s)))
        y += hr.get_height() + int(14 * s)
        chips = []
        if "bateria" in info:
            cap, chg = info["bateria"]
            chips.append(("battery", f"{cap}%", "carregando" if chg else "bateria", cap <= 15 and not chg))
        for k, (cap, chg) in enumerate(info.get("controles", [])):
            chips.append(("pad", f"{cap}%", f"controle {k + 1}" + (" ⚡" if chg else ""), cap <= 15 and not chg))
        if "temp" in info:
            chips.append(("thermo", f"{info['temp']}°C", "temperatura", info["temp"] >= 85))
        ch = int(48 * s)
        chips = chips[:4]
        cabe = max(0, (area.bottom - int(8 * s) - y + int(8 * s)) // (ch + int(8 * s)))
        if len(chips) > cabe:   # não cabem um embaixo do outro: blocos lado a lado, só com o valor
            cw = (larg - int(8 * s)) // 2
            for i, (kind, v, rot, al) in enumerate(chips[:2 * max(1, cabe)]):
                r_ = pygame.Rect(x + (i % 2) * (cw + int(8 * s)), y + (i // 2) * (ch + int(8 * s)), cw, ch)
                if r_.bottom > area.bottom:
                    break
                self._chip(screen, r_, kind, v, "", al)
            return
        for i, (kind, v, rot, al) in enumerate(chips):
            self._chip(screen, pygame.Rect(x, y + i * (ch + int(8 * s)), larg, ch), kind, v, rot, al)

    def _linhas(self, screen, area, items, si, cam_y, vol, muted, bri):
        """A lista da categoria: ícone numa caixinha, título e subtítulo; o item em foco ganha fundo e barra."""
        s, p, acc = self.s, self.p, self.acc
        hh = int((58 if self.est == "cinema" else 66) * s)
        cabe = max(1, area.h // hh)
        alvo = max(0, min(si - cabe // 2, len(items) - cabe))
        self.rolagem = alvo if abs(self.rolagem - alvo) < 0.01 else self.rolagem + (alvo - self.rolagem) * 0.35
        clip = screen.get_clip()
        screen.set_clip(area)
        for i, it in enumerate(items):
            top = area.y + int((i - self.rolagem) * hh)
            if top + hh < area.y or top > area.bottom:
                continue
            on = i == si
            kind = it.get("kind", "acao")
            acao = it.get("acao", "")
            perigo = acao in PERIGO_ACOES
            row = pygame.Rect(area.x, top + int(3 * s), area.w, hh - int(6 * s))
            if on:
                self._caixa(screen, row, self._tint(0.20 if not self.claro else 0.10), 255, raio=min(self.r, int(16 * s)))
                if self.est == "terminal":
                    pygame.draw.rect(screen, acc, row, 1)
                pygame.draw.rect(screen, acc, (row.x - int(1 * s), row.y + int(12 * s), max(3, int(4 * s)), row.h - int(24 * s)),
                                 border_radius=2)
            # ícone numa caixinha
            bx = pygame.Rect(row.x + int(22 * s), row.centery - int(21 * s), int(42 * s), int(42 * s))
            fundo_ic = mix(p["jan"], p["perigo"], 0.16) if perigo else (p["barra"] if not on else self._tint(0.32 if not self.claro else 0.18))
            self._caixa(screen, bx, fundo_ic, 255, raio=min(self.r, int(10 * s)))
            cor_ic = p["perigo"] if perigo else acc
            if kind == "trofeu":
                cor_ic = NIVEIS.get(it.get("nivel", ""), p["mudo"]) if it.get("ganho") else p["mudo"]
                ic = icon("trophy" if it.get("ganho") else "lock", int(26 * s), cor_ic)
            elif kind == "notif":
                ic = icon(it.get("icone", "info"), int(24 * s), cor_ic)
            elif kind == "info":
                ic = icon("info", int(22 * s), p["mudo"])
            elif it.get("avatar") and avatar_img(it["avatar"], int(40 * s)) is not None:
                ic = avatar_img(it["avatar"], int(40 * s))
            else:
                ic = icon(ICONE_ACAO_JAN.get(acao, "play"), int(24 * s), cor_ic)
            screen.blit(ic, (bx.centerx - ic.get_width() // 2, bx.centery - ic.get_height() // 2))
            tx = bx.right + int(18 * s)
            font = self.f_item_on if on else self.f_item
            cor = p["perigo"] if perigo else p["tinta"]
            if kind == "info" or (kind == "trofeu" and not it.get("ganho")):
                cor = p["mudo"]
            larg = row.right - tx - int(24 * s) - (int(300 * s) if kind == "slider" else 0)
            sub = it.get("sub", "")
            t = render(font, fit(font, it["t"], larg), cor)
            ty = row.centery - t.get_height() // 2 - (int(10 * s) if sub else 0)
            screen.blit(t, (tx, ty))
            if it.get("novo"):
                nv = render(self.f_tag, "NOVO", self.sobre_acc)
                nx = tx + t.get_width() + int(12 * s)
                self._caixa(screen, pygame.Rect(nx, ty + int(2 * s), nv.get_width() + int(14 * s), int(22 * s)), acc,
                            raio=int(11 * s) if self.r else 0)
                screen.blit(nv, (nx + int(7 * s), ty + int(2 * s) + (int(22 * s) - nv.get_height()) // 2))
            if sub:
                screen.blit(render(self.f_small, fit(self.f_small, sub, larg), p["mudo"]), (tx, row.centery + int(5 * s)))
            if kind == "slider":
                is_vol = it.get("id") == "volume"
                val = vol if is_vol else bri
                txt = ("mudo" if muted else f"{vol}%") if is_vol else (f"{bri}%" if bri >= 0 else "—")
                bw_, bh_ = int(200 * s), int(8 * s)
                sx = row.right - bw_ - int(90 * s)
                sy = row.centery - bh_ // 2
                self._caixa(screen, pygame.Rect(sx, sy, bw_, bh_), p["linha"][:3] if self.claro else p["barra"], 255,
                            raio=0 if self.est == "terminal" else bh_ // 2)
                if val > 0:
                    fw = max(bh_, int(bw_ * val / 100))
                    cor_b = p["mudo"] if (is_vol and muted) else acc
                    screen.blit(rrect(fw, bh_, 0 if self.est == "terminal" else bh_ // 2, cor_b), (sx, sy))
                    screen.blit(rrect(int(18 * s), int(18 * s), 0 if self.est == "terminal" else int(9 * s),
                                      p["tinta"] if not self.claro else acc), (sx + fw - int(9 * s), row.centery - int(9 * s)))
                vt = render(self.f_item_on if on else self.f_item, txt, p["tinta"])
                screen.blit(vt, (sx + bw_ + int(20 * s), row.centery - vt.get_height() // 2))
            elif on and kind in ("acao",) and acao not in ("nada",):
                seta = icon("play", int(18 * s), p["mudo"])
                screen.blit(seta, (row.right - int(36 * s), row.centery - seta.get_height() // 2))
        screen.set_clip(clip)
        if len(items) > cabe:   # barrinha de rolagem, como nas janelas
            trilho = pygame.Rect(area.right + int(10 * s), area.y, max(2, int(4 * s)), area.h)
            pygame.draw.rect(screen, mix(p["jan"], p["tinta"], 0.12), trilho, border_radius=2)
            hb = max(int(30 * s), int(area.h * cabe / len(items)))
            yb = area.y + int((area.h - hb) * (self.rolagem / max(1, len(items) - cabe)))
            pygame.draw.rect(screen, mix(p["jan"], p["tinta"], 0.45), (trilho.x, yb, trilho.w, hb), border_radius=2)

    def _conversa(self, screen, area, msgs):
        s, p, acc = self.s, self.p, self.acc
        self._caixa(screen, area, p["barra"])
        f_msg, f_q = self.F(18), self.F(12)
        pad = int(16 * s)
        max_b = int(area.w * 0.8)
        y = area.bottom - pad
        for m in reversed(msgs):
            linhas = quebrar(f_msg, m.get("texto", ""), max_b - 2 * pad)[:6]
            lh = f_msg.get_linesize()
            bw = min(max_b, max(f_msg.size(l)[0] for l in linhas) + 2 * pad)
            bh = len(linhas) * lh + int(16 * s)
            quando = m.get("quando", "")
            qh = f_q.get_linesize() if quando else 0
            if y - bh - qh - int(10 * s) < area.y + pad:
                break
            y -= qh
            if m.get("sistema"):
                bx, fundo, cor_t = area.x + (area.w - bw) // 2, None, p["mudo"]
            elif m.get("minha"):
                bx, fundo, cor_t = area.right - pad - bw, acc, self.sobre_acc
            else:
                bx, fundo, cor_t = area.x + pad, p["jan"], p["tinta"]
            if quando:
                q = render(f_q, quando, p["mudo"])
                screen.blit(q, (bx + (bw - q.get_width() if m.get("minha") else 0), y))
            y -= bh
            if fundo:
                self._caixa(screen, pygame.Rect(bx, y, bw, bh), fundo, raio=min(self.r, int(14 * s)))
            for i, l in enumerate(linhas):
                screen.blit(render(f_msg, l, cor_t), (bx + pad, y + int(8 * s) + i * lh))
            y -= int(10 * s)

    # ---------------------------------------------------------------- quadro inteiro
    def desenhar(self, screen, cats, sc, si, cam_y, ap, vol, muted, bri, info, hints):
        s, p, acc, J = self.s, self.p, self.acc, self.J
        if ap < 1.0 and self.cru is not None:
            screen.blit(self.cru, (0, 0))
            self.bg.set_alpha(int(255 * ap))
            screen.blit(self.bg, (0, 0))
            self.bg.set_alpha(None)
        else:
            screen.blit(self.bg, (0, 0))
        cat = cats[sc]
        items = cat.get("items", [])
        sobe = int(18 * s * (1 - ap))
        if self.est == "cinema":
            self._cinema(screen, cats, sc, si, cam_y, ap, vol, muted, bri, info, hints)
            return
        if self.janela is not None:
            if ap < 1.0:
                j = self.janela.copy()
                j.set_alpha(int(255 * ap))
                screen.blit(j, (0, sobe))
            else:
                screen.blit(self.janela, (0, 0))
        top = J.y + sobe
        # cabeçalho: ícone da categoria, nome e o jogo; abas à direita
        cab_h = int(104 * s)
        ib = pygame.Rect(J.x + int(36 * s), top + int(26 * s), int(54 * s), int(54 * s))
        self._caixa(screen, ib, acc, raio=min(self.r, int(14 * s)))
        ic = icon(cat.get("icon", "pad"), int(34 * s), self.sobre_acc)
        screen.blit(ic, (ib.centerx - ic.get_width() // 2, ib.centery - ic.get_height() // 2))
        titulo = cat["title"].upper() if self.est in ("holo", "neon") else cat["title"]
        if self.mono:
            titulo = "> " + titulo.lower()
        larg_abas = self._abas(screen, cats, sc, top + int(53 * s), J.right - int(36 * s))
        tx = ib.right + int(22 * s)
        larg_tit = J.right - int(36 * s) - larg_abas - tx - int(24 * s)
        self._t(screen, self.f_tit, fit(self.f_tit, titulo, larg_tit), p["tinta"], (tx, top + int(22 * s)))
        sub = ("Em jogo: " + self.title) if self.title else "Menu do sistema"
        self._t(screen, self.f_sub, fit(self.f_sub, sub, larg_tit), p["mudo"], (tx, top + int(58 * s)))
        lin = p["linha"]
        pygame.draw.line(screen, lin[:3] if self.claro else mix(p["jan"], lin[:3], lin[3] / 255),
                         (J.x + 1, top + cab_h), (J.right - 2, top + cab_h), 1)
        # rodapé
        rod_h = int(76 * s)
        yr = J.bottom + sobe - rod_h
        pygame.draw.line(screen, lin[:3] if self.claro else mix(p["jan"], lin[:3], lin[3] / 255),
                         (J.x + 1, yr), (J.right - 2, yr), 1)
        self._dicas(screen, hints, yr + rod_h // 2)
        logo = render(self.f_tag, "SKY//STATION" if self.est == "holo" else "SKY·STATION" if self.est == "neon"
                      else "skystation" if self.est == "nevoa" else "SKYSTATION", p["mudo"])
        screen.blit(logo, (J.x + int(40 * s), yr + rod_h // 2 - logo.get_height() // 2))
        # corpo: cartão do jogo (ou a conversa) à esquerda e a lista à direita
        corpo = pygame.Rect(J.x + int(36 * s), top + cab_h + int(24 * s), J.w - int(72 * s), yr - top - cab_h - int(48 * s))
        conversa = cat.get("conversa")
        if conversa is not None:
            esq = pygame.Rect(corpo.x, corpo.y, int(corpo.w * 0.46), corpo.h)
            self._conversa(screen, esq, conversa)
        else:
            esq = pygame.Rect(corpo.x, corpo.y, self.lado, corpo.h)
            self._cartao(screen, esq, info)
        lista = pygame.Rect(esq.right + int(30 * s), corpo.y, corpo.right - esq.right - int(46 * s), corpo.h)
        self._linhas(screen, lista, items, si, cam_y, vol, muted, bri)
        if self.est == "terminal":
            self._varredura(screen)

    def _varredura(self, screen):
        key = ("scan", self.W, self.H)
        if key not in _cache:
            sf = pygame.Surface((self.W, self.H), pygame.SRCALPHA)
            for y in range(0, self.H, 3):
                sf.fill((0, 0, 0, 46), (0, y, self.W, 1))
            _cache[key] = sf
        screen.blit(_cache[key], (0, 0))

    def _cinema(self, screen, cats, sc, si, cam_y, ap, vol, muted, bri, info, hints):
        """Cinema: sem janela. O jogo congelado em tela cheia, o título grande à esquerda e a lista embaixo
        dele; as categorias são um menu de texto no alto, como o cabeçalho do tema."""
        s, p, acc, W, H = self.s, self.p, self.acc, self.W, self.H
        mx = int(52 * s)
        sobe = int(18 * s * (1 - ap))
        logo = render(self.F(22, True), "SKYSTATION", acc)
        screen.blit(logo, (mx, int(30 * s)))
        # categorias em texto (a atual sublinhada na cor), Q/E nas pontas como na tela inicial
        x = mx + logo.get_width() + int(56 * s)
        y = int(30 * s) + logo.get_height() // 2

        def tecla(txt):
            nonlocal x
            t_ = render(self.f_tag, txt, p["tinta"])
            r_ = pygame.Rect(x, y - int(11 * s), max(int(26 * s), t_.get_width() + int(12 * s)), int(22 * s))
            screen.blit(rrect(r_.w, r_.h, int(5 * s), p["barra"]), r_.topleft)
            screen.blit(t_, (r_.centerx - t_.get_width() // 2, r_.centery - t_.get_height() // 2))
            x += r_.w + int(18 * s)

        tecla("L1")
        for k, c in enumerate(cats):   # a categoria atual com o nome; as outras só com o ícone
            on = k == sc
            if on:
                t_ = render(self.f_item_on, c["title"], p["tinta"])
                screen.blit(t_, (x, y - t_.get_height() // 2))
                pygame.draw.rect(screen, acc, (x, y + t_.get_height() // 2 + int(6 * s), t_.get_width(), max(2, int(3 * s))),
                                 border_radius=2)
                x += t_.get_width() + int(24 * s)
            else:
                ic = icon(c.get("icon", "pad"), int(26 * s), p["mudo"])
                screen.blit(ic, (x, y - ic.get_height() // 2))
                x += ic.get_width() + int(20 * s)
        tecla("R1")
        hr = render(self.f_item_on, info.get("hora", time.strftime("%H:%M")), p["tinta"])
        screen.blit(hr, (W - mx - hr.get_width(), y - hr.get_height() // 2))
        rx = W - mx - hr.get_width() - int(24 * s)
        for cap, chg in reversed(info.get("controles", [])):
            t_ = render(self.f_small, f"{cap}%", WARN if cap <= 15 and not chg else p["mudo"])
            rx -= t_.get_width()
            screen.blit(t_, (rx, y - t_.get_height() // 2))
            ic = icon("pad", int(24 * s), p["mudo"])
            rx -= ic.get_width() + int(4 * s)
            screen.blit(ic, (rx, y - ic.get_height() // 2))
            rx -= int(16 * s)
        # o "pôster": categoria, nome do jogo grande e a linha de cima
        cat = cats[sc]
        yt = int(H * 0.22) + sobe
        self._t(screen, self.f_tag, ("PAUSADO  ·  " + cat["title"]).upper() if self.title else cat["title"].upper(),
                acc, (mx, yt))
        yt += int(22 * s)
        grande = self.F(44, True)
        for linha in quebrar(grande, self.title or "Menu do sistema", int(W * 0.5))[:2]:
            sombra = render(grande, linha, (0, 0, 0))
            screen.blit(sombra, (mx + 2, yt + 3))
            screen.blit(render(grande, linha, p["tinta"]), (mx, yt))
            yt += grande.get_linesize()
        info_l = []
        if "temp" in info:
            info_l.append(f"{info['temp']}°C")
        if "bateria" in info:
            info_l.append(f"bateria {info['bateria'][0]}%")
        lt = time.localtime()
        info_l.insert(0, time.strftime("%d/%m", lt))
        self._t(screen, self.f_sub, "  ·  ".join(info_l), p["mudo"], (mx, yt + int(4 * s)))
        lista = pygame.Rect(mx - int(22 * s), yt + int(46 * s), int(W * 0.46), H - (yt + int(46 * s)) - int(80 * s))
        conversa = cat.get("conversa")
        if conversa is not None:
            self._conversa(screen, pygame.Rect(int(W * 0.52), int(H * 0.2), int(W * 0.44), int(H * 0.66)), conversa)
        self._linhas(screen, lista, cat.get("items", []), si, cam_y, vol, muted, bri)
        # rodapé: os botões
        self.J = pygame.Rect(0, 0, W - int(12 * s), H)
        self._dicas(screen, hints, H - int(40 * s))


ENTRADA = 0.32   # segundos do menu Home entrando (desfoque + janela subindo)


def main():
    title = sys.argv[1] if len(sys.argv) > 1 else ""
    shot = sys.argv[2] if len(sys.argv) > 2 else ""
    png_out = os.environ.get("SKY_OVERLAY_PNG", "")   # teste sem tela: grava a última imagem
    q = queue.Queue()
    threading.Thread(target=reader, args=(q,), daemon=True).start()

    # Só vídeo e fontes: nada de áudio ou joystick (os controles estão com o sky-home).
    pygame.display.init()
    pygame.font.init()
    if os.environ.get("SDL_VIDEODRIVER") == "dummy":
        display = pygame.display.set_mode((1280, 720))
    else:
        display = pygame.display.set_mode((0, 0), pygame.FULLSCREEN)
    pygame.display.set_caption("SkyStation - Home")
    pygame.mouse.set_visible(False)
    # Fase 9.3: no gamescope o menu precisa ser "overlay" para aparecer por cima do jogo congelado
    if os.environ.get("SKY_COMPOSITOR") == "gamescope":
        try:
            sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
            import skygamescope
            ok = skygamescope.marcar_overlay(pygame.display.get_wm_info().get("window"))
            print("sky-overlay: overlay do gamescope " + ("marcado" if ok else "NÃO marcado"), file=sys.stderr, flush=True)
        except Exception as e:
            print(f"sky-overlay: não consegui marcar o overlay: {e!r}", file=sys.stderr, flush=True)
    W, H = display.get_size()
    # 17/dez: o primeiro quadro é a própria tela do jogo congelado, desenhada antes de carregar fontes, tema e
    # desfoque (que levam um instante). Assim apertar Home nunca mostra tela preta: o menu entra por cima dela.
    primeira = _tela_congelada(shot, W, H)
    if primeira is not None:
        display.blit(primeira, (0, 0))
        if bool(display.get_masks()[3]) or bool(display.get_flags() & pygame.SRCALPHA):
            display.fill((0, 0, 0, 255), special_flags=pygame.BLEND_RGBA_MAX)
        pygame.display.flip()
    # 8.1.1: no Wayland (cage) a tela do SDL tem canal alfa e o compositor RESPEITA esse alfa. Desenhando
    # direto nela, o texto e os brilhos viravam caixas (o alfa da tela caía para 0 em volta deles). Agora
    # tudo é desenhado numa tela de trabalho SEM alfa (24 bits) e copiado inteiro no fim de cada quadro.
    screen = pygame.Surface((W, H), 0, 24)
    tela_com_alfa = bool(display.get_masks()[3]) or bool(display.get_flags() & pygame.SRCALPHA)
    s = H / 720
    names = "opensans,notosans,dejavusans,liberationsans"

    def F(px, b=False):
        return pygame.font.SysFont(names, max(10, int(px * s)), bold=b)

    f_tag, f_game, f_cat = F(13, True), F(21, True), F(20)
    f_item, f_item_on, f_sub, f_small = F(22), F(23, True), F(15), F(14)
    f_clock, f_date = F(30, True), F(15)
    accent, dark, light = theme()
    est, est_acc = estilo_atual()
    jan = None
    if est != "ps3" and os.environ.get("SKY_OVERLAY_XMB") != "1":
        try:
            jan = Janela(est, est_acc, W, H, s, F, shot, title)
        except Exception as e:   # o desenho novo nunca pode deixar o jogo sem menu: cai na barra cruzada
            print(f"sky-overlay: janela do tema {est} falhou ({e!r}); usando a barra cruzada", file=sys.stderr, flush=True)
            jan = None
    bg = make_background(shot, (W, H), dark, light, accent) if jan is None else None
    clock = pygame.time.Clock()

    cats = [{"id": "jogo", "title": "Jogo", "icon": "pad", "items": [{"t": "Voltar ao jogo", "acao": "resume"}]}]
    sc, si = 0, 0
    vol, muted, bri, info = -1, False, -1, {}
    msg, msg_t = "", 0.0
    kb = None       # Fase 10: teclado virtual (dicionário do skyteclado) ou None
    t0 = last = time.monotonic()
    cam_x, cam_y = 0.0, 0.0
    sujo, minuto = True, ""
    dias = ["seg", "ter", "qua", "qui", "sex", "sáb", "dom"]
    meses = ["jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]

    while True:
        try:
            while True:
                cmd = q.get_nowait()
                if cmd == "quit":
                    if png_out:
                        pygame.image.save(screen, png_out)
                    pygame.quit()
                    return
                head, _, rest = cmd.partition(" ")
                if head == "cats":
                    cats = json.loads(rest) or cats
                elif head == "sel":
                    a, b = rest.split()
                    sc, si = int(a) % len(cats), int(b)
                elif head == "vol":
                    v, m = rest.split()
                    vol, muted = int(v), m == "1"
                elif head == "bri":
                    bri = int(rest)
                elif head == "info":
                    info = json.loads(rest)
                elif head == "msg":
                    msg, msg_t = rest, time.monotonic()
                elif head == "kb":
                    kb = json.loads(rest) if rest.strip() else None
                sujo = True
        except queue.Empty:
            pass
        except (ValueError, json.JSONDecodeError):
            pass
        pygame.event.pump()

        now = time.monotonic()
        dt = min(0.1, now - last)
        last = now
        cam_x = ease(cam_x, sc, dt)
        cam_y = ease(cam_y, si, dt)
        appear = min(1.0, (now - t0) / ENTRADA)
        ap = 1 - (1 - appear) ** 3
        # 8.1.3: só redesenha quando algo muda (animação, comando, aviso, minuto). Parado, não gasta nada.
        if time.strftime("%H:%M") != minuto:
            minuto, sujo = time.strftime("%H:%M"), True
        animando = abs(cam_x - sc) > 0.003 or abs(cam_y - si) > 0.003 or appear < 1.0 \
            or (msg and now - msg_t < 2.8) or kb is not None
        if not (sujo or animando):
            clock.tick(30)
            continue
        if not animando:
            cam_x, cam_y = float(sc), float(si)
        sujo = False

        if jan is not None:
            items = cats[sc].get("items", [])
            si = max(0, min(si, len(items) - 1)) if items else 0
            try:
                jan.desenhar(screen, cats, sc, si, cam_y, ap, vol, muted, bri, info, dicas(kb, cats, sc, items, si))
                if kb:
                    desenhar_teclado(screen, kb, W, H, s, est_acc, (16, 21, 28) if jan.claro else jan.p["jan"], F)
                desenhar_aviso(screen, msg, msg_t, now, W, H, s, est_acc, f_item)
            except Exception as e:
                print(f"sky-overlay: janela do tema falhou ({e!r}); usando a barra cruzada", file=sys.stderr, flush=True)
                jan, sujo = None, True
                bg = make_background(shot, (W, H), dark, light, accent)
                continue
            display.blit(screen, (0, 0))
            if tela_com_alfa:
                display.fill((0, 0, 0, 255), special_flags=pygame.BLEND_RGBA_MAX)
            pygame.display.flip()
            clock.tick(60 if animando else 30)
            continue

        screen.blit(bg, (0, 0))
        mx = int(64 * s)

        # ---- topo esquerdo: o jogo em andamento
        tg = render(f_tag, "EM JOGO" if title else "SKYSTATION", accent)
        screen.blit(rrect(tg.get_width() + int(20 * s), int(24 * s), int(12 * s), accent, 40), (mx, int(40 * s)))
        screen.blit(tg, (mx + int(10 * s), int(40 * s) + (int(24 * s) - tg.get_height()) // 2))
        shadow_text(screen, f_game, fit(f_game, title or "Menu do sistema", int(600 * s)), WHITE, (mx, int(70 * s)))

        # ---- topo direito: hora, data, bateria, controles, temperatura (como no launcher)
        lt = time.localtime()
        hora = info.get("hora", time.strftime("%H:%M"))
        cs = render(f_clock, hora, WHITE)
        cx = W - mx - cs.get_width()
        shadow_text(screen, f_clock, hora, WHITE, (cx, int(34 * s)))
        ds = render(f_date, f"{dias[lt.tm_wday]}, {lt.tm_mday} de {meses[lt.tm_mon - 1]}", MUTED)
        screen.blit(ds, (W - mx - ds.get_width(), int(76 * s)))
        rx = cx - int(28 * s)
        cy = int(54 * s)

        def chip(txt, ic_kind, cor):
            nonlocal rx
            t_ = render(f_sub, txt, cor)
            rx -= t_.get_width()
            screen.blit(t_, (rx, cy - t_.get_height() // 2))
            if ic_kind:
                ic_ = icon(ic_kind, int(28 * s), cor)
                rx -= ic_.get_width() + int(2 * s)
                screen.blit(ic_, (rx, cy - ic_.get_height() // 2))
            rx -= int(20 * s)

        if "bateria" in info:
            cap, chg = info["bateria"]
            chip(f"{cap}%" + (" ⚡" if chg else ""), "battery", WARN if cap <= 15 and not chg else MUTED)
        for cap, chg in info.get("controles", []):
            chip(f"{cap}%" + (" ⚡" if chg else ""), "pad", WARN if cap <= 15 and not chg else MUTED)
        if "temp" in info:
            chip(f"{info['temp']}°C", "thermo", WARN if info["temp"] >= 85 else MUTED)

        # ---- barra cruzada: a categoria selecionada fica fixa numa coluna, como no XMB
        col_x = int(W * 0.27)
        row_y = int(H * 0.33) + int(14 * s * (1 - ap))
        step = int(132 * s)
        for k, cat in enumerate(cats):
            cxk = col_x + (k - cam_x) * step
            if cxk < -step or cxk > W + step:
                continue
            d = min(1.0, abs(k - cam_x))
            on = k == sc
            size = int((72 - 26 * d) * s)
            if on:
                gl = glow(int(64 * s), int(64 * s), accent, 80)
                gl.set_alpha(int(255 * ap))
                screen.blit(gl, (cxk - gl.get_width() / 2, row_y - gl.get_height() / 2))
            ic = icon(cat.get("icon", "pad"), size, WHITE if on else MUTED).copy()
            ic.set_alpha(int(255 * (1 - 0.5 * d) * ap))
            screen.blit(ic, (cxk - size / 2, row_y - size / 2))
            if on:
                lbl = render(f_cat, cat["title"], WHITE)
                lbl.set_alpha(int(255 * ap))
                screen.blit(lbl, (cxk - lbl.get_width() / 2, row_y + int(46 * s)))

        # ---- itens da categoria na vertical (cartão de vidro no selecionado)
        items = cats[sc].get("items", [])
        si = max(0, min(si, len(items) - 1)) if items else 0
        base_y = row_y + int(112 * s)
        gap = int(62 * s)
        ix = col_x - int(38 * s)
        conversa = cats[sc].get("conversa")
        lw = int(640 * s) if conversa is None else int(430 * s)
        if conversa is not None:
            desenhar_conversa(screen, conversa, ix + lw + int(36 * s), int(118 * s), W - mx,
                              H - int(84 * s), s, accent, F)
        hh = int(54 * s)
        for i, it in enumerate(items):
            # como no PS3: os itens antes do selecionado sobem para cima da fileira de categorias
            off = i - cam_y
            iy = base_y + off * gap
            if off < 0:
                acima = row_y - int(84 * s) + (off + 1) * gap
                iy = iy + (acima - iy) * min(1.0, -off)
            if iy > H - int(80 * s) or iy < int(120 * s) or row_y - int(58 * s) < iy < row_y + int(72 * s):
                continue
            on = i == si
            alpha = int(255 * max(0.22, 1 - 0.2 * abs(i - cam_y)) * ap)
            kind = it.get("kind", "acao")
            top = iy - hh // 2
            if on:
                gl = glow(lw, hh, accent, 40)
                gl.set_alpha(alpha)
                screen.blit(gl, (ix - hh, top - hh))
                screen.blit(rrect(lw, hh, int(14 * s), (255, 255, 255), 18, (*accent, 110), 1), (ix, top))
            if kind == "trofeu":
                cor = NIVEIS.get(it.get("nivel", ""), MUTED) if it.get("ganho") else DIM
                ic = icon("trophy" if it.get("ganho") else "lock", int(30 * s), cor)
            elif kind == "notif":
                ic = icon(it.get("icone", "info"), int(28 * s), accent if on else MUTED)
            elif kind == "info":
                ic = icon("info", int(24 * s), DIM)
            elif it.get("avatar") and avatar_img(it["avatar"], int(40 * s)) is not None:
                ic = avatar_img(it["avatar"], int(40 * s))
                if it.get("apagado"):
                    ic = ic.copy()
                    ic.set_alpha(120)
            else:
                ic = icon(ACOES_ICONE.get(it.get("acao", ""), "play"), int(24 * s), accent if on else MUTED)
            ic = ic.copy()
            ic.set_alpha(alpha)
            screen.blit(ic, (ix + int(30 * s) - ic.get_width() // 2, iy - ic.get_height() // 2))
            tx = ix + int(62 * s)
            font = f_item_on if on else f_item
            cor_txt = WHITE if on else MUTED
            if kind == "info" or (kind == "trofeu" and not it.get("ganho")):
                cor_txt = MUTED if on else DIM
            has_sub = bool(on and it.get("sub"))
            room = lw - int(90 * s) - (int(330 * s) if kind == "slider" else 0)
            ts = render(font, fit(font, it["t"], room), cor_txt)
            ts.set_alpha(alpha)
            ty = iy - ts.get_height() // 2 - (int(9 * s) if has_sub else 0)
            screen.blit(ts, (tx, ty))
            if it.get("novo"):
                nv = render(f_tag, "NOVO", dark)
                bx = tx + ts.get_width() + int(12 * s)
                screen.blit(rrect(nv.get_width() + int(14 * s), int(22 * s), int(11 * s), accent),
                            (bx, iy - int(11 * s) - (int(9 * s) if has_sub else 0)))
                screen.blit(nv, (bx + int(7 * s), iy - nv.get_height() // 2 - (int(9 * s) if has_sub else 0)))
            if has_sub:
                ss = render(f_small, fit(f_small, it["sub"], lw - int(90 * s)), MUTED)
                screen.blit(ss, (tx, iy + int(4 * s)))
            if kind == "slider":
                is_vol = it.get("id") == "volume"
                val = vol if is_vol else bri
                txt = ("mudo" if muted else f"{vol}%") if is_vol else (f"{bri}%" if bri >= 0 else "—")
                bw, bh = int(220 * s), int(8 * s)
                bx = ix + lw - bw - int(84 * s)
                by = iy - bh // 2
                screen.blit(rrect(bw, bh, bh // 2, (255, 255, 255), 40), (bx, by))
                if val > 0:
                    fw = max(bh, int(bw * val / 100))
                    screen.blit(rrect(fw, bh, bh // 2, DIM if (is_vol and muted) else accent), (bx, by))
                    screen.blit(rrect(int(18 * s), int(18 * s), int(9 * s), WHITE), (bx + fw - int(9 * s), iy - int(9 * s)))
                vt = render(f_sub, txt, WHITE if on else MUTED)
                screen.blit(vt, (bx + bw + int(18 * s), iy - vt.get_height() // 2))

        # ---- rodapé: botões no estilo do launcher (pílula com a tecla + ação)
        hints = dicas(kb, cats, sc, items, si)
        x = W - mx
        yb = H - int(44 * s)
        for k, label in reversed(hints):
            lt_ = render(f_sub, label, MUTED)
            x -= lt_.get_width()
            screen.blit(lt_, (x, yb - lt_.get_height() // 2))
            ks = render(f_tag, k, WHITE)
            pw = max(int(24 * s), ks.get_width() + int(14 * s))
            x -= pw + int(8 * s)
            screen.blit(rrect(pw, int(24 * s), int(12 * s), (255, 255, 255), 40), (x, yb - int(12 * s)))
            screen.blit(ks, (x + (pw - ks.get_width()) // 2, yb - ks.get_height() // 2))
            x -= int(26 * s)

        if kb:
            desenhar_teclado(screen, kb, W, H, s, accent, dark, F)

        desenhar_aviso(screen, msg, msg_t, now, W, H, s, accent, f_item)

        display.blit(screen, (0, 0))
        if tela_com_alfa:   # garante alfa 255 em todos os pixels (janela 100% opaca para o compositor)
            display.fill((0, 0, 0, 255), special_flags=pygame.BLEND_RGBA_MAX)
        pygame.display.flip()
        clock.tick(60 if animando else 30)


if __name__ == "__main__":
    main()
