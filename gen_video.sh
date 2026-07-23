#!/usr/bin/env bash
#
# gerar_videos_11c_12a_12c.sh
#
# Gera em paralelo os vídeos das cenas 11c, 12a e 12c do projeto
# "Contrato Vencido", chamando snapgen_create_video.py uma vez por cena.
#
# Uso:
#   ./gerar_videos_11c_12a_12c.sh
#
# Requisitos:
#   - python3 disponível no PATH
#   - snapgen_create_video.py e o pacote "snapgen" acessíveis (ajuste SNAPGEN_DIR abaixo)
#   - Frames de referência já gerados em generated/images/

set -uo pipefail

# ── Configuração ─────────────────────────────────────────────────────────────

# Diretório raiz do projeto snapgen-cli (ajuste se necessário)
SNAPGEN_DIR="${SNAPGEN_DIR:-$HOME/ai/snapgen-api}"

# Script python que efetivamente chama a API
PY_SCRIPT="$SNAPGEN_DIR/snapgen_create_video.py"

# Pastas de imagens de referência (frames) e vídeos de saída
IMAGES_DIR="$SNAPGEN_DIR/generated/images"
VIDEOS_DIR="$SNAPGEN_DIR/generated/videos"
LOGS_DIR="$SNAPGEN_DIR/generated/logs"

RESOLUTION="720p"
ASPECT_RATIO="landscape"

mkdir -p "$VIDEOS_DIR" "$LOGS_DIR"

if [ ! -f "$PY_SCRIPT" ]; then
    echo "Erro: não encontrei $PY_SCRIPT. Ajuste a variável SNAPGEN_DIR no topo do script." >&2
    exit 1
fi

# ── Prompts de cada tomada ───────────────────────────────────────────────────

PROMPT_11C='Two-shot reaction cinematic scene inside Hana'"'"'s apartment living room, soft evening lamp light, continuing directly from the previous shot where So-yeon was cut off mid-sentence trying to say "Ano passado, vocês dois já--". Hana (RIGHT of frame) suddenly spins around, holding up a navy blue satin cocktail dress on a hanger, interrupting So-yeon before she can finish, beaming, completely oblivious, wearing a comfy oversized home sweater: "SO-YEON! Olha esse vestido! Fica bom pro jantar de sábado ou fica '"'"'eu desisti de tentar'"'"'?" So-yeon (LEFT of frame), cut off mid-thought, deflates on the couch and trails off in a hushed, almost inaudible aside to herself, not addressed to Hana: "...vocês já se conheciam." Hana, still oblivious, talks over her, continuing brightly: "Falei sério, olha a cor. Combina com meus brincos?" Only one character is the clear speaker at any moment — Hana'"'"'s bright dialogue and So-yeon'"'"'s quiet aside do not alternate back and forth as a normal conversation; So-yeon'"'"'s line is a hushed, private aside that Hana unknowingly talks over, not a reply exchanged between them. Camera: static medium two-shot, quick natural reaction beat. Warm apartment ambience, no soundtrack. Negative prompt: no subtitles, no on-screen text, no music, no soundtrack, no watermark, no distorted hands, no back-and-forth conversational turn-taking between the two characters, no extra characters in frame, no anachronistic objects, no fade in, no fade out, no cross-dissolve, no transition effects.'

PROMPT_12A='Wide cinematic shot of a formal dining table inside the family mansion, elegant chandelier light, fine china. Avó Yeong-ok (CENTER-BACK, head of the table) sits elegantly, wearing formal maroon attire. Hana (LEFT) sits properly, wearing a navy blue satin cocktail dress. Do-hyun (RIGHT) sits close to Hana, wearing a dark formal suit. Dialogue and eye-line direction: Avó looks directly at Hana as she asks: "Hana, você desenha bem, não é?" Hana turns her head and makes direct eye contact with Avó as she answers: "Ilustração, sim, senhora." Avó, still holding eye contact with Hana, continues: "Interessante. Nosso jardim de inverno já inspirou muitos artistas ao longo dos anos." Do-hyun turns his gaze toward Avó, making eye contact with her, as he interjects: "Vovó, vamos falar da sobremesa." Each character'"'"'s eyes are locked onto whoever they are speaking to or listening to at that moment — no one stares into empty space. Camera: alternating close-up coverage cut as a close alternado — the shot intercuts between close-ups on whoever is speaking at that moment (Avó, then Hana, then Avó again, then Do-hyun), following the rhythm of the dialogue as it moves between them, similar to a J-cut style overlap rather than holding on a single static wide shot for the whole duration. Warm formal dinner ambience, faint cutlery sounds, no soundtrack. Negative prompt: no music, no soundtrack, no subtitles, no on-screen text, no watermark, no distorted hands, no characters looking at empty space or off into nothing, no extra characters in frame, no anachronistic objects, no fade in, no fade out, no cross-dissolve, no jarring hard cuts without audio overlap, no transition effects.'

PROMPT_12C='Close two-shot reaction cinematic shot inside the mansion dining room, warm chandelier light. Hana (LEFT, closer to camera) wearing a navy blue satin cocktail dress. Do-hyun (RIGHT, slightly behind) wearing a dark formal suit. Dialogue and eye-line direction: Hana looks slightly off-frame toward where Avó is seated (implied off-screen, beyond camera) as she answers: "Eu... acho que não. Por quê?" Avó'"'"'s voice continues off-screen: "Só curiosidade. Você tem uma cara de quem já viu aquelas orquídeas antes." Do-hyun turns his head and makes direct eye contact toward the same off-screen direction as Avó while she speaks, then turns his gaze to look directly at Hana'"'"'s face, tension flickering across his expression as their eyes meet. Both characters'"'"' eyes are clearly locked onto the person they are addressing or reacting to — never staring into empty space or an unfocused middle distance. Camera: alternating close-up coverage cut as a close alternado — intercut between a close-up on Hana as she speaks and reacts, and a close-up on Do-hyun as he glances off-screen toward Avó and then back to Hana, following the rhythm of the dialogue exchange rather than holding a single static two-shot for the whole duration, similar to a J-cut style overlap between the two close angles. Shallow depth of field, soft dining room bokeh, quiet tense ambience, no soundtrack. Negative prompt: no music, no soundtrack, no subtitles, no on-screen text, no watermark, no distorted hands, no characters looking at empty space or off into nothing, no extra characters in frame, no anachronistic objects, no fade in, no fade out, no cross-dissolve, no jarring hard cuts without audio overlap, no transition effects.'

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

echo "Gerando vídeos das cenas 11c, 12a e 12c em paralelo..."
echo "Logs em: $LOGS_DIR"
echo ""

run_job "11c" 10 "$PROMPT_11C" \
    "$IMAGES_DIR/cena_11c_frame.jpg" &
PID_11C=$!

run_job "12a" 10 "$PROMPT_12A" \
    "$IMAGES_DIR/cena_12a_frame.jpg" &
PID_12A=$!

run_job "12c" 10 "$PROMPT_12C" \
    "$IMAGES_DIR/cena_12c_frame.jpg" &
PID_12C=$!

# ── Espera todos terminarem e reporta status final ──────────────────────────

exit_status=0

wait "$PID_11C" || exit_status=1
wait "$PID_12A" || exit_status=1
wait "$PID_12C" || exit_status=1

echo ""
if [ "$exit_status" -eq 0 ]; then
    echo "Tudo concluído com sucesso."
else
    echo "Uma ou mais gerações falharam. Confira os logs em $LOGS_DIR." >&2
fi

exit $exit_status