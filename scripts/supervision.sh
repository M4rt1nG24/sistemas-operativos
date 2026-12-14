#!/bin/bash
# /usr/local/sbin/supervision.sh
# Grupo 01 - Rutina de supervisión vigente (Entrega 2)

echo "=== SUPERVISIÓN DEL SISTEMA $(hostname) - $(TZ=America/Bogota date) ==="
echo "[CPU / Carga]: $(uptime)"
echo "[Memoria RAM]: $(free -h | awk '/Mem:/ {print $3 "/" $2 " (" int($3/$2*100) "%)"}')"
echo "[Almacenamiento / y /srv/datos]:"
df -hT / /srv/datos 2>/dev/null || df -hT /
echo "[Servicio SSH]: $(systemctl is-active ssh)"
echo "[Errores recientes del sistema]: $(journalctl -p err -b --no-pager | wc -l) líneas registradas"
