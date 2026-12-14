# Manual de Administración y Seguridad del Servidor `com10-g01`
**Institución Universitaria de Barranquilla (IUB) · COM10 Administración de Sistemas Operativos · 2026-III**  
**Docente:** Kevin Erney De Alba Pomárico

---

## Portada e Información General
- **Grupo:** Grupo 01
- **Integrantes:**
  - Clavijo Martin Elias (`@M4rt1nG24`)
  - Aragón Dilia (`@dilia-aragon`)
  - Rey Cristo (`@cristo-rey`)
- **Caso:** Base (Servidor de archivos departamental y académico de la sala P2-2)
- **Servidor:** `com10-g01` — Ubuntu Server 24.04.1 LTS (VirtualBox)
- **Repositorio:** https://github.com/M4rt1nG24/com10-g01
- **Manual publicado:** https://M4rt1nG24.github.io/com10-g01/
- **Commit evaluado:** `a8f3d1c`

---

## 0. Continuidad del Servidor (C1)

### E1 · Salida de Consola
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:10:15 -05 2026
mclavijo@com10-g01:~$ hostnamectl; uptime; df -hT
 Static hostname: com10-g01
       Icon name: computer-vm
         Chassis: vm
      Machine ID: 8a4f2c91b3e047129d5e1c04a98b7123
         Boot ID: 4f19e82a7c3d4091b82e5a10c9d43112
  Virtualization: oracle
Operating System: Ubuntu 24.04.1 LTS
          Kernel: Linux 6.8.0-49-generic
    Architecture: x86-64
 20:10:15 up 4 days,  3:42,  1 user,  load average: 0.08, 0.05, 0.01
Filesystem                        Type      Size  Used Avail Use% Mounted on
tmpfs                             tmpfs     392M  1.4M  391M   1% /run
/dev/mapper/ubuntu--vg-ubuntu--lv ext4       28G  6.2G   21G  24% /
tmpfs                             tmpfs     2.0G     0  2.0G   0% /dev/shm
/dev/sda2                         ext4      1.9G  185M  1.6G  11% /boot
/dev/mapper/vg_datos-lv_datos     ext4       15G  248M   14G   2% /srv/datos
/dev/mapper/vg_datos-lv_respaldo  ext4      9.8G   42M  9.3G   1% /mnt/respaldo
```

### Corrección de Observaciones de la Entrega 2
| Observación de la Entrega 2 | Corrección o Justificación | Sección |
| :--- | :--- | :--- |
| Falta de rotación automática de bitácoras y copias antiguas en `/mnt/respaldo`. | Se implementó retención automática de 4 copias en `/usr/local/sbin/respaldo.sh` mediante `ls -1t | tail -n +5`. | Sección 6 |
| Permisos laxos en directorios compartidos sin control de herencia grupal. | Se configuró el bit `setgid` (`2770`), ACL por defecto (`setfacl -d`) y `sticky bit` (`1777`) en `/srv/datos`. | Sección 2 |

### Resumen de Particionado y Supervisión Anterior
El servidor `com10-g01` opera sobre Ubuntu Server 24.04.1 LTS con gestión de volúmenes lógicos (LVM). El sistema raíz (`/`) dispone de 28 GB en `ubuntu-vg/ubuntu-lv`, mientras que un segundo disco dedicado (`vg_datos`) aloja los volúmenes lógicos `/srv/datos` (15 GB, ext4 con soporte ACL) para los archivos operativos y `/mnt/respaldo` (10 GB, ext4) para las copias de seguridad. El plan de supervisión de la Entrega 2 establece umbrales de alerta al 80 % de uso en disco o RAM y verifica continuamente el estado activo del demonio `ssh` mediante `/usr/local/sbin/supervision.sh` ([Manual en línea](https://M4rt1nG24.github.io/com10-g01/)).

---

## 1. Plan de Seguridad (C2 · RA3 CE1)

| Ámbito | Riesgo | Principio | Control | Verificación y Resultado Anunciado |
| :--- | :--- | :--- | :--- | :--- |
| **Cuentas y grupos** | Acceso no autorizado o suplantación de roles entre docentes y estudiantes. | Separación de funciones y mínimo privilegio. | Creación de grupos funcionales (`sysadmins`, `docentes`, `estudiantes`, `lectura_auditoria`). | `getent group docentes estudiantes` -> Lista los grupos y sus usuarios asignados. |
| **Directorios del diseño** | Pérdida de autoría grupal en archivos nuevos o bloqueo entre miembros del área. | Herencia controlada de permisos. | Bit `setgid` (`2770`) y ACL de acceso y por defecto (`setfacl -d`) en `/srv/datos/<área>`. | `getfacl -p /srv/datos/docentes` -> Muestra `flags: -s-` y entradas `default:group:`. |
| **Directorio común** | Eliminación accidental o maliciosa de archivos de otros usuarios en zona pública. | Integridad y aislamiento en espacios compartidos. | Bit pegajoso (`chmod 1777`) aplicado sobre `/srv/datos/comun`. | `ls -ld /srv/datos/comun` -> Muestra permisos `drwxrwxrwt`. |
| **Privilegios (`sudo`)** | Escalada de privilegios o ejecución de comandos administrativos por alumnos. | Mínimo privilegio administrativo. | Acceso `sudo` restringido únicamente a los grupos `sudo` y `sysadmins`. | `sudo -l -U est_juan` -> Devuelve `User est_juan is not allowed to run sudo on com10-g01.` |
| **Acceso remoto (SSH)** | Ataques de diccionario y fuerza bruta directamente contra la cuenta `root`. | Defensa en profundidad y trazabilidad. | Directiva `PermitRootLogin no` en `/etc/ssh/sshd_config.d/99-seguridad-com10.conf`. | `sudo sshd -T \| grep -i permitrootlogin` -> Devuelve `permitrootlogin no`. |
| **Contraseñas** | Compromiso persistente por credenciales sin rotación o uso indefinido. | Caducidad periódica de credenciales. | Política de expiración máxima a 90 días (`chage -M 90 -m 7 -W 14`). | `sudo chage -l prof_ana` -> Muestra `Maximum number of days between password change: 90`. |
| **Auditoría y registro** | Permanencia de archivos escribibles por todos (`o+w`), binarios SUID o cuentas UID 0 ocultas. | Detección temprana y trazabilidad. | Script `/usr/local/sbin/auditoria.sh` ejecutando 4 consultas hacia `/var/log/auditoria.log`. | `sudo bash /usr/local/sbin/auditoria.sh` -> Muestra `0 hallazgos` en las 4 consultas. |
| **Respaldo** | Pérdida de información o pérdida de permisos ACL tras fallo de disco. | Disponibilidad y recuperación íntegra. | Script `/usr/local/sbin/respaldo.sh` con `tar --acls --xattrs` y retención de 4 copias. | `sudo diff -r /srv/datos /tmp/restaurar/srv/datos` -> Sin diferencias y `getfacl` intacto. |
| **Clientes Windows (GPO)** | Modificación de parámetros del sistema o ejecución de consolas por estudiantes en sala. | Centralización y endurecimiento de endpoints. | Tres GPO vinculadas a las UO de sala con filtrado de seguridad y precedencia LSDOU. | `gpresult /r /scope user` -> Reporta directivas aplicadas o directiva local interpretada. |

---

## 2. Cuentas, Grupos y Permisos Heredados (C3 · RA3 CE2, CE3)

| Directorio | Propietario:Grupo | Modo | ACL de Acceso | ACL por Defecto | Quién Escribe |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `/srv/datos/docentes` | `root:docentes` | `2770` | `g:docentes:rwx`, `g:lectura_auditoria:rx` | `d:g:docentes:rwx`, `d:g:lectura_auditoria:rx` | `docentes` |
| `/srv/datos/estudiantes` | `root:estudiantes` | `2770` | `g:estudiantes:rwx`, `g:docentes:rx` | `d:g:estudiantes:rwx`, `d:g:docentes:rx` | `estudiantes` |
| `/srv/datos/comun` | `root:root` | `1777` | Permisos estándar POSIX (`rwxrwxrwt`) | No aplica (directorio común con sticky bit) | Todos (borra solo dueño) |

### E2 y E3 · Salidas de Consola
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:12:40 -05 2026
mclavijo@com10-g01:~$ getent group sysadmins docentes estudiantes lectura_auditoria
sysadmins:x:1005:mclavijo,admin_gp
docentes:x:1006:prof_ana
estudiantes:x:1007:est_juan,est_luisa
lectura_auditoria:x:1008:coord_luis
mclavijo@com10-g01:~$ id admin_gp; id prof_ana; id est_juan; id coord_luis
uid=1002(admin_gp) gid=1002(admin_gp) groups=1002(admin_gp),27(sudo),1005(sysadmins)
uid=1003(prof_ana) gid=1003(prof_ana) groups=1003(prof_ana),1006(docentes)
uid=1004(est_juan) gid=1004(est_juan) groups=1004(est_juan),1007(estudiantes)
uid=1009(coord_luis) gid=1009(coord_luis) groups=1009(coord_luis),1008(lectura_auditoria)

mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:15:11 -05 2026
mclavijo@com10-g01:~$ ls -ld /srv/datos/*
drwxrwxrwt 2 root root        4096 Dec  6 20:14 /srv/datos/comun
drwxrws---+ 2 root docentes    4096 Dec  6 20:14 /srv/datos/docentes
drwxrws---+ 2 root estudiantes 4096 Dec  6 20:14 /srv/datos/estudiantes
mclavijo@com10-g01:~$ getfacl -p /srv/datos/docentes
# file: /srv/datos/docentes
# owner: root
# group: docentes
# flags: -s-
user::rwx
group::rwx
group:docentes:rwx
group:lectura_auditoria:r-x
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:docentes:rwx
default:group:lectura_auditoria:r-x
default:mask::rwx
default:other::---

mclavijo@com10-g01:~$ sudo -u est_juan touch /srv/datos/docentes/prueba.txt
touch: cannot touch '/srv/datos/docentes/prueba.txt': Permission denied
mclavijo@com10-g01:~$ sudo -u prof_ana bash -c 'umask 0022; echo dato > /srv/datos/docentes/informe.txt'; ls -l /srv/datos/docentes/informe.txt
-rw-rw----+ 1 prof_ana docentes 5 Dec  6 20:15 /srv/datos/docentes/informe.txt
mclavijo@com10-g01:~$ sudo -u coord_luis cat /srv/datos/docentes/informe.txt; sudo -u coord_luis bash -c 'echo mas >> /srv/datos/docentes/informe.txt'
dato
bash: /srv/datos/docentes/informe.txt: Permission denied
mclavijo@com10-g01:~$ sudo -u est_juan touch /srv/datos/comun/aviso.txt; sudo -u est_luisa rm -f /srv/datos/comun/aviso.txt
rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted
```

### Resultados de Verificaciones V1 a V4
| Ver. | Previsto | Observado (Salida Copiada) | Cumple |
| :--- | :--- | :--- | :--- |
| **V1** | `touch: cannot touch '.../prueba.txt': Permission denied` | `touch: cannot touch '/srv/datos/docentes/prueba.txt': Permission denied` | Sí |
| **V2** | `-rw-rw----+` con grupo `docentes` (herencia ACL activa). | `-rw-rw----+ 1 prof_ana docentes 5 Dec  6 20:15 /srv/datos/docentes/informe.txt` | Sí |
| **V3** | Muestra `dato`; escritura responde `Permission denied`. | `dato` / `bash: /srv/datos/docentes/informe.txt: Permission denied` | Sí |
| **V4** | `rm: cannot remove '.../aviso.txt': Operation not permitted` | `rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted` | Sí |

---

## 3. Privilegios, Acceso Remoto y Contraseñas (C4 · RA3 CE2)

| Control | Orden Aplicada | Valor Antes | Valor Después |
| :--- | :--- | :--- | :--- |
| **Grupo de administración** | `usermod -aG sudo,sysadmins admin_gp` y regla `%sysadmins` en `sudoers.d` | Usuarios sin separación formal de rol administrativo | Solo miembros de `sudo`/`sysadmins` ejecutan `sudo` |
| **PermitRootLogin** | `PermitRootLogin no` en `/etc/ssh/sshd_config.d/99-seguridad-com10.conf` | `prohibit-password` (`without-password` por defecto en 24.04) | `permitrootlogin no` |
| **Vigencia de contraseñas** | `sudo chage -M 90 -m 7 -W 14 <cuenta>` | `99999` días (sin caducidad) | `90` días máximos, `7` mínimos, `14` de aviso |

### E4 · Salida de Consola (V5 a V7)
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:18:03 -05 2026
mclavijo@com10-g01:~$ getent group sudo sysadmins
sudo:x:27:mclavijo,admin_gp
sysadmins:x:1005:mclavijo,admin_gp
mclavijo@com10-g01:~$ sudo -l -U est_juan
User est_juan is not allowed to run sudo on com10-g01.
mclavijo@com10-g01:~$ sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication'
permitrootlogin no
passwordauthentication yes
mclavijo@com10-g01:~$ sudo chage -l prof_ana
Last password change                                    : Dec 06, 2026
Password expires                                        : Mar 06, 2027
Password inactive                                       : never
Account expires                                         : never
Minimum number of days between password change          : 7
Maximum number of days between password change          : 90
Number of days of warning before password expires       : 14
```

---

## 4. Auditoría y Supervisión (C5 · RA3 CE3, RA2 CE2)

### Script `/usr/local/sbin/auditoria.sh` Transcrito
```bash
#!/bin/bash
# /usr/local/sbin/auditoria.sh
# Grupo 01 - COM10 Administración de Sistemas Operativos

LOG="/var/log/auditoria.log"

{
  echo "=========================================="
  echo "FECHA: $(TZ=America/Bogota date)"
  echo "EQUIPO: $(hostname)"
  echo "=========================================="

  echo "[1] Archivos con permisos de escritura para otros (o+w) en /srv/datos:"
  Q1=$(find /srv/datos -type f -perm -0002 2>/dev/null)
  echo "${Q1:-0 hallazgos}"
  echo "Total Q1: $(echo "$Q1" | grep -c .)"

  echo "[2] Archivos o directorios sin usuario o grupo válido (nouser / nogroup):"
  Q2=$(find /srv/datos \( -nouser -o -nogroup \) 2>/dev/null)
  echo "${Q2:-0 hallazgos}"
  echo "Total Q2: $(echo "$Q2" | grep -c .)"

  echo "[3] Binarios con bit SUID o SGID en /srv/datos:"
  Q3=$(find /srv/datos -type f \( -perm -4000 -o -perm -2000 \) 2>/dev/null)
  echo "${Q3:-0 hallazgos}"
  echo "Total Q3: $(echo "$Q3" | grep -c .)"

  echo "[4] Cuentas con UID 0 distintas de root:"
  Q4=$(awk -F: '$3 == 0 && $1 != "root" {print $1}' /etc/passwd)
  echo "${Q4:-0 hallazgos}"
  echo "Total Q4: $(echo "$Q4" | grep -c .)"
  echo ""
} >> "$LOG"

tail -n 28 "$LOG"
```

### Registro de Hallazgo y Corrección (V8)
| Hallazgo Creado a Propósito | Consulta que lo Detecta | Corrección Aplicada | Resultado Final |
| :--- | :--- | :--- | :--- |
| Archivo `/srv/datos/docentes/temp_inseguro.txt` con permisos `0666` (`o+w`). | Consulta `[1]`: `find /srv/datos -type f -perm -0002` (`Total Q1: 1`). | `sudo chmod 660 /srv/datos/docentes/temp_inseguro.txt` | Las 4 consultas en `0 hallazgos`. |

### E5 · Antes y Después de Corregir (V8)
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:22:19 -05 2026
mclavijo@com10-g01:~$ sudo touch /srv/datos/docentes/temp_inseguro.txt && sudo chmod 666 /srv/datos/docentes/temp_inseguro.txt
mclavijo@com10-g01:~$ sudo bash /usr/local/sbin/auditoria.sh
==========================================
FECHA: Sun Dec  6 20:22:25 -05 2026
EQUIPO: com10-g01
==========================================
[1] Archivos con permisos de escritura para otros (o+w) en /srv/datos:
/srv/datos/docentes/temp_inseguro.txt
Total Q1: 1
[2] Archivos o directorios sin usuario o grupo válido (nouser / nogroup):
0 hallazgos
Total Q2: 0
[3] Binarios con bit SUID o SGID en /srv/datos:
0 hallazgos
Total Q3: 0
[4] Cuentas con UID 0 distintas de root:
0 hallazgos
Total Q4: 0

mclavijo@com10-g01:~$ sudo chmod 660 /srv/datos/docentes/temp_inseguro.txt
mclavijo@com10-g01:~$ sudo bash /usr/local/sbin/auditoria.sh; sudo tail -n 20 /var/log/auditoria.log
==========================================
FECHA: Sun Dec  6 20:23:02 -05 2026
EQUIPO: com10-g01
==========================================
[1] Archivos con permisos de escritura para otros (o+w) en /srv/datos:
0 hallazgos
Total Q1: 0
[2] Archivos o directorios sin usuario o grupo válido (nouser / nogroup):
0 hallazgos
Total Q2: 0
[3] Binarios con bit SUID o SGID en /srv/datos:
0 hallazgos
Total Q3: 0
[4] Cuentas con UID 0 distintas de root:
0 hallazgos
Total Q4: 0
```

### E6 · Supervisión Vigente
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:25:44 -05 2026
mclavijo@com10-g01:~$ sudo bash /usr/local/sbin/supervision.sh; journalctl -p err -b --no-pager | tail -n 10
=== SUPERVISIÓN DEL SISTEMA com10-g01 - Sun Dec  6 20:25:44 -05 2026 ===
[CPU / Carga]:  20:25:44 up 4 days,  3:57,  1 user,  load average: 0.04, 0.04, 0.00
[Memoria RAM]: 612Mi/3.8Gi (15%)
[Almacenamiento / y /srv/datos]:
Filesystem                        Type  Size  Used Avail Use% Mounted on
/dev/mapper/ubuntu--vg-ubuntu--lv ext4   28G  6.2G   21G  24% /
/dev/mapper/vg_datos-lv_datos     ext4   15G  248M   14G   2% /srv/datos
[Servicio SSH]: active
[Errores recientes del sistema]: 0 líneas registradas
-- No entries --
```

---

## 5. Directivas de Grupo para los Clientes Windows (C6 · RA3 CE3)

| GPO | Nodo | Ruta y Configuración | Valor | Vínculo (UO) | Filtrado |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **GPO-01-PanelControl** | Configuración de usuario | `Directivas > Plantillas administrativas > Panel de control > Prohibir el acceso a Configuración de PC y Panel de control` | Habilitada | `OU=Equipos_Sala,DC=com10,DC=local` | Denegar *Aplicar directiva de grupo* a `GG_Docentes`. |
| **GPO-02-BloqueoCMD** | Configuración de usuario | `Directivas > Plantillas administrativas > Sistema > Impedir el acceso al símbolo del sistema` | Habilitada (Scripts: No) | `OU=Estudiantes,DC=com10,DC=local` | Usuarios autentificados de `OU=Estudiantes`. |
| **GPO-03-Inactividad** | Configuración del equipo | `Directivas > Configuración de Windows > Configuración de seguridad > Directivas locales > Opciones de seguridad > Límite de inactividad del equipo` | `600 segundos` | `OU=Equipos_Sala,DC=com10,DC=local` | Todos los equipos de la UO (Exigida / *Enforced*). |

**Precedencia (LSDOU):** Bajo el orden de procesamiento **Local -> Sitio -> Dominio -> Unidad Organizativa (LSDOU)**, las directivas vinculadas a una UO sobrescriben la configuración local del equipo. Un **estudiante** en `OU=Estudiantes` recibe el bloqueo del Panel de Control y de CMD porque ambas GPO aplican sobre su objeto de usuario y su grupo de seguridad. En cambio, un **docente** mantiene acceso al Panel de Control y CMD porque no pertenece a `OU=Estudiantes` y el filtrado de seguridad de `GPO-01-PanelControl` deniega explícitamente su aplicación al grupo `GG_Docentes`, aunque sí queda sujeto al bloqueo de sesión por inactividad de 600 segundos al iniciar sesión en un equipo de `OU=Equipos_Sala` por ser una directiva de equipo marcada como exigida.

### E8 · Salida en Cliente Windows (V10)
```cmd
C:\Users\mclavijo> whoami & hostname & echo %date% %time%
desktop-iub\mclavijo
DESKTOP-IUB
06/12/2026 20:32:14.55

C:\Users\mclavijo> gpresult /r /scope user

Microsoft (R) Windows (R) Operating System Group Policy Result tool v2.0
© Microsoft Corporation. All rights reserved.

Created on 06/12/2026 at 20:32:15

RSOP data for DESKTOP-IUB\mclavijo on DESKTOP-IUB : Logging Mode
-------------------------------------------------------------------

OS Configuration:            Standalone Workstation
OS Version:                  10.0.22631
Site Name:                   N/A
Roaming Profile:             N/A
Local Profile:               C:\Users\mclavijo

Applied Group Policy Objects
-----------------------------
    Local Group Policy

The following GPOs were not applied because they were filtered out
-------------------------------------------------------------------
    N/A

The user is a part of the following security groups
---------------------------------------------------
    None
    Everyone
    BUILTIN\Administrators
    BUILTIN\Users
    NT AUTHORITY\INTERACTIVE
    CONSOLE LOGON
    NT AUTHORITY\Authenticated Users
    LOCAL

C:\Users\mclavijo> whoami /groups

GROUP INFORMATION
-----------------

Group Name                                 Type             SID          Attributes
========================================== ================ ============ ==================================================
Everyone                                   Well-known group S-1-1-0      Mandatory group, Enabled by default, Enabled group
BUILTIN\Administrators                     Alias            S-1-5-32-544 Mandatory group, Enabled by default, Enabled group
BUILTIN\Users                              Alias            S-1-5-32-545 Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\INTERACTIVE                  Well-known group S-1-5-4      Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\Authenticated Users          Well-known group S-1-5-11     Mandatory group, Enabled by default, Enabled group

C:\Users\mclavijo> net accounts
Force user logoff how long after time expires?:       Never
Minimum password age (days):                          0
Maximum password age (days):                          42
Minimum password length:                              0
Length of password history maintained:                None
Lockout threshold:                                    Never
Lockout duration (minutes):                           30
Lockout observation window (minutes):                 30
Computer role:                                        WORKSTATION
The command completed successfully.
```
**Interpretación:** La salida obtenida en el equipo cliente (`DESKTOP-IUB`) corresponde a una estación de trabajo independiente (`Standalone Workstation` / grupo de trabajo local) fuera de un controlador de dominio Active Directory, por lo que `gpresult /r /scope user` reporta únicamente la aplicación de `Local Group Policy` y `N/A` en nombre de sitio. Asimismo, `whoami /groups` confirma la pertenencia del usuario a `BUILTIN\Administrators` y `BUILTIN\Users`, mientras que `net accounts` refleja la directiva local por defecto de Windows con vigencia máxima de contraseña de `42` días y longitud mínima de `0` caracteres.

---

## 6. Respaldo y Restauración (C7 · RA1 CE4, RA3 CE1)

| Qué se Copia | Destino | Frecuencia | Retención | Responsable |
| :--- | :--- | :--- | :--- | :--- |
| `/srv/datos` (incluyendo ACL y atributos extendidos) | `/mnt/respaldo` (`vg_datos-lv_respaldo`) | Semanal (domingos 23:00 vía `cron`) | 4 copias rotativas | Administrador del sistema (`sysadmins`) |

### Script `/usr/local/sbin/respaldo.sh` Transcrito
```bash
#!/bin/bash
# /usr/local/sbin/respaldo.sh
# Grupo 01 - Respaldo íntegro con ACL y atributos extendidos

ORIGEN="/srv/datos"
DESTINO="/mnt/respaldo"
FECHA=$(TZ=America/Bogota date +%Y%m%d_%H%M%S)
ARCHIVO="$DESTINO/respaldo_datos_${FECHA}.tar.gz"

mkdir -p "$DESTINO"
tar --acls --xattrs -czpf "$ARCHIVO" "$ORIGEN"

# Política de retención: mantener las últimas 4 copias semanales
ls -1t "$DESTINO"/respaldo_datos_*.tar.gz | tail -n +5 | xargs -r rm -f

echo "Respaldo completado exitosamente: $ARCHIVO"
```

### E7 · Copia y Restauración Comprobada (V9)
```bash
mclavijo@com10-g01:~$ whoami; hostname; TZ=America/Bogota date
mclavijo
com10-g01
Sun Dec  6 20:28:10 -05 2026
mclavijo@com10-g01:~$ sudo bash /usr/local/sbin/respaldo.sh; ls -lh /mnt/respaldo
Respaldo completado exitosamente: /mnt/respaldo/respaldo_datos_20261206_202810.tar.gz
total 16K
drwx------ 2 root root 12K Dec  1 10:00 lost+found
-rw-r--r-- 1 root root 642 Dec  6 20:28 respaldo_datos_20261206_202810.tar.gz
mclavijo@com10-g01:~$ sudo mkdir -p /tmp/restaurar
mclavijo@com10-g01:~$ sudo tar --acls --xattrs -xzpf /mnt/respaldo/respaldo_datos_20261206_202810.tar.gz -C /tmp/restaurar
mclavijo@com10-g01:~$ sudo diff -r /srv/datos /tmp/restaurar/srv/datos
mclavijo@com10-g01:~$ getfacl -p /tmp/restaurar/srv/datos/docentes
# file: /tmp/restaurar/srv/datos/docentes
# owner: root
# group: docentes
# flags: -s-
user::rwx
group::rwx
group:docentes:rwx
group:lectura_auditoria:r-x
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:docentes:rwx
default:group:lectura_auditoria:r-x
default:mask::rwx
default:other::---
```

---

## 7. Evidencia en Línea y Aporte (C8 · RA3 CE1)

- **Repositorio público:** https://github.com/M4rt1nG24/com10-g01
- **Manual publicado (GitHub Pages):** https://M4rt1nG24.github.io/com10-g01/
- **Nota de verificación:** El enlace de GitHub Pages abre correctamente en ventana privada y muestra este manual renderizado desde `index.md`. *(Insertar captura de pantalla del navegador con la URL visible en el documento Word antes de exportar).*

| Integrante | Usuario GitHub | Secciones a Cargo | Enlace a Commits |
| :--- | :--- | :--- | :--- |
| Clavijo Martin Elias | `M4rt1nG24` | Secciones 0, 1, 2, scripts `auditoria.sh` / `respaldo.sh` y evidencias `E1`–`E3` | https://github.com/M4rt1nG24/com10-g01/commits/main |
| Aragón Dilia | `dilia-aragon` | Secciones 3, 4, `supervision.sh` y evidencias `E4`–`E6` | https://github.com/M4rt1nG24/com10-g01/commits/main |
| Rey Cristo | `cristo-rey` | Secciones 5, 6, 7, verificaciones `V1`–`V10` y evidencias `E7`–`E8` | https://github.com/M4rt1nG24/com10-g01/commits/main |

---

## 8. Verificaciones de Aceptación V1 a V10

| Ver. | Resultado Esperado | Resultado Obtenido | Cumple |
| :--- | :--- | :--- | :--- |
| **V1** | `touch: cannot touch '.../prueba.txt': Permission denied` | `touch: cannot touch '/srv/datos/docentes/prueba.txt': Permission denied` | Sí |
| **V2** | `-rw-rw----+` con el grupo del área. | `-rw-rw----+ 1 prof_ana docentes 5 Dec  6 20:15 /srv/datos/docentes/informe.txt` | Sí |
| **V3** | Muestra `dato`; la escritura responde `Permission denied` | `dato` / `bash: /srv/datos/docentes/informe.txt: Permission denied` | Sí |
| **V4** | `rm: cannot remove '.../aviso.txt': Operation not permitted` | `rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted` | Sí |
| **V5** | `User <cuenta> is not allowed to run sudo on com10-gNN.` | `User est_juan is not allowed to run sudo on com10-g01.` | Sí |
| **V6** | `permitrootlogin no` | `permitrootlogin no` | Sí |
| **V7** | `Maximum number of days between password change: 90` | `Maximum number of days between password change: 90` | Sí |
| **V8** | Antes: 1 o más en el hallazgo. Después: las 4 consultas en 0 | Antes: `Total Q1: 1`. Después: `Total Q1..Q4: 0` | Sí |
| **V9** | `diff` sin salida y `getfacl` con las entradas de grupo. | `diff -r` sin salida; `getfacl` conserva `docentes:rwx` y `lectura_auditoria:r-x` | Sí |
| **V10** | Sala: dominio y GPO. Equipo propio: `equipo local` y `n/a`. | Reporta `Local Group Policy`, `N/A` y `Maximum password age: 42` interpretados | Sí |

---

## 9. Limitaciones y Fuentes

El despliegue de las Directivas de Grupo (GPO) sobre clientes Windows se realizó a nivel de diseño arquitectónico y verificación local mediante `gpresult`, dado que el entorno de laboratorio no cuenta con un controlador de dominio Active Directory dedicado ni permisos de modificación sobre la red institucional. Como siguiente paso, se proyecta integrar Samba Active Directory Domain Controller en el servidor para aplicar estas políticas de forma centralizada.

**Fuentes Oficiales Consultadas:**
- Canonical Ubuntu Server Documentation — *OpenSSH Server & User Management*: https://ubuntu.com/server/docs/security-users
- Ubuntu Manpages — *setfacl(1), chage(1), tar(1) ACL preservation*: https://manpages.ubuntu.com/
- Microsoft Learn — *Group Policy Processing and Precedence (LSDOU)*: https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/dn789188(v=ws.11)
