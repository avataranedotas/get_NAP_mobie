#!/bin/bash

set -u

AGORA="$(date +"%Y%m%dT%H%M%S")"
URL="https://pgm.mobie.pt/integration/nap/evChargingInfra"
LATEST="LATEST_static.xml"
PREVIOUS="PREVIOUS_static.xml"
TMP="${LATEST}.tmp"
MAX_ATTEMPTS=10

echo "Hoje  : $AGORA"

validate_xml() {
    [ -s "$1" ] && python3 -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$1" 2>/dev/null
}

for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do
    echo "A descarregar $LATEST (tentativa $attempt/$MAX_ATTEMPTS)..."
    rm -f "$TMP"

    wget --tries=1 --timeout=180 --limit-rate=5000k --no-check-certificate -O "$TMP" "$URL"
    rc=$?

    if [ "$rc" -eq 0 ] && validate_xml "$TMP"; then
        if [ -f "$LATEST" ]; then
            rm -f "$PREVIOUS"
            mv -f "$LATEST" "$PREVIOUS"
        fi
        mv -f "$TMP" "$LATEST"

        rm -f "PREVIOUS_static.json"
        [ -f "LATEST_static.json" ] && mv -f "LATEST_static.json" "PREVIOUS_static.json"

        echo "OK: $LATEST atualizado."
        exit 0
    fi

    echo "Detalhe da tentativa $attempt: wget saiu com código $rc."
    rm -f "$TMP"

    if [ "$attempt" -lt "$MAX_ATTEMPTS" ]; then
        echo "Falha no download ou XML inválido. Nova tentativa em 15 segundos..."
        sleep 15
    fi
done

echo "AVISO: Falharam as $MAX_ATTEMPTS tentativas de $LATEST."
if [ -f "$LATEST" ]; then
    echo "Mantido o ficheiro atual em $LATEST para o script principal continuar."
elif [ -f "$PREVIOUS" ]; then
    cp -f "$PREVIOUS" "$LATEST"
    echo "Restaurado $PREVIOUS para $LATEST."
fi

exit 0
