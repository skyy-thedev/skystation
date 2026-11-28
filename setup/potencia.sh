#!/bin/bash
# SkyStation: potência do processador durante os jogos (comando skystation-potencia, roda como root).
# O sky-run pede "jogo" ao abrir um jogo e "normal" ao fechar, escrevendo em
# /var/lib/skystation/pedidos/potencia. Em "jogo": governador performance e preferência de energia
# no máximo, para o processador não ficar em frequência baixa enquanto as threads do emulador
# esperam umas pelas outras. Em "normal": volta ao que estava.
P=/var/lib/skystation/pedidos/potencia
ORIG=/run/skystation-potencia.orig
modo="${1:-$(cat "$P" 2>/dev/null)}"
[ -n "$1" ] || rm -f "$P"        # "vigiar" vem como argumento: não apaga um pedido novo
set_all() { for f in $1; do [ -w "$f" ] && echo "$2" >"$f" 2>/dev/null; done; }
GOV="/sys/devices/system/cpu/cpu*/cpufreq/scaling_governor"
EPP="/sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference"
PROF=/sys/firmware/acpi/platform_profile
# 13.49: "pc" = jogo de PC (Steam/Epic/GOG), que depende da GPU. Na APU (Ryzen 5500U + Vega 7) CPU e GPU
# dividem a mesma energia e o mesmo limite de calor: com o CPU em turbo (3,6 GHz) o chip chegava a 93 °C em
# 4 minutos e o notebook travava CPU em 1,4 GHz e GPU em 200-400 MHz pelo resto da partida (benchmarks de
# 26 e 27/11, Death Stranding). Aqui o CPU fica sem turbo e em energia equilibrada: sobra para a GPU.
BOOST="/sys/devices/system/cpu/cpufreq/boost /sys/devices/system/cpu/cpufreq/policy*/boost"
guardar() {
    [ -f "$ORIG" ] && return
    {
        echo "gov=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)"
        echo "epp=$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null)"
        echo "prof=$(cat "$PROF" 2>/dev/null)"
        echo "boost=$(cat /sys/devices/system/cpu/cpufreq/boost /sys/devices/system/cpu/cpufreq/policy0/boost 2>/dev/null | head -1)"
    } >"$ORIG"
}
# 13.52: limitador térmico. Benchmark de 28/11 (GTA Liberty City Stories no PCSX2): turbo em 4 GHz levou o chip a
# 95–101 °C entre o 5º e o 20º minuto; daí em diante a GPU ficou presa em 200 MHz e o CPU foi caindo até 2,8 GHz.
# Aqui o turbo é desligado ao chegar em 90 °C e religado só depois de 15 s abaixo de 78 °C: o chip nunca chega
# perto dos ~95 °C em que o firmware do notebook trava tudo no mínimo (e não solta mais).
LIGA=78; DESLIGA=90
temp() {
    for h in /sys/class/hwmon/hwmon*; do
        [ "$(cat "$h/name" 2>/dev/null)" = k10temp ] && { echo $(( $(cat "$h/temp1_input") / 1000 )); return; }
    done
    echo 0
}
vigiar() {
    local turbo=1 frio=0 t
    while :; do
        t=$(temp)
        if [ "$turbo" = 1 ] && [ "$t" -ge "$DESLIGA" ]; then
            set_all "$BOOST" 0; turbo=0; frio=0
            logger -t skystation-termico "turbo desligado a ${t} °C"
        elif [ "$turbo" = 0 ] && [ "$t" -le "$LIGA" ]; then
            frio=$((frio + 1))
            if [ "$frio" -ge 8 ]; then
                set_all "$BOOST" 1; turbo=1
                logger -t skystation-termico "turbo religado a ${t} °C"
            fi
        else
            frio=0
        fi
        sleep 2
    done
}
parar_vigia() { systemctl stop skystation-termico.service >/dev/null 2>&1 || true; }
case "$modo" in
vigiar)
    vigiar
    ;;
pc)
    guardar
    parar_vigia                          # sem turbo o tempo todo: não precisa vigiar
    set_all "$GOV" powersave            # amd-pstate-epp: quem decide é a preferência de energia abaixo
    set_all "$EPP" balance_performance
    set_all "$BOOST" 0
    [ -w "$PROF" ] && grep -qw balanced /sys/firmware/acpi/platform_profile_choices 2>/dev/null && echo balanced >"$PROF" 2>/dev/null
    ;;
jogo)
    guardar
    parar_vigia
    systemd-run --quiet --unit=skystation-termico --collect /usr/local/bin/skystation-potencia vigiar >/dev/null 2>&1 || true
    set_all "$GOV" performance
    set_all "$EPP" performance
    [ -w "$PROF" ] && grep -qw performance /sys/firmware/acpi/platform_profile_choices 2>/dev/null && echo performance >"$PROF" 2>/dev/null
    ;;
normal)
    parar_vigia
    [ -f "$ORIG" ] || exit 0
    . "$ORIG"
    [ -n "$gov" ] && set_all "$GOV" "$gov"
    [ -n "$epp" ] && set_all "$EPP" "$epp"
    [ -n "$prof" ] && [ -w "$PROF" ] && echo "$prof" >"$PROF" 2>/dev/null
    set_all "$BOOST" "${boost:-1}"
    rm -f "$ORIG"
    ;;
esac
exit 0
