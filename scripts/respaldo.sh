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
