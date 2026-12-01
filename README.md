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

Integrante responsable del módulo: [anyosa calderon jose]
