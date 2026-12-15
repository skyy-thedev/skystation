#!/usr/bin/env python3
"""13.58: jogos de PC "não encontrados pelo Heroic".

- a pasta da Epic no HD mudou de /mnt/pc/epic1 para /mnt/pc/epic2: o caminho anotado no Heroic é consertado;
- o jogo do HD do Windows (pcjogos.json) sempre ganha o caminho de agora;
- jogo da GOG instalado em /mnt/pc/... também;
- o Proton escolhido no Heroic sumiu: troca pelo da mesma família que existe (padrão e por jogo).
"""
import importlib.machinery, importlib.util, json, os, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
raiz = tempfile.mkdtemp()
os.environ["HOME"] = os.path.join(raiz, "home")
os.environ["SKY_PC_MNT"] = os.path.join(raiz, "mnt", "pc")
spec = importlib.util.spec_from_loader("pc", importlib.machinery.SourceFileLoader(
    "pc", os.path.join(AQUI, "..", "bin", "sky-pc")))
pc = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pc)
pc.rodando = lambda padrao: False
falhas = 0


def ok(cond, msg):
    global falhas
    print(("ok   " if cond else "FALHA ") + msg)
    if not cond:
        falhas += 1


def grava(p, d):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    json.dump(d, open(p, "w"))


mnt = os.environ["SKY_PC_MNT"]
for d in ("epic2/TheWitcher3", "epic2/HogwartsLegacy", "epic2/GOG/Celeste"):
    os.makedirs(os.path.join(mnt, d))
grava(os.path.join(pc.LEGENDARY, "installed.json"), {
    "Witcher": {"title": "The Witcher 3", "install_path": f"{mnt}/epic1/TheWitcher3"},
    "Hogwarts": {"title": "Hogwarts Legacy", "install_path": f"{mnt}/epic1/HogwartsLegacy"},
    "Sumiu": {"title": "Jogo apagado", "install_path": f"{mnt}/epic1/Apagado"},
})
grava(pc.GOG_INSTALADOS, {"installed": [{"appName": "1234", "install_path": f"{mnt}/epic1/GOG/Celeste"}]})
epic = [{"appName": "Witcher", "ponto": f"{mnt}/epic2/TheWitcher3", "mae": f"{mnt}/epic2"}]

n = pc.consertar_caminhos(epic)
inst = json.load(open(os.path.join(pc.LEGENDARY, "installed.json")))
ok(inst["Witcher"]["install_path"] == f"{mnt}/epic2/TheWitcher3", "jogo do HD do Windows: caminho de agora")
ok(inst["Hogwarts"]["install_path"] == f"{mnt}/epic2/HogwartsLegacy", "jogo que só mudou de epicN: achado na outra montagem")
ok(inst["Sumiu"]["install_path"] == f"{mnt}/epic1/Apagado", "jogo apagado de verdade: fica como estava")
gog = json.load(open(pc.GOG_INSTALADOS))
ok(gog["installed"][0]["install_path"] == f"{mnt}/epic2/GOG/Celeste", "GOG: caminho consertado")
ok(n == 3, f"3 consertos ({n})")
ok(pc.consertar_caminhos(epic) == 0, "2ª vez: nada a fazer")

# Proton que sumiu
tools = os.path.join(pc.HEROIC_CFG, "heroic/tools/proton")
for d in ("proton-cachyos-10.0-20261201-slr", "GE-Proton10-25"):
    os.makedirs(os.path.join(tools, d))
    open(os.path.join(tools, d, "proton"), "w").close()
velho = {"bin": os.path.join(tools, "proton-cachyos-10.0-20261001-slr", "proton"),
         "name": "Proton - proton-cachyos-10.0-20261001-slr", "type": "proton"}
grava(os.path.join(pc.HEROIC_CFG, "heroic/config.json"), {"defaultSettings": {"wineVersion": velho}})
grava(os.path.join(pc.HEROIC_CFG, "heroic/GamesConfig/Witcher.json"), {"Witcher": {"wineVersion": dict(velho)}})
bom_ge = {"bin": os.path.join(tools, "GE-Proton10-25", "proton"), "name": "Proton - GE-Proton10-25", "type": "proton"}
grava(os.path.join(pc.HEROIC_CFG, "heroic/GamesConfig/Hogwarts.json"), {"Hogwarts": {"wineVersion": bom_ge}})
ok(pc.consertar_wine() == 2, "2 Proton sumidos trocados (padrão e Witcher)")
ds = json.load(open(os.path.join(pc.HEROIC_CFG, "heroic/config.json")))["defaultSettings"]["wineVersion"]
ok("20261201" in ds["name"] and os.path.isfile(ds["bin"]), f"padrão: CachyOS que existe ({ds['name']})")
w = json.load(open(os.path.join(pc.HEROIC_CFG, "heroic/GamesConfig/Witcher.json")))["Witcher"]["wineVersion"]
ok("cachyos" in w["name"], "jogo: mesma família (CachyOS)")
h = json.load(open(os.path.join(pc.HEROIC_CFG, "heroic/GamesConfig/Hogwarts.json")))["Hogwarts"]["wineVersion"]
ok(h == bom_ge, "Proton que existe não é mexido")
ok(pc.consertar_wine() == 0, "2ª vez: nada a fazer")

print("falhas:", falhas)
sys.exit(1 if falhas else 0)
