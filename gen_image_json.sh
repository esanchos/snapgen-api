#!/bin/bash
# ==============================================================================
# claude_gen_image.sh
#
# Gera imagens usando a API SnapGen a partir de um arquivo JSON.
#
# Uso:
#
#     ./claude_gen_image.sh cenas.json
#
# ==============================================================================

set -euo pipefail

################################################################################
# CONFIGURAÇÃO
################################################################################

SCRIPT_DIR="$HOME/ai/snapgen-api"

PYTHON_SCRIPT="$SCRIPT_DIR/snapgen_create_image.py"

REFS_DIR="$SCRIPT_DIR/generated/images"

OUTPUT_DIR="$SCRIPT_DIR/generated/images"

LOG_DIR="$SCRIPT_DIR/logs"

PYTHON_BIN="python3"

mkdir -p "$OUTPUT_DIR"
mkdir -p "$LOG_DIR"

################################################################################
# VALIDAÇÃO
################################################################################

if [ $# -ne 1 ]; then
    echo
    echo "Uso:"
    echo "    $0 arquivo.json"
    echo
    exit 1
fi

JSON_FILE="$1"

if [ ! -f "$JSON_FILE" ]; then
    echo "Arquivo não encontrado:"
    echo "    $JSON_FILE"
    exit 1
fi

################################################################################
# LÊ CONFIGURAÇÃO DO JSON
################################################################################

ORIENTATION=$(
$PYTHON_BIN - <<EOF
import json
with open("$JSON_FILE") as f:
    d=json.load(f)
print(d.get("orientation","landscape"))
EOF
)

RETRY=$(
$PYTHON_BIN - <<EOF
import json
with open("$JSON_FILE") as f:
    d=json.load(f)
print(d.get("retry",2))
EOF
)

MAX_PARALLEL=$(
$PYTHON_BIN - <<EOF
import json
with open("$JSON_FILE") as f:
    d=json.load(f)
print(d.get("max_parallel",4))
EOF
)

################################################################################
# FUNÇÃO
################################################################################

gerar_cena() {

    local id="$1"
    local output="$2"
    local prompt="$3"
    local refs="$4"

    local log="$LOG_DIR/${id}.log"

    echo "[${id}] iniciando..." | tee "$log"

    local args=()

    IFS='|' read -ra LIST <<< "$refs"

    for ref in "${LIST[@]}"; do
        args+=(--file "$REFS_DIR/$ref")
    done

    tentativa=1

    while [ $tentativa -le "$RETRY" ]; do

        echo "[${id}] tentativa ${tentativa}/${RETRY}" >> "$log"

        if "$PYTHON_BIN" \
            "$PYTHON_SCRIPT" \
            --prompt "$prompt" \
            "${args[@]}" \
            --orientation "$ORIENTATION" \
            --output "$OUTPUT_DIR/$output" \
            >> "$log" 2>&1
        then

            echo "[${id}] ✅ concluída"

            return 0

        fi

        tentativa=$((tentativa+1))

    done

    echo "[${id}] ❌ falhou"

}

################################################################################
# CONTROLE DE PARALELISMO
################################################################################

PIDS=()

esperar_slot() {

    while [ "$(jobs -rp | wc -l)" -ge "$MAX_PARALLEL" ]; do
        sleep 1
    done

}

################################################################################
# LÊ TODAS AS CENAS
################################################################################

while IFS=$'\t' read -r ID OUTPUT PROMPT REFS
do

    esperar_slot

    gerar_cena \
        "$ID" \
        "$OUTPUT" \
        "$PROMPT" \
        "$REFS" &

    PIDS+=($!)

done < <(

$PYTHON_BIN <<EOF
import json

with open("$JSON_FILE","r",encoding="utf8") as f:
    data=json.load(f)

prefix=data.get("output_prefix","cena")

for cena in data["cenas"]:

    output=cena.get(
        "output",
        f"{prefix}_{cena['id']}_frame.jpg"
    )

    refs="|".join(cena["referencias"])

    print(
        cena["id"],
        output,
        cena["prompt"].replace("\t"," "),
        refs,
        sep="\t"
    )
EOF

)

################################################################################
# ESPERA TERMINAR
################################################################################

for pid in "${PIDS[@]}"
do
    wait "$pid"
done

echo
echo "======================================"
echo "Todas as gerações finalizaram."
echo
echo "Logs:"
echo "    $LOG_DIR"
echo
echo "Imagens:"
echo "    $OUTPUT_DIR"
echo "======================================"