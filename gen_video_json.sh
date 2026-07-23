#!/usr/bin/env bash
#
# gerar_videos.sh
#
# Gera em paralelo os vídeos com base nas definições de um arquivo JSON,
# chamando snapgen_create_video.py uma vez por cena.
#
# Uso:
#   ./gerar_videos.sh <caminho_para_o_arquivo.json>
#
# Requisitos:
#   - jq instalado no sistema (para fazer o parsing do JSON)
#   - python3 disponível no PATH
#   - snapgen_create_video.py e o pacote "snapgen" acessíveis (ajuste SNAPGEN_DIR abaixo)

set -uo pipefail

# Verifica se o arquivo JSON foi passado como parâmetro
if [ "$#" -ne 1 ]; then
    echo "Uso: $0 <arquivo.json>" >&2
    exit 1
fi

JSON_FILE="$1"

if [ ! -f "$JSON_FILE" ]; then
    echo "Erro: Arquivo JSON '$JSON_FILE' não encontrado." >&2
    exit 1
fi

# ── Configuração ─────────────────────────────────────────────────────────────

# Diretório raiz do projeto snapgen-cli (ajuste se necessário)
SNAPGEN_DIR="${SNAPGEN_DIR:-$HOME/ai/snapgen-api}"

# Script python que efetivamente chama a API
PY_SCRIPT="$SNAPGEN_DIR/snapgen_create_video.py"

# Pastas de saída baseadas no padrão do projeto
VIDEOS_DIR="$SNAPGEN_DIR/generated/videos"
LOGS_DIR="$SNAPGEN_DIR/generated/logs"

# Lendo configurações padrão (defaults) do JSON (com fallback caso não existam)
RESOLUTION=$(jq -r '.defaults.resolution // "720p"' "$JSON_FILE")
ASPECT_RATIO=$(jq -r '.defaults.aspect_ratio // "landscape"' "$JSON_FILE")

mkdir -p "$VIDEOS_DIR" "$LOGS_DIR"

if [ ! -f "$PY_SCRIPT" ]; then
    echo "Erro: não encontrei $PY_SCRIPT. Ajuste a variável SNAPGEN_DIR no topo do script." >&2
    exit 1
fi

# ── Função auxiliar: roda uma geração e loga o resultado ────────────────────

run_job() {
    local scene_id="$1"
    local duration="$2"
    local prompt="$3"
    shift 3
    local files=("$@")   # arquivos de referência (--file)

    local output_name="cena_${scene_id}_video.mp4"
    local log_file="$LOGS_DIR/cena_${scene_id}.log"

    echo "[${scene_id}] iniciando geração (duração ${duration}s)..."

    local file_args=()
    for f in "${files[@]}"; do
        file_args+=(--file "$f")
    done

    # Retry simples: a API do snapgen é intermitente, tenta 1x e refaz 1x em caso de erro.
    local attempt=1
    local max_attempts=2
    local success=0

    while [ "$attempt" -le "$max_attempts" ]; do
        if python3 "$PY_SCRIPT" \
            --prompt "$prompt" \
            --resolution "$RESOLUTION" \
            --aspect-ratio "$ASPECT_RATIO" \
            --duration "$duration" \
            "${file_args[@]}" \
            --output "$VIDEOS_DIR/$output_name" \
            > "$log_file" 2>&1
        then
            success=1
            break
        else
            echo "[${scene_id}] tentativa ${attempt} falhou, ver $log_file"
            attempt=$((attempt + 1))
        fi
    done

    if [ "$success" -eq 1 ]; then
        echo "[${scene_id}] ✅ concluído -> $VIDEOS_DIR/$output_name"
    else
        echo "[${scene_id}] ❌ falhou após ${max_attempts} tentativas. Ver $log_file" >&2
    fi
}

# ── Disparo em paralelo ──────────────────────────────────────────────────────

echo "Gerando vídeos em paralelo baseados em $JSON_FILE..."
echo "Logs em: $LOGS_DIR"
echo ""

# Array para guardar os PIDs dos processos em background
declare -a PIDS

# Determina quantos vídeos existem no JSON
NUM_VIDEOS=$(jq '.videos | length' "$JSON_FILE")

for (( i=0; i<$NUM_VIDEOS; i++ )); do
    SCENE_ID=$(jq -r ".videos[$i].id" "$JSON_FILE")
    DURATION=$(jq -r ".videos[$i].duration" "$JSON_FILE")
    PROMPT=$(jq -r ".videos[$i].prompt" "$JSON_FILE")
    
    # Extrai o array de referências usando um loop compatível com o Bash do macOS
    REFS=()
    while IFS= read -r ref; do
        if [ -n "$ref" ]; then
            REFS+=("$ref")
        fi
    done < <(jq -r ".videos[$i].references[]" "$JSON_FILE")
    
    # Constrói o caminho completo para cada referência
    LOCAL_REFS=()
    for ref in "${REFS[@]}"; do
        LOCAL_REFS+=("$SNAPGEN_DIR/generated/images/$ref")
    done

    # Inicia o job em segundo plano e salva o PID
    run_job "$SCENE_ID" "$DURATION" "$PROMPT" "${LOCAL_REFS[@]}" &
    PIDS+=($!)
done

# ── Espera todos terminarem e reporta status final ──────────────────────────

exit_status=0

# Faz o wait dinâmico em todos os processos disparados
for pid in "${PIDS[@]}"; do
    wait "$pid" || exit_status=1
done

echo ""
if [ "$exit_status" -eq 0 ]; then
    echo "Tudo concluído com sucesso."
else
    echo "Uma ou mais gerações falharam. Confira os logs em $LOGS_DIR." >&2
fi

exit $exit_status