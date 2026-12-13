#!/bin/bash

set -u

AGORA="$(date +"%Y%m%dT%H%M%S")"
URL="https://pgm.mobie.pt/integration/nap/evActualStatus"
LATEST="LATEST_dynamic.xml"
PREVIOUS="PREVIOUS_dynamic.xml"
TMP="${LATEST}.tmp"
MAX_ATTEMPTS=5

echo "Hoje  : $AGORA"

validate_xml() {
    [ -s "$1" ] && python3 -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$1" 2>/dev/null
}

rm -f "$PREVIOUS"
[ -f "$LATEST" ] && mv -f "$LATEST" "$PREVIOUS"

for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do
    echo "A descarregar $LATEST (tentativa $attempt/$MAX_ATTEMPTS)..."
    rm -f "$TMP"

    wget --tries=1 --timeout=90 --limit-rate=3000k --no-check-certificate -O "$TMP" "$URL"
    rc=$?

    if [ "$rc" -eq 0 ] && validate_xml "$TMP"; then
        mv -f "$TMP" "$LATEST"
        
        rm -f "PREVIOUS_dynamic.json"
        [ -f "LATEST_dynamic.json" ] && mv -f "LATEST_dynamic.json" "PREVIOUS_dynamic.json"
        
        echo "OK: $LATEST atualizado."
        exit 0
    fi

    echo "Detalhe da tentativa $attempt: wget saiu com código $rc."

    rm -f "$TMP"

    if [ "$attempt" -lt "$MAX_ATTEMPTS" ]; then
        echo "Falha no download (ex.: erro 500) ou XML inválido. Nova tentativa em 30 segundos..."
        sleep 30
    fi
done

echo "AVISO: Falharam as $MAX_ATTEMPTS tentativas de $LATEST."
if [ -f "$PREVIOUS" ]; then
    cp -f "$PREVIOUS" "$LATEST"
    echo "Mantido o ficheiro anterior em $LATEST para o script principal continuar."
fi

exit 0
