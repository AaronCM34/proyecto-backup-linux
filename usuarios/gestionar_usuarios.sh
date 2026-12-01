
#!/bin/bash

# =====================================================
# SISTEMA EMPRESARIAL DE GESTION DE USUARIOS Y ROLES
# Control de acceso basado en roles (RBAC)
# =====================================================

set -Eeuo pipefail
umask 077

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
RECURSOS="$BASE_DIR/usuarios/recursos"
LOG_DIR="$BASE_DIR/logs"
LOG="$LOG_DIR/gestion_usuarios.log"
REGISTRO="$BASE_DIR/usuarios/usuarios_gestionados.txt"

ROLES=(rol_admin rol_operador rol_auditor)

# -----------------------------------------------------
# VALIDACIONES INICIALES
# -----------------------------------------------------

if [[ $EUID -ne 0 ]]; then
    echo "[ERROR] Ejecuta el sistema con sudo."
    exit 1
fi

for comando in useradd usermod userdel groupadd getent id gpasswd; do
    if ! command -v "$comando" >/dev/null 2>&1; then
        echo "[ERROR] Falta el comando: $comando"
        exit 1
    fi
done

mkdir -p "$LOG_DIR" "$RECURSOS"
touch "$LOG" "$REGISTRO"
chmod 600 "$LOG" "$REGISTRO"

# -----------------------------------------------------
# REGISTRO DE OPERACIONES
# -----------------------------------------------------

registrar() {
    echo "$(date '+%F %T') | $1 | ADMIN: ${SUDO_USER:-root}" >> "$LOG"
}

# -----------------------------------------------------
# VALIDACION DE USUARIOS
# -----------------------------------------------------

validar_usuario() {
    [[ "$1" =~ ^empresa_[a-z][a-z0-9_-]{0,24}$ ]]
}

usuario_gestionado() {
    grep -Fxq "$1" "$REGISTRO"
}

# -----------------------------------------------------
# CREAR GRUPOS DE LA EMPRESA
# -----------------------------------------------------

crear_grupos() {
    local grupo

    for grupo in "${ROLES[@]}"; do
        if ! getent group "$grupo" >/dev/null; then
            if groupadd "$grupo"; then
                echo "[OK] Grupo creado: $grupo"
            else
                echo "[ERROR] No se pudo crear $grupo"
                return 1
            fi
        else
            echo "[INFO] Grupo existente: $grupo"
        fi
    done
}

# -----------------------------------------------------
# SELECCION MULTIPLE DE ROLES
# -----------------------------------------------------

seleccionar_roles() {
    local seleccion rol
    local -A elegidos=()

    echo
    echo "ROLES DISPONIBLES"
    echo "1. Administrador"
    echo "2. Operador"
    echo "3. Auditor"
    echo
    echo "Puedes escribir varios separados por coma."
    read -rp "Roles (ejemplo 2,3): " seleccion

    IFS=',' read -ra opciones <<< "$seleccion"

    GRUPOS_SELECCIONADOS=()

    for opcion in "${opciones[@]}"; do
        opcion="${opcion//[[:space:]]/}"

        case "$opcion" in
            1) rol="rol_admin" ;;
            2) rol="rol_operador" ;;
            3) rol="rol_auditor" ;;
            *)
                echo "[ERROR] Seleccion no valida."
                return 1
                ;;
        esac

        if [[ -z "${elegidos[$rol]+x}" ]]; then
            GRUPOS_SELECCIONADOS+=("$rol")
            elegidos["$rol"]=1
        fi
    done

    [[ ${#GRUPOS_SELECCIONADOS[@]} -gt 0 ]]
}

# -----------------------------------------------------
# CREAR USUARIO
# -----------------------------------------------------

crear_usuario() {
    local usuario grupos

    read -rp "Nombre (empresa_nombre): " usuario

    if ! validar_usuario "$usuario"; then
        echo "[ERROR] Usa el formato empresa_nombre."
        return
    fi

    if id "$usuario" >/dev/null 2>&1; then
        echo "[ERROR] La cuenta ya existe."
        return
    fi

    if ! seleccionar_roles; then
        return
    fi

    grupos=$(IFS=,; echo "${GRUPOS_SELECCIONADOS[*]}")

    if useradd -m -U -s /bin/bash -G "$grupos" "$usuario"; then
        if ! usuario_gestionado "$usuario"; then
            echo "$usuario" >> "$REGISTRO"
        fi

        echo "[OK] Usuario creado: $usuario"
        echo "[OK] Roles asignados: $grupos"
        echo "[INFO] Configura su clave con: passwd $usuario"

        registrar "CREACION usuario=$usuario grupos=$grupos"
    else
        echo "[ERROR] No se pudo crear la cuenta."
    fi
}

# -----------------------------------------------------
# ASIGNAR VARIOS GRUPOS
# -----------------------------------------------------

asignar_grupos() {
    local usuario grupos

    read -rp "Usuario: " usuario

    if ! usuario_gestionado "$usuario" || ! id "$usuario" >/dev/null 2>&1; then
        echo "[ERROR] Usuario no administrado o inexistente."
        return
    fi

    if ! seleccionar_roles; then
        return
    fi

    grupos=$(IFS=,; echo "${GRUPOS_SELECCIONADOS[*]}")

    if usermod -aG "$grupos" "$usuario"; then
        echo "[OK] Grupos adicionales asignados."
        id "$usuario"
        registrar "ASIGNACION usuario=$usuario grupos=$grupos"
    else
        echo "[ERROR] No se pudieron asignar los grupos."
    fi
}

# -----------------------------------------------------
# QUITAR UN ROL
# -----------------------------------------------------

quitar_rol() {
    local usuario grupo opcion

    read -rp "Usuario: " usuario

    if ! validar_usuario "$usuario" ||
       ! usuario_gestionado "$usuario" ||
       ! id "$usuario" >/dev/null 2>&1; then
        echo "[ERROR] Usuario no administrado o inexistente."
        return
    fi

    echo "1. Administrador"
    echo "2. Operador"
    echo "3. Auditor"
    read -rp "Rol que desea quitar: " opcion

    case "$opcion" in
        1) grupo="rol_admin" ;;
        2) grupo="rol_operador" ;;
        3) grupo="rol_auditor" ;;
        *) echo "[ERROR] Opcion no valida."; return ;;
    esac

    if ! id -nG "$usuario" | tr ' ' '\n' | grep -Fxq "$grupo"; then
        echo "[INFO] El usuario no pertenece a ese rol."
        return
    fi

    if gpasswd -d "$usuario" "$grupo"; then
        echo "[OK] Rol retirado: $grupo"
        registrar "REVOCACION usuario=$usuario rol=$grupo"
    else
        echo "[ERROR] No se pudo retirar el rol."
    fi
}

# -----------------------------------------------------
# ELIMINAR USUARIO
# -----------------------------------------------------

eliminar_usuario() {
    local usuario confirmacion

    read -rp "Usuario que desea eliminar: " usuario

    if ! validar_usuario "$usuario"; then
        echo "[ERROR] Nombre de cuenta no valido."
        return
    fi

    if ! usuario_gestionado "$usuario"; then
        echo "[ERROR] Solo puedes eliminar cuentas administradas."
        return
    fi

    if ! id "$usuario" >/dev/null 2>&1; then
        echo "[ERROR] La cuenta no existe."
        return
    fi

    echo "[ADVERTENCIA] Se eliminara la cuenta y su directorio personal."
    read -rp "Escribe ELIMINAR para confirmar: " confirmacion

    if [[ "$confirmacion" != "ELIMINAR" ]]; then
        echo "[INFO] Operacion cancelada."
        return
    fi

    if userdel -r "$usuario"; then
        sed -i "\|^${usuario}$|d" "$REGISTRO"
        echo "[OK] Usuario eliminado."
        registrar "ELIMINACION usuario=$usuario"
    else
        echo "[ERROR] No se pudo eliminar la cuenta."
    fi
}

# -----------------------------------------------------
# CONSULTAR USUARIO
# -----------------------------------------------------

consultar_usuario() {
    local usuario

    read -rp "Usuario: " usuario

    if id "$usuario" >/dev/null 2>&1; then
        echo "INFORMACION DE LA CUENTA"
        id "$usuario"
        groups "$usuario"
    else
        echo "[ERROR] Usuario inexistente."
    fi
}

# -----------------------------------------------------
# LISTAR CUENTAS ADMINISTRADAS
# -----------------------------------------------------

listar_usuarios() {
    echo "USUARIOS ADMINISTRADOS"

    if [[ ! -s "$REGISTRO" ]]; then
        echo "[INFO] No hay cuentas registradas."
        return
    fi

    while IFS= read -r usuario; do
        if id "$usuario" >/dev/null 2>&1; then
            printf "%-25s " "$usuario"
            id -nG "$usuario"
        fi
    done < "$REGISTRO"
}

# -----------------------------------------------------
# CONFIGURAR PERMISOS
# -----------------------------------------------------


aplicar_permisos_departamento() {
    local departamento="$1"
    local grupo="$2"
    local modo_directorio="$3"
    local modo_archivo="$4"
    local ruta="$RECURSOS/$departamento"

    if [ ! -d "$ruta" ]; then
        echo "[ERROR] No existe el directorio: $ruta"
        return 1
    fi

    chown -R "root:$grupo" "$ruta"
    chmod "$modo_directorio" "$ruta"
    find "$ruta" -type d -exec chmod "$modo_directorio" {} +
    find "$ruta" -type f -exec chmod "$modo_archivo" {} +

    echo "[OK] Permisos actualizados para $departamento"
    registrar "PERMISOS departamento=$departamento directorio=$modo_directorio archivos=$modo_archivo"
}


configurar_permisos() {
    local opcion departamento grupo seleccion
    local modo_directorio modo_archivo

    while true; do
        echo
        echo "===================================="
        echo "       GESTION DE PERMISOS"
        echo "===================================="
        echo "1. Configurar permisos recomendados"
        echo "2. Modificar Administracion"
        echo "3. Modificar Operaciones"
        echo "4. Modificar Auditoria"
        echo "5. Volver al menu principal"
        echo "===================================="

        read -rp "Seleccione una opcion: " opcion

        case "$opcion" in
            1)
                aplicar_permisos_departamento administracion rol_admin 2770 660
                aplicar_permisos_departamento operaciones rol_operador 2770 660
                aplicar_permisos_departamento auditoria rol_auditor 2750 640
                echo "[OK] Configuracion recomendada restaurada."
                continue
                ;;
            2)
                departamento="administracion"
                grupo="rol_admin"
                ;;
            3)
                departamento="operaciones"
                grupo="rol_operador"
                ;;
            4)
                departamento="auditoria"
                grupo="rol_auditor"
                ;;
            5)
                return
                ;;
            *)
                echo "[ERROR] Opcion no valida."
                continue
                ;;
        esac

        echo
        echo "Departamento: $departamento"
        echo "1. Lectura y escritura"
        echo "2. Solo lectura"
        echo "3. Permisos personalizados"
        echo "4. Cancelar"

        read -rp "Seleccione el permiso: " seleccion

        case "$seleccion" in
            1)
                aplicar_permisos_departamento \
                    "$departamento" "$grupo" 2770 660
                ;;
            2)
                aplicar_permisos_departamento \
                    "$departamento" "$grupo" 2750 640
                ;;
            3)
                echo
                echo "Introduzca permisos de tres digitos."
                echo "Ejemplos: directorio 750, archivos 640"

                read -rp "Permisos del directorio: " modo_directorio
                read -rp "Permisos de los archivos: " modo_archivo

                if [[ ! "$modo_directorio" =~ ^[0-7]{3}$ ]] ||
                   [[ ! "$modo_archivo" =~ ^[0-7]{3}$ ]]; then
                    echo "[ERROR] Utilice tres digitos octales."
                    continue
                fi

                # Evitar permisos de escritura para otros usuarios.
		if [[ "${modo_directorio:2:1}" =~ [2367] ]] ||
  		   [[ "${modo_archivo:2:1}" =~ [2367] ]]; then
   		    echo "[ERROR] No se permite escritura para otros usuarios."
   		    continue
		fi

                # Los directorios necesitan ejecucion para acceder.
                if (( (8#$modo_directorio / 100) % 10 < 1 )); then
                    echo "[ERROR] El propietario necesita permiso de ejecucion en el directorio."
                    continue
                fi

                aplicar_permisos_departamento \
                    "$departamento" "$grupo" \
                    "2$modo_directorio" "$modo_archivo"
                ;;
            4)
                echo "[INFO] Operacion cancelada."
                ;;
            *)
                echo "[ERROR] Seleccion no valida."
                ;;
        esac
    done
}



# -----------------------------------------------------
# MOSTRAR PERMISOS
# -----------------------------------------------------

mostrar_permisos() {
    echo "DIRECTORIOS Y PERMISOS"
    ls -ld "$RECURSOS"/*
    echo
    echo "ARCHIVOS"
    find "$RECURSOS" -type f -exec ls -l {} \;
}

# -----------------------------------------------------
# CONSULTAR HISTORIAL
# -----------------------------------------------------

mostrar_historial() {
    echo "HISTORIAL DE OPERACIONES"
    tail -n 30 "$LOG"
}

# -----------------------------------------------------
# MENU PRINCIPAL
# -----------------------------------------------------

crear_grupos || exit 1

while true; do
    echo
    echo "=========================================="
    echo " SISTEMA EMPRESARIAL DE ADMINISTRACION"
    echo " CONTROL DE ACCESO BASADO EN ROLES"
    echo "=========================================="
    echo "1. Crear usuario"
    echo "2. Asignar varios grupos"
    echo "3. Quitar un rol"
    echo "4. Eliminar usuario"
    echo "5. Consultar usuario"
    echo "6. Listar usuarios administrados"
    echo "7. Configurar permisos"
    echo "8. Mostrar permisos"
    echo "9. Consultar historial"
    echo "10. Salir"
    echo "=========================================="

    read -rp "Seleccione una opcion: " opcion

    case "$opcion" in
        1) crear_usuario ;;
        2) asignar_grupos ;;
        3) quitar_rol ;;
        4) eliminar_usuario ;;
        5) consultar_usuario ;;
        6) listar_usuarios ;;
        7) configurar_permisos ;;
        8) mostrar_permisos ;;
        9) mostrar_historial ;;
        10)
            echo "Cerrando sistema."
            break
            ;;
        *)
            echo "[ERROR] Opcion no valida."
            ;;
    esac
done
