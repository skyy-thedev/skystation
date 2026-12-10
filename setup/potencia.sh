#!/bin/bash
# SkyStation: potência do processador durante os jogos (comando skystation-potencia, roda como root).
# O sky-run pede "jogo" (emuladores) ou "pc" (jogos de PC) ao abrir um jogo e "normal" ao fechar, escrevendo
# em /var/lib/skystation/pedidos/potencia. Em "jogo": governador performance e preferência de energia no
# máximo, para o processador não ficar em frequência baixa enquanto as threads do emulador esperam umas
# pelas outras. Em "normal": volta ao que estava.
#
# 13.53: limite térmico SUAVE. A 13.52 desligava o turbo inteiro a 90 °C e religava abaixo de 78 °C. No
# benchmark de 08/12 (Forza Motorsport 4 no Xenia) isso deixou o turbo desligado 65% do tempo (CPU em
# ~2,0 GHz em vez de 3,5–4,0 GHz), alternou 36 vezes em 20 min (degrau de 4,0 → 2,1 GHz a cada ~35 s =
# engasgo) e nem evitou a trava do firmware, porque o Tctl salta de 76 para 94 °C entre duas leituras.
# Agora o turbo fica ligado e o vigia mexe no TETO de frequência (scaling_max_freq), em passos de 100 MHz,
# olhando a média das últimas 3 leituras (1 por segundo): esquentou, baixa um pouco; esfriou, sobe um pouco.
# O CPU passa a ficar estável perto do ponto em que o notebook aguenta, sem degraus grandes.
# (O ryzenadj --tctl-temp faria isso no próprio chip, mas só existe no AUR e precisa de iomem=relaxed no boot.)
S="${SKY_SYS:-}"                       # raiz do sysfs (os testes usam uma árvore falsa)
P=$S/var/lib/skystation/pedidos/potencia
ORIG=$S/run/skystation-potencia.orig
TETO_ARQ=$S/run/skystation-teto       # teto atual em MHz (o sky-sysmon anota no benchmark)
modo="${1:-$(cat "$P" 2>/dev/null)}"
[ -n "$1" ] || rm -f "$P"        # "vigiar"/"passo" vêm como argumento: não apaga um pedido novo
CPU=$S/sys/devices/system/cpu
set_all() { for f in $1; do [ -w "$f" ] && echo "$2" >"$f" 2>/dev/null; done; }
GOV="$CPU/cpu*/cpufreq/scaling_governor"
EPP="$CPU/cpu*/cpufreq/energy_performance_preference"
MAXF="$CPU/cpu*/cpufreq/scaling_max_freq"
PROF=$S/sys/firmware/acpi/platform_profile
BOOST="$CPU/cpufreq/boost $CPU/cpufreq/policy*/boost"
guardar() {
    [ -f "$ORIG" ] && return
    {
        echo "gov=$(cat $CPU/cpu0/cpufreq/scaling_governor 2>/dev/null)"
        echo "epp=$(cat $CPU/cpu0/cpufreq/energy_performance_preference 2>/dev/null)"
        echo "prof=$(cat "$PROF" 2>/dev/null)"
        echo "boost=$(cat $CPU/cpufreq/boost $CPU/cpufreq/policy0/boost 2>/dev/null | head -1)"
    } >"$ORIG"
}
# frequência máxima do chip em MHz (com o turbo ligado: 4000 no Ryzen 5 5500U)
max_mhz() { local k; k=$(cat $CPU/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null); echo $(( ${k:-0} / 1000 )); }
aplicar_teto() { set_all "$MAXF" "$(( $1 * 1000 ))"; echo "$1" >"$TETO_ARQ" 2>/dev/null; }
temp() {
    for h in $S/sys/class/hwmon/hwmon*; do
        [ "$(cat "$h/name" 2>/dev/null)" = k10temp ] && { echo $(( $(cat "$h/temp1_input") / 1000 )); return; }
    done
    echo 0
}
# Um passo do controle: recebe teto, média das 3 últimas leituras, leitura atual, contador de frio, piso e
# topo; devolve "teto frio". Fica separado para os testes (console/tests/teste-potencia.py).
QUENTE=87; MUITO=91; PICO=95; FRIO=82
passo() {
    local teto=$1 media=$2 agora=$3 frio=$4 piso=$5 topo=$6
    if [ "$agora" -ge "$PICO" ] || [ "$media" -ge "$MUITO" ]; then
        teto=$((teto - 300)); frio=0
    elif [ "$media" -ge "$QUENTE" ]; then
        teto=$((teto - 100)); frio=0
    elif [ "$media" -le "$FRIO" ]; then
        frio=$((frio + 1))
        [ "$frio" -ge 3 ] && { teto=$((teto + 100)); frio=0; }
    else
        frio=0
    fi
    [ "$teto" -lt "$piso" ] && teto=$piso
    [ "$teto" -gt "$topo" ] && teto=$topo
    echo "$teto $frio"
}
vigiar() {                       # $1 = piso, $2 = topo (MHz)
    local piso=$1 topo=$2 teto=$2 frio=0 t a=0 b=0 media novo
    aplicar_teto "$teto"
    while :; do
        t=$(temp)
        [ "$a" = 0 ] && { a=$t; b=$t; }
        media=$(( (t + a + b) / 3 )); b=$a; a=$t
        read -r novo frio < <(passo "$teto" "$media" "$t" "$frio" "$piso" "$topo")
        if [ "$novo" != "$teto" ]; then
            aplicar_teto "$novo"
            { [ "$novo" = "$piso" ] || [ "$novo" = "$topo" ]; } && \
                logger -t skystation-termico "teto ${novo} MHz a ${t} °C (média ${media})"
            teto=$novo
        fi
        sleep 1
    done
}
parar_vigia() { [ -z "$S" ] && systemctl stop skystation-termico.service >/dev/null 2>&1 || true; }
iniciar_vigia() {                # $1 = piso, $2 = topo
    [ -n "$S" ] && return 0
    systemd-run --quiet --unit=skystation-termico --collect /usr/local/bin/skystation-potencia vigiar "$1" "$2" >/dev/null 2>&1 || true
}
case "$modo" in
vigiar)
    vigiar "${2:-2600}" "${3:-$(max_mhz)}"
    ;;
passo)
    shift; passo "$@"
    ;;
pc)
    # 13.49: jogo de PC depende da GPU, e na APU CPU e GPU dividem a energia e o calor. Antes o turbo ficava
    # desligado (CPU preso em 2,1 GHz); agora fica ligado com teto de 3,0 GHz e o mesmo vigia suave.
    guardar
    parar_vigia
    set_all "$GOV" powersave            # amd-pstate-epp: quem decide é a preferência de energia abaixo
    set_all "$EPP" balance_performance
    set_all "$BOOST" 1
    [ -w "$PROF" ] && grep -qw balanced $S/sys/firmware/acpi/platform_profile_choices 2>/dev/null && echo balanced >"$PROF" 2>/dev/null
    topo=$(max_mhz); [ "$topo" -gt 3000 ] && topo=3000
    aplicar_teto "$topo"
    iniciar_vigia 1800 "$topo"
    ;;
jogo)
    guardar
    parar_vigia
    set_all "$GOV" performance
    set_all "$EPP" performance
    set_all "$BOOST" 1                 # 13.53: garante o turbo (antes ficava desligado se o jogo anterior era de PC)
    [ -w "$PROF" ] && grep -qw performance $S/sys/firmware/acpi/platform_profile_choices 2>/dev/null && echo performance >"$PROF" 2>/dev/null
    topo=$(max_mhz)
    aplicar_teto "$topo"
    iniciar_vigia 2600 "$topo"
    ;;
normal)
    parar_vigia
    if [ -f "$ORIG" ]; then
        . "$ORIG"
        [ -n "$gov" ] && set_all "$GOV" "$gov"
        [ -n "$epp" ] && set_all "$EPP" "$epp"
        [ -n "$prof" ] && [ -w "$PROF" ] && echo "$prof" >"$PROF" 2>/dev/null
        rm -f "$ORIG"
    fi
    set_all "$BOOST" "${boost:-1}"
    aplicar_teto "$(max_mhz)"          # sempre devolve o teto, mesmo sem o arquivo de antes
    rm -f "$TETO_ARQ"
    ;;
esac
exit 0
