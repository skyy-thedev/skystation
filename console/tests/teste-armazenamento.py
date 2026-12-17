#!/usr/bin/env python3
"""17/dez: Armazenamento detalhado (sky-jogos detalhe) e o comando "sky" do terminal.

- cada plataforma lista os seus jogos com o tamanho de cada um;
- faixas citadas por .cue e .gdi contam dentro do jogo, não como jogos a mais;
- jogo com pasta própria (Dreamcast) aparece uma vez só;
- apps da SkyStore podem ser removidos; o "sky" não mexe fora das pastas de jogos.
Tudo dentro de uma pasta temporária (HOME falso).
"""
import json, os, subprocess, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.join(AQUI, "..", "bin")
falhas = 0


def ok(cond, msg):
    global falhas
    print(("ok   " if cond else "FALHA ") + msg)
    if not cond:
        falhas += 1


def arq(p, tam):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "wb") as f:
        f.write(b"\0" * tam)


with tempfile.TemporaryDirectory() as home:
    roms = os.path.join(home, "skystation/roms")
    os.makedirs(os.path.join(roms, "ps1"))
    with open(os.path.join(roms, "ps1/Crash (USA).cue"), "w") as f:
        f.write('FILE "Crash (USA) (Track 1).bin" BINARY\n  TRACK 01 MODE2/2352\n'
                'FILE "Crash (USA) (Track 2).bin" BINARY\n  TRACK 02 AUDIO\n')
    arq(os.path.join(roms, "ps1/Crash (USA) (Track 1).bin"), 5000)
    arq(os.path.join(roms, "ps1/Crash (USA) (Track 2).bin"), 3000)
    arq(os.path.join(roms, "PlayStation 2/God of War (USA).iso"), 20000)
    arq(os.path.join(roms, "ps2/Gran Turismo 4.iso"), 10000)
    arq(os.path.join(roms, "ps2/covers/Gran Turismo 4.png"), 50)
    os.makedirs(os.path.join(roms, "dreamcast/Shenmue"))
    with open(os.path.join(roms, "dreamcast/Shenmue/Shenmue.gdi"), "w") as f:
        f.write("2\n1 0 4 2352 track01.bin 0\n2 600 0 2352 track02.raw 0\n")
    arq(os.path.join(roms, "dreamcast/Shenmue/track01.bin"), 4000)
    arq(os.path.join(roms, "dreamcast/Shenmue/track02.raw"), 2000)
    arq(os.path.join(home, "skystation/games/doom/doom.wad"), 7000)
    fora = os.path.join(home, "documentos/nao-e-jogo.iso")   # fora das pastas de jogos, dentro do HOME falso
    arq(fora, 100)
    os.makedirs(os.path.join(home, "skystation/loja"))
    with open(os.path.join(home, "skystation/loja/instalados.json"), "w") as f:
        json.dump({"doom": {"nome": "Doom"}}, f)
    env = dict(os.environ, HOME=home)
    d = json.loads(subprocess.run([sys.executable, os.path.join(BIN, "sky-jogos"), "detalhe"], env=env,
                                  capture_output=True, text=True).stdout)
    plat = {p["id"]: p for p in d["plataformas"]}
    ok(d.get("ok") is True, "detalhe responde ok")
    ok(set(plat) == {"ps1", "ps2", "dc"}, "plataformas achadas: %s" % sorted(plat))
    ok(plat.get("ps1", {}).get("n") == 1, "PS1: o .cue conta como 1 jogo (faixas dentro dele)")
    ok(plat.get("ps1", {}).get("jogos", [{}])[0].get("tamanho", 0) >= 8000, "PS1: tamanho inclui as faixas")
    ok(plat.get("ps2", {}).get("n") == 2, "PS2: pastas ps2 e PlayStation 2 somadas, capa não conta")
    ok(plat.get("ps2", {}).get("jogos", [{}])[0].get("nome") == "God of War", "PS2: maior primeiro, sem (USA)")
    ok(plat.get("dc", {}).get("n") == 1, "Dreamcast: jogo com pasta própria aparece uma vez")
    apps = {a["nome"]: a for a in d["apps"]}
    ok(apps.get("Doom", {}).get("removivel") is True and apps["Doom"]["tamanho"] >= 7000, "app da SkyStore removível, com tamanho")

    def sky(*a, entrada=""):
        return subprocess.run([sys.executable, os.path.join(BIN, "sky"), *a], env=env, capture_output=True,
                              text=True, input=entrada)
    r = sky("jogos", "ps2")
    ok("God of War" in r.stdout and "Gran Turismo 4" in r.stdout, "sky jogos ps2 lista os jogos")
    gt = os.path.join(roms, "ps2/Gran Turismo 4.iso")
    r = sky("apagar", gt, entrada="nao\n")
    ok(os.path.exists(gt) and "Nada foi apagado" in r.stdout, "sky apagar sem dizer sim não apaga")
    r = sky("apagar", fora, entrada="sim\n")
    ok(r.returncode != 0 and os.path.exists(fora), "sky apagar recusa arquivo fora das pastas de jogos")
    r = sky("apagar", gt, entrada="sim\n")
    ok(not os.path.exists(gt), "sky apagar com sim apaga o jogo")
    ok(sky("ls", os.path.join(home, "documentos")).returncode != 0, "sky ls não mostra pastas fora dos jogos")

sys.exit(1 if falhas else 0)
