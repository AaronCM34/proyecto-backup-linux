# Módulo: Gestión de usuarios, roles y permisos en Linux

## 1. Descripción

Este módulo permite administrar usuarios y permisos en un entorno Linux mediante un script desarrollado en Bash.

## 2. Objetivo

Automatizar la creación de usuarios, asignación y revocación de roles, consulta de grupos y configuración de permisos sobre directorios.

## 3. Funcionalidades

- Creación de usuarios.
- Asignación de roles: administrador, operador y auditor.
- Revocación de roles.
- Consulta de usuarios y grupos.
- Eliminación controlada de usuarios registrados.
- Configuración de permisos en directorios.
- Registro de operaciones de gestión.

## 4. Tecnologías utilizadas

- Kali Linux.
- Bash.
- useradd y userdel.
- groupadd y usermod.
- chmod y chown.
- getent e id.

## 5. Ejecución

Desde la carpeta principal del proyecto:

```bash
sudo bash usuarios/gestionar_usuarios.sh
```

El script requiere privilegios administrativos para realizar operaciones de gestión de usuarios y permisos.

## 6. Seguridad

Se aplican permisos diferenciados según los roles, validaciones de nombres de usuario y confirmación para operaciones de eliminación.

## 7. Autor

Integrante responsable del módulo: Anyosa Calderón José

# Sistema de Monitoreo y Análisis de Eventos en Linux

## 1. Descripción del proyecto

Este proyecto implementa un sistema de monitoreo y análisis de eventos en Linux mediante Shell Scripting (Bash).

El sistema permite analizar registros del sistema, identificar eventos relevantes y clasificarlos según su nivel de prioridad. También permite detectar indicadores relacionados con errores, fallos de servicios y eventos de autenticación.

El script dispone de un modo de pruebas con registros de ejemplo y un modo de análisis de eventos reales mediante Journalctl.

## 2. Objetivos

### Objetivo general
Desarrollar un sistema automatizado para analizar eventos y registros del sistema Linux, facilitando la identificación de errores y situaciones que requieren atención.

### Objetivos específicos
- Analizar registros del sistema.
- Clasificar eventos según su prioridad.
- Identificar advertencias y errores.
- Detectar indicadores de fallos y autenticación.
- Generar reportes de monitoreo.
- Automatizar el análisis mediante Cron.

## 3. Tecnologías utilizadas

- Kali Linux.
- Bash (Shell Scripting).
- Journalctl.
- JQ.
- Cron.
- Archivos de registro del sistema.

## 4. Estructura del proyecto

text
proyecto-monitoreo-linux/
├── analizar_eventos.sh
├── README.md
└── .gitignore


Durante la ejecución se pueden generar reportes y registros adicionales.

## 5. Requisitos

- Sistema operativo Linux con systemd y Journalctl.
- Bash.
- JQ.
- Permisos para consultar los registros del sistema.
- Cron para la automatización.

Instalar JQ en Kali Linux:

bash
sudo apt update
sudo apt install jq -y


## 6. Instalación

Clonar el repositorio:

bash
git clone URL_DEL_REPOSITORIO


Ingresar al directorio:

bash
cd proyecto-monitoreo-linux


Dar permisos de ejecución:

bash
chmod +x analizar_eventos.sh


Comprobar la instalación de JQ:

bash
jq --version


## 7. Ejecución

### Modo de pruebas

bash
./analizar_eventos.sh


Este modo utiliza registros de prueba para comprobar la clasificación de eventos.

### Modo de monitoreo real

bash
./analizar_eventos.sh --journal


Este modo consulta los registros disponibles mediante Journalctl.

## 8. Clasificación de eventos

El sistema clasifica los eventos según las siguientes categorías:

- CRITICAL: eventos críticos.
- ERROR: errores del sistema.
- WARNING: advertencias.
- INFO: información general.
- FAILED: indicador de fallos.
- AUTH: indicadores relacionados con autenticación.
- OTROS: eventos que no pertenecen a las categorías anteriores.

Los indicadores FAILED y AUTH se contabilizan como indicadores complementarios y no como categorías adicionales de prioridad.

## 9. Automatización con Cron

Abrir el programador de tareas:

bash
crontab -e


Ejemplo de ejecución diaria a las 08:10:

cron
10 8 * * * /bin/bash /RUTA/DEL/PROYECTO/analizar_eventos.sh --journal


Reemplazar la ruta de ejemplo por la ubicación real del script.

Consultar las tareas programadas:

bash
crontab -l


## 10. Verificación

Para comprobar el funcionamiento del sistema:

1. Ejecutar el modo de pruebas.
2. Revisar la clasificación de eventos.
3. Ejecutar el modo Journalctl.
4. Revisar los resultados del análisis.
5. Consultar los reportes generados.

## 11. Seguridad

- Consultar únicamente registros autorizados.
- Proteger los reportes generados.
- Evitar publicar información sensible de los registros.
- Utilizar permisos adecuados.
- Revisar los eventos críticos para facilitar el diagnóstico.

## 12. Pruebas realizadas

Se realizaron pruebas con registros ficticios y registros reales del sistema.

El modo de prueba permitió comprobar la clasificación de eventos, mientras que el modo Journalctl permitió analizar los registros disponibles en el sistema Linux.

Los resultados deben documentarse mediante capturas de pantalla.

## 13. Conclusiones

El proyecto permite automatizar el análisis de eventos en Linux y facilita la identificación de errores, advertencias y posibles problemas operativos.

La utilización de Bash, Journalctl y JQ demuestra cómo pueden integrarse herramientas del sistema para generar información útil para la administración y supervisión.

## 14. Autoría

*Integrante responsable:* [Nombre y apellidos]

*Institución:* [Nombre de la institución]

*Curso:* [Nombre del curso]

*Año:* 2026

## 15. Licencia

Proyecto académico desarrollado con fines educativos.
