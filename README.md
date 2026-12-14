# COM10 - Administración de Sistemas Operativos (2026-III)
## Proyecto Integrador · Entrega 3: Manual de Administración y Seguridad (`com10-g01`)

Este repositorio contiene el manual de administración, los scripts de automatización y las evidencias verificables del servidor **com10-g01** (Ubuntu Server 24.04 LTS), desarrollado para la asignatura COM10 de la **Institución Universitaria de Barranquilla (IUB)**.

### Integrantes del Grupo
- **Clavijo Martin Elias** (`@M4rt1nG24`)
- **Aragón Dilia** (`@dilia-aragon`)
- **Rey Cristo** (`@cristo-rey`)

### Enlaces del Proyecto
- **Manual publicado (GitHub Pages):** https://M4rt1nG24.github.io/com10-g01/
- **Repositorio de código y evidencias:** https://github.com/M4rt1nG24/com10-g01

### Estructura del Repositorio
- `index.md`: Manual completo de administración y seguridad publicado en GitHub Pages.
- `scripts/auditoria.sh`: Script de auditoría preventiva de permisos, SUID/SGID, usuarios huérfanos y cuentas UID 0.
- `scripts/supervision.sh`: Rutina de monitoreo de recursos, almacenamiento y servicios críticos.
- `scripts/respaldo.sh`: Script de copia de seguridad con preservación de ACL (`--acls`) y política de retención de 4 copias.
- `evidencias/E1.txt` a `E8.txt`: Salidas de consola verificadas con encabezado `whoami; hostname; TZ=America/Bogota date`.
