#!/bin/bash

# Sistema de copias de seguridad
# Proyecto de automatizacion Linux

set -Eeuo pipefail
umask 077

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE_DIR="$BASE_DIR/datos_empresa"
BACKUP_DIR="$BASE_DIR/backups/almacenamiento"
REPORT_DIR="$BASE_DIR/reportes"

FECHA=$(date +"%Y-%m-%d_%H-%M-%S")
ARCHIVO="backup_$FECHA.tar.gz"
DESTINO="$BACKUP_DIR/$ARCHIVO"
REPORTE="$REPORT_DIR/backup_$FECHA.txt"

# Funcion para mostrar notificaciones en Kali Linux
notificar() {
    local titulo="$1"
    local mensaje="$2"

    if command -v notify-send >/dev/null 2>&1; then
        notify-send "$titulo" "$mensaje" >/dev/null 2>&1 || true
    fi
}

# Crear directorios necesarios
mkdir -p "$BACKUP_DIR" "$REPORT_DIR"

# Comprobar herramientas necesarias
for comando in tar gzip; do
    if ! command -v "$comando" >/dev/null 2>&1; then
        echo "ERROR: No se encuentra $comando"
        notificar "ERROR EN BACKUP" "No se encuentra la herramienta $comando"
        exit 1
    fi
done

# Validar directorios de origen
for carpeta in documentos configuracion; do
    if [ ! -d "$SOURCE_DIR/$carpeta" ]; then
        echo "ERROR: No existe $SOURCE_DIR/$carpeta"
        notificar "ERROR EN BACKUP" "No existe el directorio $carpeta"
        exit 1
    fi
done

echo "=================================="
echo " SISTEMA DE COPIAS DE SEGURIDAD"
echo "=================================="

{
    echo "REPORTE DE COPIA DE SEGURIDAD"
    echo "Fecha: $(date)"
    echo "Origen: $SOURCE_DIR"
    echo "Destino: $DESTINO"
    echo "----------------------------------"
} > "$REPORTE"

# Crear copia comprimida
if tar -czf "$DESTINO" \
    -C "$BASE_DIR" \
    datos_empresa/documentos \
    datos_empresa/configuracion; then

    # Verificar integridad del archivo
    if tar -tzf "$DESTINO" >/dev/null 2>&1; then
        echo "Estado: EXITOSO" >> "$REPORTE"
        echo "Archivo: $ARCHIVO" >> "$REPORTE"
        echo "Tamaño: $(du -h "$DESTINO" | cut -f1)" >> "$REPORTE"

        echo "[OK] Copia de seguridad creada."
        echo "[OK] Integridad verificada."
        echo "Archivo: $DESTINO"
    else
        echo "Estado: ERROR DE INTEGRIDAD" >> "$REPORTE"
        echo "[ERROR] El respaldo no superó la verificación."
        notificar "BACKUP FALLIDO" "El archivo no superó la verificación de integridad."
        exit 1
    fi
else
    echo "Estado: ERROR AL CREAR RESPALDO" >> "$REPORTE"
    echo "[ERROR] No se pudo crear la copia."
    notificar "BACKUP FALLIDO" "No se pudo crear la copia de seguridad."
    exit 1
fi

echo "----------------------------------"
echo "Reporte guardado en: $REPORTE"
echo "Proceso finalizado."
notificar "BACKUP EXITOSO" "Copia creada y verificada correctamente: $ARCHIVO"
