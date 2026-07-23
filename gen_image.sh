#!/bin/bash
# =============================================================================
# claude_gen_image.sh
# Gera em PARALELO as imagens de primeiro frame das cenas 13a, 13b e 13c
# (Ato 2 - "Contrato Vencido"), usando snapgen_create_image.py
#
# Uso:
#   chmod +x claude_gen_image.sh
#   ./claude_gen_image.sh
# =============================================================================

set -u

# --- CONFIGURAÇÃO (ajuste os caminhos conforme sua pasta no Mac) ----------

# Pasta onde está o snapgen_create_image.py
SCRIPT_DIR="$HOME/ai/snapgen-api"
PYTHON_SCRIPT="$SCRIPT_DIR/snapgen_create_image.py"

# Pasta com as imagens de referência já aprovadas
REFS_DIR="$SCRIPT_DIR/generated/images"

# Pasta de saída para os novos frames
OUTPUT_DIR="$SCRIPT_DIR/generated/images"

# Pasta para logs de cada geração
LOG_DIR="$SCRIPT_DIR/logs"
mkdir -p "$LOG_DIR" "$OUTPUT_DIR"

PYTHON_BIN="python3"

# --- PROMPTS DE CADA CENA (rascunho — edite antes de rodar se quiser) -----
# Regra de ouro do projeto: nunca descrever personagem/local do zero,
# sempre referenciar via --file os frames/refs aprovados.

PROMPT_13a="Close-up shot of Hana (27, illustrator, skeptical), her expression shifts from thoughtful melancholy to sudden, sharp realization and surprise. She is in the beautiful, lush glass greenhouse setting. She clutches her chest slightly. Romantic K-drama aesthetic, high detail, dramatic lighting."
PROMPT_13b="Medium wide shot of Hana inside the lush glass greenhouse. She is looking off-camera with a dazed, confused look. In the background, subtly visible through the glass, is a hint of Do-hyun looking melancholic. Romantic K-drama style, natural light filtering through leaves."
PROMPT_13c="Over-the-shoulder shot from Do-hyun's perspective looking at Hana. Hana is frozen, mid-flash, looking slightly distressed. The focus is sharp on Hana, but the background of the greenhouse is slightly blurred (bokeh). Show Do-hyun's silhouette slightly out of focus on the left side. Cinematic K-drama feel."

# --- REFERÊNCIAS POR CENA ---------------------------------------------------

REFS_13a=(
  "$REFS_DIR/ref_hana_presente_16x9.jpg"
  "$REFS_DIR/ref_local_jardim_inverno.jpg"
)

REFS_13b=(
  "$REFS_DIR/ref_dohyun_presente_16x9.jpg"
  "$REFS_DIR/ref_local_jardim_inverno.jpg"
)

REFS_13c=(
  "$REFS_DIR/ref_hana_presente_16x9.jpg"
  "$REFS_DIR/ref_local_jardim_inverno.jpg"
)

# --- FUNÇÃO DE GERAÇÃO (com 1 retry automático em caso de falha) ----------

gerar_cena() {
  local scene_id="$1"
  local prompt="$2"
  local output_name="$3"
  shift 3
  local refs=("$@")

  local log_file="$LOG_DIR/cena_${scene_id}_frame.log"
  local file_args=()
  for ref in "${refs[@]}"; do
    file_args+=(--file "$ref")
  done

  echo "[cena ${scene_id}] iniciando geração..." | tee "$log_file"

  local tentativa=1
  local max_tentativas=2
  local sucesso=0

  while [ "$tentativa" -le "$max_tentativas" ]; do
    echo "[cena ${scene_id}] tentativa ${tentativa}/${max_tentativas}" >> "$log_file"

    if "$PYTHON_BIN" "$PYTHON_SCRIPT" \
        --prompt "$prompt" \
        "${file_args[@]}" \
        --orientation landscape \
        --output "$REFS_DIR/$output_name" \
        >> "$log_file" 2>&1; then
      sucesso=1
      break
    fi

    tentativa=$((tentativa + 1))
  done

  if [ "$sucesso" -eq 1 ]; then
    echo "[cena ${scene_id}] ✅ concluída -> $output_name"
  else
    echo "[cena ${scene_id}] ❌ falhou após ${max_tentativas} tentativas (ver $log_file)"
  fi
}

# --- DISPARO EM PARALELO ---------------------------------------------------

echo "Iniciando geração paralela das cenas 13a, 13b e 13c..."
echo

gerar_cena "13a" "$PROMPT_13a" "cena_13a_frame.jpg" "${REFS_13a[@]}" &
PID_13a=$!

gerar_cena "13b" "$PROMPT_13b" "cena_13b_frame.jpg" "${REFS_13b[@]}" &
PID_13b=$!

gerar_cena "13c" "$PROMPT_13c" "cena_13c_frame.jpg" "${REFS_13c[@]}" &
PID_13c=$!

# Espera todas as gerações terminarem
wait "$PID_13a"
wait "$PID_13b"
wait "$PID_13c"

echo
echo "Todas as gerações foram finalizadas. Confira os logs em: $LOG_DIR"
echo "Imagens (se bem-sucedidas) devem estar em: $OUTPUT_DIR"