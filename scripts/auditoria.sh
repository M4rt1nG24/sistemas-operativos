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
