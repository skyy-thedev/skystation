#!/usr/bin/env python3
"""SkyStation 13.51: gera os papéis de parede animados originais do menu (loops sem emenda).

    python3 tools/fundos.py [neon|orbita|entardecer|todos] [--quadro N] [--saida pasta]

Tudo é desenhado aqui, por código (numpy + Pillow), e codificado em Ogg Theora (o único vídeo que o menu do
Godot toca). Cada animação é periódica: o último quadro emenda no primeiro, então o loop não dá "pulo".
Truques usados para o loop fechar:
  - movimento em volta inteira: x = (x0 + voltas * fase) mod 1 (carros, pássaros, chuva, estrelas cadentes);
  - piscar com frequência inteira: sin(2π·(f·fase + φ)) (janelas, letreiros, estrelas);
  - nuvens e névoa nascem e somem (opacidade sin²) enquanto andam devagar, então o "recomeço" é invisível.
--quadro N salva só o quadro N em PNG (para conferir o visual sem gerar o vídeo).
"""
import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H, FPS = 1280, 720, 30
rng = np.random.default_rng(13051)


# ------------------------------------------------------------------ utilidades
def ruido(h, w, beta=2.2, seed=0):
    """Ruído suave que emenda nas bordas (filtrado no domínio da frequência), normalizado 0..1."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1.0
    n = np.real(np.fft.ifft2(f / k ** (beta / 2)))
    n -= n.min()
    return (n / max(n.max(), 1e-6)).astype(np.float32)


def grad_v(cores, h=H, w=W):
    """Degradê vertical: cores = [(posição 0..1, (r, g, b)), ...]."""
    y = np.linspace(0, 1, h, dtype=np.float32)
    out = np.zeros((h, 3), np.float32)
    for c in range(3):
        out[:, c] = np.interp(y, [p for p, _ in cores], [col[c] / 255 for _, col in cores])
    return np.repeat(out[:, None, :], w, axis=1)


def hexc(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def borrar(arr, raio):
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8))
    return np.asarray(img.filter(ImageFilter.GaussianBlur(raio)), np.float32) / 255


def vinheta(forca=0.55):
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((x - W / 2) / (W / 2)) ** 2 + ((y - H / 2) / (H / 2)) ** 2)
    return (1 - forca * np.clip(d - 0.35, 0, 1) ** 1.6)[..., None]


def blit_add(dst, src, x, y, k=1.0):
    """Soma src (h, w, 3) em dst na posição (x, y), cortando nas bordas."""
    h, w = src.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(W, x + w), min(H, y + h)
    if x1 <= x0 or y1 <= y0:
        return
    dst[y0:y1, x0:x1] += src[y0 - y:y1 - y, x0 - x:x1 - x] * k


def blit_alpha(dst, rgb, a, x, y):
    h, w = a.shape[:2]
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(W, x + w), min(H, y + h)
    if x1 <= x0 or y1 <= y0:
        return
    aa = a[y0 - y:y1 - y, x0 - x:x1 - x]
    if aa.ndim == 2:
        aa = aa[..., None]
    reg = dst[y0:y1, x0:x1]
    reg[:] = reg * (1 - aa) + rgb[y0 - y:y1 - y, x0 - x:x1 - x] * aa


def silhueta(base, amp, rug, seed, w=W):
    """Linha de horizonte (montanhas) em pixels: base + ruído 1D que emenda."""
    r = np.random.default_rng(seed)
    f = np.fft.fft(r.standard_normal(w))
    k = np.abs(np.fft.fftfreq(w))
    k[0] = 1
    n = np.real(np.fft.ifft(f / k ** rug))
    n = (n - n.min()) / (n.max() - n.min())
    return base - n * amp


# ================================================================== 1. NEON (cyberpunk)
class Neon:
    nome, segundos = "neon", 12

    def __init__(self):
        self.N = self.segundos * FPS
        ceu = grad_v([(0, hexc("05020f")), (0.35, hexc("1a0733")), (0.62, hexc("4a0f57")),
                      (0.78, hexc("a8236e")), (0.86, hexc("2a0b3a")), (1, hexc("07040d"))])
        # estrelas fracas no alto
        for _ in range(260):
            x, y = rng.integers(0, W), rng.integers(0, int(H * 0.45))
            ceu[y, x] += rng.uniform(0.15, 0.5)
        # planeta com anel (canto direito), iluminado por baixo pelo brilho da cidade
        self.ceu = ceu
        self._planeta(1010, 150, 118)
        self.neblina = [ruido(H, W, 2.6, s) for s in (11, 12)]
        # prédios: 3 camadas, mais escuras e maiores na frente
        self.cidade = np.zeros((H, W, 3), np.float32)
        self.mask = np.zeros((H, W), np.float32)
        self.janelas = []        # (x, y, w, h, cor, freq, fase) das que piscam
        self.placas = []         # letreiros: (glow_crop, x, y, freq, fase)
        camadas = [(0.70, 0.30, (24, 10, 44), 0.35, 26, 60), (0.80, 0.42, (14, 6, 28), 0.6, 40, 95),
                   (0.92, 0.62, (6, 3, 14), 1.0, 62, 150)]
        for i, (chao, alt, cor, luz, lmin, lmax) in enumerate(camadas):
            self._camada(i, chao, alt, np.array(cor, np.float32) / 255, luz, lmin, lmax)
        self.carros = [dict(y=rng.uniform(H * 0.30, H * 0.62), voltas=int(rng.integers(1, 4)) * (1 if rng.random() < .5 else -1),
                            x0=rng.random(), cor=hexc(["ff4fb3", "4ff3ff", "ffd36a", "ffffff"][int(rng.integers(0, 4))]),
                            esc=rng.uniform(0.5, 1.0)) for _ in range(9)]
        self.chuva = self._chuva()
        self.vin = vinheta(0.6)
        self.brilho_rua = grad_v([(0, (0, 0, 0)), (0.86, (0, 0, 0)), (0.94, hexc("ff2f8f")), (1, hexc("3a0a30"))])

    def _planeta(self, cx, cy, r):
        y, x = np.mgrid[0:H, 0:W].astype(np.float32)
        dx, dy = (x - cx) / r, (y - cy) / r
        d2 = dx * dx + dy * dy
        dentro = d2 < 1
        z = np.sqrt(np.clip(1 - d2, 0, 1))
        luz = np.clip(-dx * 0.35 + dy * 0.75 + z * 0.4, 0, 1)
        faixas = 0.5 + 0.5 * np.sin(dy * 9 + np.sin(dx * 3) * 0.8)
        base = np.stack([0.18 + 0.5 * luz, 0.06 + 0.15 * luz + 0.05 * faixas, 0.30 + 0.35 * luz], -1)
        self.ceu = np.where(dentro[..., None], base * (0.55 + 0.45 * faixas[..., None]), self.ceu)
        borda = np.exp(-((np.sqrt(d2) - 1) * r / 6) ** 2) * (dy > -0.2)
        self.ceu += borda[..., None] * np.array([0.9, 0.25, 0.7], np.float32) * 0.6
        # anel inclinado
        ang = math.radians(-14)
        rx = (dx * math.cos(ang) - dy * math.sin(ang))
        ry = (dx * math.sin(ang) + dy * math.cos(ang)) * 4.2
        ra = np.sqrt(rx * rx + ry * ry)
        anel = ((ra > 1.35) & (ra < 2.05)).astype(np.float32) * (0.55 + 0.45 * np.sin(ra * 40))
        atras = (ry < 0) & dentro
        anel *= ~atras
        self.ceu += anel[..., None] * np.array([0.55, 0.45, 0.75], np.float32) * 0.45

    def _camada(self, idx, chao, alt, cor, luz, lmin, lmax):
        img = Image.new("RGB", (W, H), (0, 0, 0))
        m = Image.new("L", (W, H), 0)
        dr, dm = ImageDraw.Draw(img), ImageDraw.Draw(m)
        x = -20
        y_chao = int(H * chao)
        while x < W + 20:
            bw = int(rng.integers(lmin, lmax))
            bh = int(rng.uniform(0.25, 1.0) * H * alt)
            topo = y_chao - bh
            c = tuple(int(v * 255 * rng.uniform(0.8, 1.15)) for v in cor)
            dr.rectangle([x, topo, x + bw, H], fill=c)
            dm.rectangle([x, topo, x + bw, H], fill=255)
            if rng.random() < 0.35:   # antena / topo escalonado
                aw = max(3, bw // 6)
                dr.rectangle([x + bw // 2 - aw // 2, topo - bh * 0.12, x + bw // 2 + aw // 2, topo], fill=c)
                dm.rectangle([x + bw // 2 - aw // 2, topo - bh * 0.12, x + bw // 2 + aw // 2, topo], fill=255)
                if rng.random() < 0.6:
                    self.janelas.append((x + bw // 2 - 1, int(topo - bh * 0.12) - 3, 3, 3, (1.0, 0.15, 0.2), 1, rng.random()))
            # janelas
            jw, jh = (2, 3) if idx == 0 else ((3, 4) if idx == 1 else (4, 6))
            passo_x, passo_y = jw + int(rng.integers(3, 7)), jh + int(rng.integers(4, 8))
            paleta = [(1.0, 0.82, 0.55), (0.55, 0.95, 1.0), (1.0, 0.45, 0.8)]
            pc = paleta[int(rng.integers(0, 3))]
            for wy in range(topo + 8, H - 4, passo_y):
                for wx in range(x + 4, x + bw - jw - 2, passo_x):
                    r_ = rng.random()
                    if r_ < 0.22 * luz + 0.08:
                        k = rng.uniform(0.35, 0.9) * (0.5 + 0.5 * luz)
                        if rng.random() < 0.04:
                            self.janelas.append((wx, wy, jw, jh, pc, int(rng.integers(1, 4)), rng.random()))
                        else:
                            dr.rectangle([wx, wy, wx + jw - 1, wy + jh - 1], fill=tuple(int(v * 255 * k) for v in pc))
            # letreiro de neon (formas abstratas, sem texto)
            if idx >= 1 and rng.random() < (0.28 if idx == 1 else 0.4) and bw > 40:
                self._placa(x, topo, bw, bh, idx)
            x += bw + int(rng.integers(-4, 10 if idx < 2 else 22))
        a = np.asarray(img, np.float32) / 255
        mk = np.asarray(m, np.float32)[..., None] / 255
        self.cidade = self.cidade * (1 - mk) + a * mk
        self.mask = np.maximum(self.mask, mk[..., 0])

    def _placa(self, x, topo, bw, bh, idx):
        cor = np.array(hexc(["ff3fa4", "3ff6ff", "ffcf4a", "b45bff"][int(rng.integers(0, 4))]), np.float32) / 255
        tipo = int(rng.integers(0, 3))
        pw, ph = (int(bw * 0.18), int(min(bh * 0.55, 160))) if tipo == 0 else (int(bw * 0.7), int(rng.integers(14, 24)))
        px = x + (bw - pw) // 2 if tipo else x + int(bw * 0.12)
        py = topo + int(rng.uniform(0.08, 0.3) * bh)
        pad = 28
        lay = Image.new("L", (pw + 2 * pad, ph + 2 * pad), 0)
        d = ImageDraw.Draw(lay)
        if tipo == 0:      # coluna com "sílabas" (blocos)
            yy = pad
            while yy < pad + ph - 8:
                hh = int(rng.integers(8, 16))
                d.rectangle([pad + 2, yy, pad + pw - 2, yy + hh], outline=255, width=2)
                yy += hh + 5
        elif tipo == 1:    # faixa com barras
            d.rounded_rectangle([pad, pad, pad + pw, pad + ph], radius=ph // 2, outline=255, width=2)
            for k in range(3, pw - 6, 12):
                d.line([pad + k, pad + 4, pad + k + 5, pad + ph - 4], fill=255, width=2)
        else:              # setas
            for k in range(0, pw - ph, ph + 6):
                d.line([pad + k, pad, pad + k + ph // 2, pad + ph // 2, pad + k, pad + ph], fill=255, width=3)
        nucleo = np.asarray(lay, np.float32) / 255
        glow = np.asarray(lay.filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
        crop = (nucleo[..., None] * (0.6 + 0.4 * cor) + glow[..., None] * cor * 1.6)
        self.placas.append((crop.astype(np.float32), px - pad, py - pad, int(rng.integers(1, 3)), rng.random(), rng.random() < 0.3))

    def _chuva(self):
        c = np.zeros((H, W), np.float32)
        for _ in range(900):
            x, y = int(rng.integers(0, W)), int(rng.integers(0, H))
            ln = int(rng.integers(10, 26))
            k = rng.uniform(0.15, 0.45)
            for i in range(ln):
                c[(y + i) % H, (x - i // 5) % W] += k * (i / ln)
        return c

    def quadro(self, i):
        ph = i / self.N
        f = self.ceu.copy()
        # névoa rosa que vai e volta (duas camadas, cada uma nasce e some)
        for j, n in enumerate(self.neblina):
            fase = (ph + j * 0.5) % 1
            a = math.sin(math.pi * fase) ** 2
            dx = int((fase - 0.5) * 120)
            nn = np.roll(n, dx, axis=1)
            f += (nn[..., None] ** 2.2) * np.array([0.55, 0.12, 0.45], np.float32) * 0.22 * a * \
                np.clip(np.linspace(-0.2, 1.3, H), 0, 1)[:, None, None]
        # carros voadores (atrás da camada da frente)
        for c in self.carros:
            x = ((c["x0"] + c["voltas"] * ph) % 1) * (W + 200) - 100
            y = int(c["y"] + 6 * math.sin(2 * math.pi * (ph * 2 + c["x0"])))
            col = np.array(c["cor"], np.float32) / 255
            rastro = int(60 * c["esc"])
            sgn = 1 if c["voltas"] > 0 else -1
            for k in range(rastro):
                xx = int(x - sgn * k)
                if 0 <= xx < W and 0 <= y < H:
                    f[y, xx] += col * (1 - k / rastro) * 0.6
            xi = int(x)
            if 2 <= xi < W - 2 and 2 <= y < H - 2:
                f[y - 1:y + 2, xi - 1:xi + 2] += col * 1.2
        f = f * (1 - self.mask[..., None]) + self.cidade * self.mask[..., None]
        for (x, y, w, h, cor, fr, fs) in self.janelas:
            on = math.sin(2 * math.pi * (fr * ph + fs)) > 0.2
            if on:
                f[y:y + h, x:x + w] += np.array(cor, np.float32) * 0.85
        for (crop, x, y, fr, fs, falha) in self.placas:
            k = 0.82 + 0.18 * math.sin(2 * math.pi * (fr * ph + fs))
            if falha:   # letreiro com mau contato: apaga por instantes, sempre nos mesmos pontos do loop
                g = (ph * 4 + fs) % 1
                if 0.10 < g < 0.13 or 0.16 < g < 0.18:
                    k = 0.08
            blit_add(f, crop, x, y, k)
        f += self.brilho_rua * 0.55 * (0.9 + 0.1 * math.sin(2 * math.pi * ph * 2))
        chuva = np.roll(self.chuva, int(ph * H * 9), axis=0)
        chuva = np.roll(chuva, -int(ph * W * 1.8 / 1) % W, axis=1) if False else chuva
        f += chuva[..., None] * np.array([0.55, 0.6, 0.85], np.float32) * 0.5
        f *= self.vin
        return f


# ================================================================== 2. ÓRBITA (espaço)
class Orbita:
    nome, segundos = "orbita", 16

    def __init__(self):
        self.N = self.segundos * FPS
        base = grad_v([(0, hexc("020208")), (0.6, hexc("05061a")), (1, hexc("0b0620"))])
        P = self.P = 24                   # margem: a nebulosa desliza dentro de uma tela maior (sem emenda na borda)
        HP, WP = H + 2 * P, W + 2 * P
        n1, n2, n3 = ruido(HP, WP, 3.3, 21), ruido(HP, WP, 3.0, 22), ruido(HP, WP, 3.8, 23)
        y, x = np.mgrid[-P:H + P, -P:W + P].astype(np.float32)
        faixa = np.exp(-(((y - H * 0.55) - (x - W / 2) * -0.32) / (H * 0.30)) ** 2)   # "via láctea" diagonal
        neb = np.zeros((HP, WP, 3), np.float32)
        neb += (n1 ** 2.4)[..., None] * np.array([0.55, 0.12, 0.65], np.float32)
        neb += (n2 ** 3.0)[..., None] * np.array([0.05, 0.45, 0.6], np.float32)
        neb += (n3 ** 1.5)[..., None] * np.array([0.25, 0.08, 0.3], np.float32) * 0.5
        self.neb = neb * (0.25 + 0.95 * faixa[..., None])
        self.poeira = (ruido(HP, WP, 2.2, 24) ** 5)[..., None] * faixa[..., None] * 0.6   # pontinhos na faixa
        self.base = base
        # estrelas (algumas piscam com frequência inteira)
        self.est = []
        for _ in range(1400):
            sx, sy = int(rng.integers(0, W)), int(rng.integers(0, H))
            b = rng.uniform(0.15, 1.0) ** 2.5
            cor = np.array([1.0, 0.95, 0.9]) if rng.random() < .7 else (np.array([0.7, 0.85, 1.0]) if rng.random() < .6 else np.array([1.0, 0.75, 0.6]))
            self.est.append((sx, sy, b, cor.astype(np.float32), int(rng.integers(1, 4)), rng.random(), rng.random() < 0.25))
        self.campo = np.zeros((H, W, 3), np.float32)
        self.pisca = []
        for e in self.est:
            if e[6]:
                self.pisca.append(e)
            else:
                self.campo[e[1], e[0]] += e[3] * e[2]
        brilhantes = np.zeros((H, W, 3), np.float32)
        for e in self.est:
            if e[2] > 0.55:
                brilhantes[e[1], e[0]] += e[3] * e[2] * 3
        self.campo += borrar(np.clip(brilhantes, 0, 1), 2.2) * 0.9
        # planeta grande embaixo à esquerda, com nuvens que giram (textura que dá a volta)
        self.pr, self.pcx, self.pcy = 360, 250, 860
        self.tex = ruido(512, 1024, 3.4, 25)
        self.tex2 = ruido(512, 1024, 2.8, 26)
        self.vin = vinheta(0.5)
        self.cadentes = [dict(t0=rng.random(), x=rng.uniform(W * 0.3, W * 1.0), y=rng.uniform(0, H * 0.4),
                              ang=rng.uniform(2.4, 2.8), vel=rng.uniform(900, 1400)) for _ in range(3)]
        # satélite / estação em órbita (dá 1 volta no loop)
        self.lua_r = 22

    def quadro(self, i):
        ph = i / self.N
        f = self.base.copy()
        # nebulosa "respira": deriva num círculo pequeno (loop exato) + leve pulso
        ox, oy = int(18 * math.cos(2 * math.pi * ph)), int(10 * math.sin(2 * math.pi * ph))
        P = self.P
        f += self.neb[P + oy:P + oy + H, P + ox:P + ox + W] * (0.92 + 0.08 * math.sin(2 * math.pi * ph))
        f += self.poeira[P + oy // 2:P + oy // 2 + H, P + ox // 2:P + ox // 2 + W] * np.array([0.9, 0.8, 1.0], np.float32)
        f += self.campo
        for (sx, sy, b, cor, fr, fs, _) in self.pisca:
            k = 0.5 + 0.5 * math.sin(2 * math.pi * (fr * ph + fs))
            f[sy, sx] += cor * b * (0.2 + 1.2 * k)
            if b > 0.4:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if 0 <= sx + dx < W and 0 <= sy + dy < H:
                        f[sy + dy, sx + dx] += cor * b * k * 0.35
        # estrelas cadentes (cada uma aparece uma vez por loop)
        for c in self.cadentes:
            u = (ph - c["t0"]) % 1
            dur = 0.05
            if u < dur:
                p = u / dur
                hx, hy = c["x"] + math.cos(c["ang"]) * c["vel"] * p * 0.6, c["y"] - math.sin(c["ang"]) * c["vel"] * p * -0.6
                for k in range(90):
                    xx = int(hx - math.cos(c["ang"]) * k * 1.2)
                    yy = int(hy + math.sin(c["ang"]) * k * -1.2)
                    if 0 <= xx < W and 0 <= yy < H:
                        f[yy, xx] += np.array([0.9, 0.9, 1.0], np.float32) * (1 - k / 90) * math.sin(math.pi * p) * 1.2
        self._desenha_planeta(f, ph)
        f *= self.vin
        return f

    def _desenha_planeta(self, f, ph):
        r, cx, cy = self.pr, self.pcx, self.pcy
        y0, y1 = max(0, cy - r - 40), H
        x0, x1 = max(0, cx - r - 40), min(W, cx + r + 40)
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
        dx, dy = (xx - cx) / r, (yy - cy) / r
        d2 = dx * dx + dy * dy
        dentro = d2 < 1
        z = np.sqrt(np.clip(1 - d2, 0, 1))
        lon = (np.arctan2(dx, z) / math.pi * 0.5 + 0.5)           # 0..1 na face visível
        lat = (np.arcsin(np.clip(dy, -1, 1)) / math.pi + 0.5)
        u = ((lon * 0.5 + ph) % 1) * 1023                         # gira 1 volta no loop
        v = lat * 511
        u2 = ((lon * 0.5 + ph * 2) % 1) * 1023                    # nuvens giram mais rápido
        tx = self.tex[v.astype(int).clip(0, 511), u.astype(int).clip(0, 1023)]
        nv = self.tex2[v.astype(int).clip(0, 511), u2.astype(int).clip(0, 1023)]
        oceano = np.stack([0.03 + 0.06 * tx, 0.16 + 0.2 * tx, 0.34 + 0.3 * tx], -1)
        terra = np.stack([0.55 * tx + 0.15, 0.42 * tx + 0.12, 0.25 * tx + 0.08], -1)
        sup = np.where((tx > 0.55)[..., None], terra, oceano)
        sup = sup * (1 - np.clip((nv - 0.5) * 2.5, 0, 1)[..., None]) + np.clip((nv - 0.5) * 2.5, 0, 1)[..., None] * 0.9
        luz = np.clip(dx * 0.55 - dy * 0.75 + z * 0.35, 0, 1) ** 1.2      # sol vindo de cima à direita
        cor = sup * (0.04 + luz[..., None])
        reg = f[y0:y1, x0:x1]
        reg[:] = np.where(dentro[..., None], cor, reg)
        dist = np.sqrt(d2)
        atm = np.exp(-((dist - 1) * r / 14) ** 2) * np.clip(dx * 0.6 - dy * 0.8 + 0.3, 0, 1)
        reg += atm[..., None] * np.array([0.3, 0.6, 1.0], np.float32) * 0.9


# ================================================================== 3. ENTARDECER (paisagem)
class Entardecer:
    nome, segundos = "entardecer", 20

    def __init__(self):
        self.N = self.segundos * FPS
        self.hz = int(H * 0.64)        # linha do horizonte (beira do lago)
        ceu = grad_v([(0, hexc("1b1740")), (0.22, hexc("4a2a6e")), (0.42, hexc("b8487a")),
                      (0.55, hexc("f2775a")), (0.62, hexc("ffb35c")), (0.64, hexc("ffd38a")), (1, hexc("ffd38a"))])
        self.sx, self.sy, self.sr = 820, self.hz - 78, 58
        y, x = np.mgrid[0:H, 0:W].astype(np.float32)
        d = np.sqrt((x - self.sx) ** 2 + ((y - self.sy) * 1.15) ** 2)
        ceu += (np.exp(-d / 260) * 0.55)[..., None] * np.array([1.0, 0.55, 0.25], np.float32)
        ceu += (np.exp(-d / 90) * 0.5)[..., None] * np.array([1.0, 0.8, 0.5], np.float32)
        sol = np.clip((self.sr - d) / 2.5, 0, 1)
        ceu = ceu * (1 - sol[..., None]) + sol[..., None] * np.array([1.0, 0.93, 0.72], np.float32)
        for _ in range(120):   # primeiras estrelas lá em cima
            sx, sy = int(rng.integers(0, W)), int(rng.integers(0, int(H * 0.18)))
            ceu[sy, sx] += rng.uniform(0.1, 0.4)
        self.ceu = ceu
        # serras: 4 camadas com perspectiva atmosférica (as de trás quase da cor do céu)
        self.terra = np.zeros((H, W, 3), np.float32)
        self.tmask = np.zeros((H, W), np.float32)
        serras = [(self.hz - 40, 150, 1.7, (176, 84, 120), 31), (self.hz - 10, 120, 1.9, (112, 48, 96), 32),
                  (self.hz + 4, 90, 2.1, (58, 26, 62), 33), (self.hz + 6, 46, 1.4, (26, 12, 32), 34)]
        for base, amp, rug, cor, seed in serras:
            lin = silhueta(base, amp, rug, seed)
            m = (y >= lin[None, :]) & (y <= self.hz + 6)
            c = np.array(cor, np.float32) / 255
            sombra = np.clip((y - lin[None, :]) / 140, 0, 1)[..., None] * 0.35
            self.terra = np.where(m[..., None], c * (1 - sombra), self.terra)
            self.tmask = np.maximum(self.tmask, m.astype(np.float32))
        # árvores (pinheiros) na margem da frente
        img = Image.new("L", (W, H), 0)
        dd = ImageDraw.Draw(img)
        xx = 0
        while xx < W:
            if rng.random() < 0.55 or xx < 260 or xx > 1080:
                hh = rng.uniform(25, 80) * (1.6 if (xx < 220 or xx > 1100) else 1)
                ww = hh * 0.33
                for k in range(4):
                    t = self.hz + 6 - hh * (k / 4)
                    dd.polygon([(xx - ww * (1 - k * 0.2), t), (xx + ww * (1 - k * 0.2), t), (xx, t - hh * 0.45)], fill=255)
            xx += int(rng.integers(8, 22))
        arv = np.asarray(img, np.float32) / 255
        self.terra = self.terra * (1 - arv[..., None]) + arv[..., None] * np.array([0.06, 0.03, 0.08], np.float32)
        self.tmask = np.maximum(self.tmask, arv)
        self.nuvens = [self._nuvem(s) for s in range(7)]
        self.passaros = [dict(x0=rng.random(), y=rng.uniform(H * 0.22, H * 0.42), n=int(rng.integers(3, 7)),
                              fs=rng.random(), esc=rng.uniform(0.7, 1.2)) for _ in range(2)]
        o = ruido(H - self.hz - 6, W // 16, 3.0, 41)              # ruído esticado na horizontal = marolas
        self.ondas = np.asarray(Image.fromarray((o * 255).astype(np.uint8)).resize((W, o.shape[0]), Image.BICUBIC), np.float32) / 255
        self.vin = vinheta(0.45)

    def _nuvem(self, s):
        r = np.random.default_rng(100 + s)
        w, h = int(r.integers(380, 700)), int(r.integers(55, 110))
        n = ruido(h * 2, w * 2, 3.4, 200 + s)[:h, :w]
        n = (n - n.min()) / max(n.max() - n.min(), 1e-6)
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        forma = np.clip(1 - (((xx - w / 2) / (w / 2)) ** 2 + ((yy - h * 0.5) / (h * 0.5)) ** 2), 0, 1)
        a = np.clip((n * forma ** 0.5 - 0.25) * 2.2, 0, 1) ** 1.3
        # luz do sol por baixo (rosa/laranja) e topo mais escuro (roxo)
        grad = (yy / h)[..., None]
        cor = np.array([0.42, 0.26, 0.48], np.float32) * (1 - grad) + np.array([1.0, 0.55, 0.45], np.float32) * grad
        return dict(rgb=cor * (0.75 + 0.35 * n[..., None]), a=a * 0.9, y=int(r.uniform(H * 0.06, H * 0.40)),
                    x=r.uniform(0, W), fase=r.random(), vel=r.uniform(30, 70))

    def quadro(self, i):
        ph = i / self.N
        f = self.ceu.copy()
        # nuvens: andam devagar e nascem/somem (o loop fecha sem salto)
        for c in self.nuvens:
            u = (ph + c["fase"]) % 1
            a = math.sin(math.pi * u) ** 2
            x = int(c["x"] + (u - 0.5) * c["vel"] * self.segundos) - c["a"].shape[1] // 2
            blit_alpha(f, c["rgb"], c["a"] * a, x, c["y"])
        # pássaros cruzando (1 volta no loop), batendo as asas
        for p in self.passaros:
            bx = ((p["x0"] + ph) % 1) * (W + 300) - 150
            for k in range(p["n"]):
                px = bx - k * 22 * p["esc"]
                py = p["y"] + abs(k - p["n"] // 2) * 9 * p["esc"] - (k % 2) * 4
                asa = math.sin(2 * math.pi * (ph * 40 + k * 0.3 + p["fs"]))
                s = 7 * p["esc"]
                for t in np.linspace(-1, 1, 15):
                    xx = int(px + t * s)
                    yy = int(py - abs(t) * s * 0.6 * asa)
                    if 0 <= xx < W and 0 <= yy < H:
                        f[yy, xx] = f[yy, xx] * 0.3 + np.array([0.1, 0.05, 0.12], np.float32) * 0.7
        f = f * (1 - self.tmask[..., None]) + self.terra * self.tmask[..., None]
        # lago: reflexo do céu (espelhado) ondulando + brilho do sol tremendo
        hz = self.hz + 6
        alt = H - hz
        ys = np.arange(alt)
        rows = np.clip(hz - 1 - ys, 0, H - 1)
        refl = f[rows]                                      # (alt, W, 3)
        ond = np.roll(self.ondas, int(ph * W), axis=1)       # 1 volta no loop
        ond2 = np.roll(self.ondas[::-1], -int(ph * W * 2), axis=1)
        desl = ((ond + ond2) - 1.0) * (2 + ys[:, None] * 0.06) + np.sin(ys[:, None] * 0.35 - 2 * math.pi * ph * 6) * (0.5 + ys[:, None] * 0.02)
        xi = (np.arange(W)[None, :] + desl).astype(int) % W
        refl = refl[ys[:, None], xi]
        escuro = np.linspace(0.75, 0.45, alt)[:, None, None]
        agua = refl * escuro * np.array([0.92, 0.88, 1.0], np.float32)
        # caminho de luz do sol
        cx = self.sx
        larg = 30 + ys * 0.9
        caminho = np.exp(-((np.arange(W)[None, :] - cx) / larg[:, None]) ** 2)
        cintila = np.clip((ond * 0.6 + ond2 * 0.6 - 0.45) * 4, 0, 1)
        agua += (caminho * cintila)[..., None] * np.array([1.0, 0.78, 0.45], np.float32) * 0.9
        f[hz:] = agua
        f[hz - 1:hz + 1] += np.array([0.25, 0.15, 0.1], np.float32)
        f *= self.vin
        return f


CENAS = {"neon": Neon, "orbita": Orbita, "entardecer": Entardecer}


def gerar(nome, saida, so_quadro=None):
    cena = CENAS[nome]()
    os.makedirs(saida, exist_ok=True)
    if so_quadro is not None:
        img = np.clip(cena.quadro(so_quadro) * 255, 0, 255).astype(np.uint8)
        p = os.path.join(saida, f"{nome}-{so_quadro}.png")
        Image.fromarray(img).save(p)
        print(p)
        return
    ogv = os.path.join(saida, f"{nome}.ogv")
    ff = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24",
                           "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libtheora", "-q:v", "6",
                           "-pix_fmt", "yuv420p", ogv], stdin=subprocess.PIPE)
    for i in range(cena.N):
        q = np.clip(cena.quadro(i) * 255, 0, 255).astype(np.uint8)
        q = (q.astype(np.int16) + rng.integers(-1, 2, q.shape, dtype=np.int16)).clip(0, 255).astype(np.uint8)  # dither: sem faixas no degradê
        ff.stdin.write(q.tobytes())
        if i == 0:
            Image.fromarray(q).save(os.path.join(saida, f"{nome}.jpg"), quality=88)   # miniatura no seletor
    ff.stdin.close()
    ff.wait()
    print(ogv, os.path.getsize(ogv) // 1024, "KB")


if __name__ == "__main__":
    a = sys.argv[1:]
    saida = a[a.index("--saida") + 1] if "--saida" in a else os.path.join(os.path.dirname(__file__), "../console/fundos")
    q = int(a[a.index("--quadro") + 1]) if "--quadro" in a else None
    alvo = a[0] if a and not a[0].startswith("--") else "todos"
    for n in (CENAS if alvo == "todos" else [alvo]):
        gerar(n, saida, q)
