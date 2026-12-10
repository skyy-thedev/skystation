#!/usr/bin/env python3
"""13.55: versão de emulador que não abre jogo ("recusar").

- recusar volta para a versão anterior (ou para a cópia verificada) e anota a versão ruim;
- a atualização (semanal) não instala de novo uma versão recusada; Reinstalar (forçar) ainda instala.
"""
import importlib.machinery, importlib.util, json, os, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_loader("emu", importlib.machinery.SourceFileLoader(
    "emu", os.path.join(AQUI, "..", "..", "setup", "emuladores.py")))
emu = importlib.util.module_from_spec(spec)
spec.loader.exec_module(emu)
falhas = 0


def ok(cond, msg):
    global falhas
    print(("ok   " if cond else "FALHA ") + msg)
    if not cond:
        falhas += 1


raiz = tempfile.mkdtemp()
emu.VAR = os.path.join(raiz, "var")
emu.RECUSADAS = os.path.join(emu.VAR, "recusadas.json")
emu.LOG = os.path.join(raiz, "instalar.log")
emu.registro_verificados = lambda: os.path.join(raiz, "verificados.json")
pasta = os.path.join(raiz, "opt", "rpcs3")


def instalar(p, versao):
    os.makedirs(p, exist_ok=True)
    with open(os.path.join(p, "AppRun"), "w") as f:
        f.write("#!/bin/sh\n")
    os.chmod(os.path.join(p, "AppRun"), 0o755)
    with open(os.path.join(p, ".skystation-versao"), "w") as f:
        f.write(versao)


instalar(pasta, "0.0.42-20100")                 # a nova, que recusa o .iso
instalar(pasta + ".anterior", "0.0.38-18400")   # a de novembro, que abria
e = dict(emu.POR_ID["rpcs3"], pasta=pasta)
emu.POR_ID["rpcs3"] = e
emu.CATALOGO = [e if x["id"] == "rpcs3" else x for x in emu.CATALOGO]

t = emu.Tarefa(e, "recusar")
ok(emu.recusar(e, t), "recusar: volta para a versão anterior")
ok(emu.versao_instalada(e) == "0.0.38-18400", f"recusar: instalada agora {emu.versao_instalada(e)}")
ok(json.load(open(emu.RECUSADAS)) == {"rpcs3": ["0.0.42-20100"]}, "recusar: anota a versão ruim")

baixou = []
emu.release_nova = lambda e: ("0.0.42-20100", "https://exemplo/rpcs3-v0.0.42-20100_linux64.AppImage")
emu.baixar = lambda url, dest, t, etapa: baixou.append(url) or (_ for _ in ()).throw(OSError("sem rede no teste"))
r = emu.fazer_appimage(e, emu.Tarefa(e, "atualizar"), False)
ok(r and not baixou, "semanal: não baixa a versão recusada")
ok(emu.versao_instalada(e) == "0.0.38-18400", "semanal: continua na versão que funciona")
emu.fazer_appimage(e, emu.Tarefa(e, "reinstalar"), True)
ok(baixou, "reinstalar (forçar): ainda tenta a versão nova")

# sem versão anterior nem cópia verificada: avisa e não quebra
import shutil
shutil.rmtree(pasta + ".anterior")
ok(not emu.recusar(e, emu.Tarefa(e, "recusar")), "recusar sem outra versão: avisa que não há para onde voltar")
ok(emu.versao_instalada(e) == "0.0.38-18400", "recusar sem outra versão: não apaga a instalada")

print("falhas:", falhas)
sys.exit(1 if falhas else 0)
