#!/usr/bin/env python3
"""13.53: limite térmico suave (setup/potencia.sh) numa árvore /sys falsa.

- 'jogo' liga o turbo (mesmo depois de um jogo de PC) e põe o teto no máximo; 'normal' devolve tudo.
- 'pc' liga o turbo com teto de 3,0 GHz (antes: turbo desligado, CPU preso em 2,1 GHz).
- o passo do controle, com um modelo simples de calor do 5500U, não oscila em degraus grandes,
  não fica preso no piso e segura a média abaixo dos ~95 °C em que o firmware trava tudo.
"""
import os, subprocess, sys, tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
SCRIPT = os.path.join(AQUI, "..", "..", "setup", "potencia.sh")
falhas = 0


def ok(cond, msg):
    global falhas
    print(("ok   " if cond else "FALHA ") + msg)
    if not cond:
        falhas += 1


def escrever(p, v):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        f.write(str(v) + "\n")


def ler(p):
    try:
        return open(p).read().strip()
    except OSError:
        return ""


def rodar(raiz, *args):
    env = dict(os.environ, SKY_SYS=raiz)
    return subprocess.run(["bash", SCRIPT, *args], env=env, capture_output=True, text=True, check=True).stdout


raiz = tempfile.mkdtemp()
cpu = f"{raiz}/sys/devices/system/cpu"
for n in range(4):
    escrever(f"{cpu}/cpu{n}/cpufreq/scaling_governor", "powersave")
    escrever(f"{cpu}/cpu{n}/cpufreq/energy_performance_preference", "balance_performance")
    escrever(f"{cpu}/cpu{n}/cpufreq/scaling_max_freq", 4000000)
    escrever(f"{cpu}/cpu{n}/cpufreq/cpuinfo_max_freq", 4000000)
escrever(f"{cpu}/cpufreq/boost", 1)
escrever(f"{raiz}/sys/firmware/acpi/platform_profile", "balanced")
escrever(f"{raiz}/sys/firmware/acpi/platform_profile_choices", "low-power balanced performance")
os.makedirs(f"{raiz}/run", exist_ok=True)

# jogo de PC
rodar(raiz, "pc")
ok(ler(f"{cpu}/cpufreq/boost") == "1", "pc: turbo ligado")
ok(ler(f"{cpu}/cpu2/cpufreq/scaling_max_freq") == "3000000", "pc: teto de 3,0 GHz")
ok(ler(f"{raiz}/sys/firmware/acpi/platform_profile") == "balanced", "pc: perfil equilibrado")
# o jogo de PC não chamou 'normal' (fechou torto) e um emulador abre em seguida
escrever(f"{cpu}/cpufreq/boost", 0)        # pior caso: turbo desligado pela versão antiga
rodar(raiz, "jogo")
ok(ler(f"{cpu}/cpufreq/boost") == "1", "jogo: liga o turbo mesmo vindo de um jogo de PC")
ok(ler(f"{cpu}/cpu0/cpufreq/scaling_max_freq") == "4000000", "jogo: teto no máximo (4,0 GHz)")
ok(ler(f"{cpu}/cpu3/cpufreq/scaling_governor") == "performance", "jogo: governador performance")
ok(ler(f"{raiz}/sys/firmware/acpi/platform_profile") == "performance", "jogo: perfil desempenho")
# o vigia baixou o teto e o jogo fechou
for n in range(4):
    escrever(f"{cpu}/cpu{n}/cpufreq/scaling_max_freq", 2600000)
rodar(raiz, "normal")
ok(ler(f"{cpu}/cpu1/cpufreq/scaling_max_freq") == "4000000", "normal: devolve o teto máximo")
ok(ler(f"{cpu}/cpu1/cpufreq/scaling_governor") == "powersave", "normal: governador de antes")
ok(ler(f"{raiz}/sys/firmware/acpi/platform_profile") == "balanced", "normal: perfil de antes")
ok(ler(f"{cpu}/cpufreq/boost") == "1", "normal: turbo ligado")
ok(not os.path.exists(f"{raiz}/run/skystation-potencia.orig"), "normal: apaga o estado guardado")
# 'normal' sem estado guardado (ex.: reinício do serviço) ainda devolve o teto
for n in range(4):
    escrever(f"{cpu}/cpu{n}/cpufreq/scaling_max_freq", 2000000)
rodar(raiz, "normal")
ok(ler(f"{cpu}/cpu0/cpufreq/scaling_max_freq") == "4000000", "normal sem estado: devolve o teto mesmo assim")


# Controle: modelo simples de calor. A temperatura de equilíbrio sobe com a frequência (4,0 GHz → ~100 °C,
# como nos benchmarks de 08/12), aproxima 25% por segundo e tem ruído de ±4 °C (o Tctl salta).
def simular(piso, topo, segundos=600):
    import random
    random.seed(7)
    teto, frio, t, hist, tetos, temps = topo, 0, 60.0, [], [], []
    for _ in range(segundos):
        alvo = 45 + (teto - 1400) * 55 / 2600       # 1,4 GHz → 45 °C ; 4,0 GHz → 100 °C
        t += (alvo - t) * 0.25
        lido = int(t + random.uniform(-4, 4))
        hist = (hist + [lido])[-3:]
        media = sum(hist) // len(hist)
        out = rodar(raiz, "passo", str(teto), str(media), str(lido), str(frio), str(piso), str(topo)).split()
        novo, frio = int(out[0]), int(out[1])
        tetos.append(novo)
        temps.append(t)
        teto = novo
    return tetos, temps


tetos, temps = simular(2600, 4000, 300)
saltos = max(abs(a - b) for a, b in zip(tetos, tetos[1:]))
fim = tetos[60:]
ok(saltos <= 300, f"controle: maior degrau {saltos} MHz (a 13.52 pulava 1900 MHz)")
ok(min(fim) > 2600, f"controle: não fica preso no piso (mínimo {min(fim)} MHz)")
ok(sum(fim) / len(fim) >= 3000, f"controle: CPU médio {sum(fim) // len(fim)} MHz (13.52 em 08/12: ~2000)")
media_t = sum(temps[60:]) / len(temps[60:])
ok(media_t < 92, f"controle: temperatura média {media_t:.1f} °C (abaixo dos ~95 °C da trava)")
ok(rodar(raiz, "passo", "4000", "70", "70", "0", "2600", "4000").split()[0] == "4000", "controle: frio no topo fica no topo")
ok(rodar(raiz, "passo", "2600", "99", "99", "0", "2600", "4000").split()[0] == "2600", "controle: nunca abaixo do piso")

print("falhas:", falhas)
sys.exit(1 if falhas else 0)
