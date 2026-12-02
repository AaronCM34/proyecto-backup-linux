#!/bin/bash

# Sistema de monitoreo de eventos Linux
# Modos: prueba y --journal

set -Eeuo pipefail
umask 077

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVO_LOG="$BASE_DIR/logs/eventos_prueba.log"
DIRECTORIO_REPORTES="$BASE_DIR/reportes"

MODO="${1:-prueba}"
FECHA="$(date '+%Y-%m-%d_%H-%M-%S')"
REPORTE="$DIRECTORIO_REPORTES/monitoreo_${MODO}_${FECHA}.txt"

TEMPORAL=""

limpiar() {
    if [[ -n "$TEMPORAL" && -f "$TEMPORAL" ]]; then
        rm -f "$TEMPORAL"
    fi
}
trap limpiar EXIT

notificar() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Monitoreo Linux" "$1" 2>/dev/null || true
    fi
}

error() {
    echo "[ERROR] $1" >&2
    notificar "Error en el sistema de monitoreo"
    exit 1
}

mkdir -p "$DIRECTORIO_REPORTES"

for herramienta in awk date; do
    command -v "$herramienta" >/dev/null 2>&1 ||
        error "No está disponible: $herramienta"
done

case "$MODO" in
    prueba)
        [[ -f "$ARCHIVO_LOG" ]] ||
            error "No existe $ARCHIVO_LOG"

        [[ -r "$ARCHIVO_LOG" ]] ||
            error "No se puede leer el archivo de prueba"

        ENTRADA="$ARCHIVO_LOG"
        ;;
    --journal)
        for herramienta in journalctl jq; do
            command -v "$herramienta" >/dev/null 2>&1 ||
                error "No está disponible: $herramienta"
        done

        TEMPORAL="$(mktemp)" ||
            error "No se pudo crear archivo temporal"

        if ! journalctl -q --since "today" -o json --no-pager \
            > "$TEMPORAL"; then
            error "No se pudieron consultar los registros"
        fi
        ;;
    *)
        echo "Uso:"
        echo "  bash analizar_eventos.sh"
        echo "  bash analizar_eventos.sh --journal"
        exit 2
        ;;
esac

echo "======================================"
echo " SISTEMA DE MONITOREO DE EVENTOS"
echo "======================================"

if [[ "$MODO" == "prueba" ]]; then

    if ! awk -v modo="$MODO" -v fecha="$(date)" '
    BEGIN {
        info=0
        warning=0
        error=0
        critical=0
        failed=0
        auth=0
        otros=0
        total=0
    }
    {
        if ($0 == "") next
        total++

        if ($3 == "INFO") info++
        else if ($3 == "WARNING") warning++
        else if ($3 == "ERROR") error++
        else if ($3 == "CRITICAL") critical++
        else if ($3 == "FAILED") failed++
        else otros++
    }
    END {
        print "REPORTE DE MONITOREO DE EVENTOS"
        print "Fecha: " fecha
        print "Modo: " modo
        print "--------------------------------------"
        print "Total de eventos: " total
        print "Informativos (INFO): " info
        print "Advertencias (WARNING): " warning
        print "Errores (ERROR): " error
        print "Criticos (CRITICAL): " critical
        print "Autenticaciones fallidas (FAILED): " failed
        print "Actividad de autenticacion (AUTH): " auth
        print "Otros eventos: " otros
        print "--------------------------------------"

        if (critical > 0 || error > 0 || failed > 0)
            print "ESTADO: ALERTA - Requiere revision"
        else if (warning > 0)
            print "ESTADO: ADVERTENCIA - Revisar eventos"
        else
            print "ESTADO: Sin eventos de riesgo identificados"

        print ""
        print "NOTA: Los patrones detectados requieren revision humana."
        print "No constituyen por si solos una confirmacion de ataque."
    }
    ' "$ENTRADA" > "$REPORTE"; then
        error "No se pudo generar el reporte de prueba"
    fi

else

    # Conteo por prioridad nativa de systemd-journald.
    # Los indicadores AUTH son secundarios y no se suman al total.

    if ! jq -sr '
        [ .[] ] as $e |
        [
            ($e | length),
            ($e | map(select(((.PRIORITY // "6") | tonumber) <= 2)) | length),
            ($e | map(select((.PRIORITY // "6") == "3")) | length),
            ($e | map(select((.PRIORITY // "6") == "4")) | length),
            ($e | map(select(((.PRIORITY // "6") | tonumber) >= 5)) | length),
            ($e | map(select(
                ((.MESSAGE // "") |
                test("authentication failure|failed password|invalid user|user unknown|authentication failed|failed to authenticate"; "i"))
            )) | length),
            ($e | map(select(
                ((.COMM // "") == "sudo" or (.SYSLOG_IDENTIFIER // "") == "sudo")
                and
                ((.MESSAGE // "") | test("session (opened|closed)"; "i"))
            )) | length)
        ] | @tsv
    ' "$TEMPORAL" > "$TEMPORAL.conteos"; then
        error "No se pudieron analizar los registros JSON"
    fi

    IFS=$'\t' read -r TOTAL CRITICAL ERRORES WARNING INFO FAILED AUTH \
        < "$TEMPORAL.conteos"

    {
        echo "REPORTE DE MONITOREO DE EVENTOS"
        echo "Fecha: $(date)"
        echo "Modo: journalctl (prioridades nativas)"
        echo "--------------------------------------"
        echo "Total de eventos: $TOTAL"
        echo "Informativos / NOTICE (INFO): $INFO"
        echo "Advertencias (WARNING): $WARNING"
        echo "Errores (ERROR): $ERRORES"
        echo "Criticos / ALERT / EMERGENCY: $CRITICAL"
        echo "Autenticaciones fallidas (indicador): $FAILED"
        echo "Sesiones sudo (indicador): $AUTH"
        echo "--------------------------------------"

        if (( CRITICAL > 0 || ERRORES > 0 || FAILED > 0 )); then
            echo "ESTADO: ALERTA - Requiere revision"
        elif (( WARNING > 0 )); then
            echo "ESTADO: ADVERTENCIA - Revisar eventos"
        else
            echo "ESTADO: Sin eventos de riesgo identificados"
        fi

        echo ""
        echo "NOTA: Los indicadores de autenticacion son secundarios."
        echo "No se suman al total para evitar duplicar eventos."
        echo "Una prioridad alta no confirma por si sola un ataque."
    } > "$REPORTE"

    rm -f "$TEMPORAL.conteos"
fi

echo "[OK] Analisis completado."
echo "[OK] Reporte generado."
echo "Ubicacion: $REPORTE"

if /usr/bin/grep -q 'ESTADO: ALERTA' "$REPORTE"; then
    notificar "Se detectaron eventos importantes. Revisa el reporte."
elif /usr/bin/grep -q 'ESTADO: ADVERTENCIA' "$REPORTE"; then
    notificar "Se detectaron advertencias. Revisa el reporte."
else
    notificar "Monitoreo completado sin alertas identificadas."
fi

echo "======================================"
