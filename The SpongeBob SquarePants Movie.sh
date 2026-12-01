#!/bin/bash

PORTSDIR="$(cd "$(dirname "$0")" && pwd)"
GAMEDIR="$PORTSDIR/tssm"
if ! cd "$GAMEDIR"; then
    echo "[launcher] ERRO: falha ao entrar em $GAMEDIR (PORTSDIR=$PORTSDIR)" > "$PORTSDIR/tssm_log.txt" 2>&1
    sync
    exit 1
fi

LOG="$GAMEDIR/tssm_log.txt"
: > "$LOG"
echo "[launcher] starting tssm (pwd=$(pwd))" >> "$LOG"
ls -la "$GAMEDIR/tssm" >> "$LOG" 2>&1
head -c 20 "$GAMEDIR/tssm" 2>/dev/null | od -An -tx1 >> "$LOG" 2>&1
sync

disc_ready() {
    [ -f "$GAMEDIR/disc/sys/main.dol" ] && [ -f "$GAMEDIR/disc/sys/fst.bin" ] && [ -f "$GAMEDIR/disc/sys/boot.bin" ] && [ -d "$GAMEDIR/disc/files" ]
}

# Inherit SDL_GAMECONTROLLERCONFIG, DISPLAY_WIDTH and DISPLAY_HEIGHT if PortMaster control.txt exists.
for pm_dir in /opt/system/Tools/PortMaster /opt/tools/PortMaster "${XDG_DATA_HOME:-$HOME/.local/share}/PortMaster"; do
    if [ -f "$pm_dir/control.txt" ]; then
        # shellcheck disable=SC1090
        source "$pm_dir/control.txt" 2>/dev/null || true
        break
    fi
done

is_valid_dim() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
    esac
    [ "$1" -ge 160 ] && [ "$1" -le 7680 ]
}

RES_SRC="portmaster"
if ! is_valid_dim "${DISPLAY_WIDTH:-}" || ! is_valid_dim "${DISPLAY_HEIGHT:-}"; then
    DISPLAY_WIDTH=""
    DISPLAY_HEIGHT=""

    # 1) Try Linux framebuffer virtual_size (W,H)
    if [ -r /sys/class/graphics/fb0/virtual_size ]; then
        IFS=',' read -r fb_w fb_h < /sys/class/graphics/fb0/virtual_size 2>/dev/null || true
        if is_valid_dim "${fb_w:-}" && is_valid_dim "${fb_h:-}"; then
            DISPLAY_WIDTH="$fb_w"
            DISPLAY_HEIGHT="$fb_h"
            RES_SRC="fb0"
        fi
    fi

    # 2) Try DRM connector preferred mode (WxH)
    if [ -z "$DISPLAY_WIDTH" ]; then
        for mode_file in /sys/class/drm/card*-*/modes; do
            if [ -r "$mode_file" ]; then
                read -r drm_mode < "$mode_file" 2>/dev/null || true
                drm_mode="${drm_mode%%p*}"
                drm_mode="${drm_mode%%i*}"
                IFS='x' read -r drm_w drm_h <<< "$drm_mode"
                if is_valid_dim "${drm_w:-}" && is_valid_dim "${drm_h:-}"; then
                    DISPLAY_WIDTH="$drm_w"
                    DISPLAY_HEIGHT="$drm_h"
                    RES_SRC="drm"
                    break
                fi
            fi
        done
    fi

    # 3) Try fbset if available
    if [ -z "$DISPLAY_WIDTH" ] && command -v fbset >/dev/null 2>&1; then
        geom_line="$(fbset -s 2>/dev/null | grep -m1 'geometry' || true)"
        read -r _ fbset_w fbset_h _ <<< "$geom_line"
        if is_valid_dim "${fbset_w:-}" && is_valid_dim "${fbset_h:-}"; then
            DISPLAY_WIDTH="$fbset_w"
            DISPLAY_HEIGHT="$fbset_h"
            RES_SRC="fbset"
        fi
    fi

    # 4) Safe fallback
    if [ -z "$DISPLAY_WIDTH" ] || [ -z "$DISPLAY_HEIGHT" ]; then
        DISPLAY_WIDTH=640
        DISPLAY_HEIGHT=480
        RES_SRC="fallback"
    fi
fi

export DISPLAY_WIDTH DISPLAY_HEIGHT

TMP_BIN=""
TMP_EXTRACT_BIN=""
TMP_UI_BIN=""

RESOLVED_BIN=""
RESOLVED_TMP=""
prepare_exec() {
    local src="$1"
    local tmp_dst="$2"
    RESOLVED_BIN="$src"
    RESOLVED_TMP=""
    chmod +x "$src" 2>/dev/null || true
    if [ ! -x "$src" ]; then
        cp "$src" "$tmp_dst" && chmod +x "$tmp_dst"
        RESOLVED_BIN="$tmp_dst"
        RESOLVED_TMP="$tmp_dst"
    fi
}

GOV_PATH="/sys/devices/system/cpu/cpu0/cpufreq/scaling_governor"
ORIG_GOV=""
cleanup() {
    if [ -n "$ORIG_GOV" ] && [ -w "$GOV_PATH" ]; then
        echo "$ORIG_GOV" > "$GOV_PATH" 2>/dev/null || true
    fi
    for tmpf in "$TMP_BIN" "$TMP_EXTRACT_BIN" "$TMP_UI_BIN"; do
        if [ -n "$tmpf" ] && [ -f "$tmpf" ]; then
            rm -f "$tmpf" 2>/dev/null || true
        fi
    done
}
trap cleanup EXIT INT TERM

if [ -r "$GOV_PATH" ]; then
    ORIG_GOV="$(cat "$GOV_PATH" 2>/dev/null || true)"
    if [ -w "$GOV_PATH" ]; then
        echo performance > "$GOV_PATH" 2>/dev/null || true
    fi
fi

if ! disc_ready; then
    EXTRACT_SRC="$GAMEDIR/runtime/nxextract/tssm-extract"
    UI_SRC="$GAMEDIR/runtime/nxextract/nxextract-ui"
    if [ ! -f "$EXTRACT_SRC" ]; then
        echo "ERRO: pasta 'disc' nao encontrada e extrator ausente em $EXTRACT_SRC" | tee -a "$LOG"
        sync
        sleep 4
        exit 1
    fi

    echo "[launcher] disc not ready; running NXExtract from $GAMEDIR/gamedata" >> "$LOG"
    prepare_exec "$EXTRACT_SRC" "/tmp/tssm_extract_r36s"
    EXTRACT_BIN="$RESOLVED_BIN"
    TMP_EXTRACT_BIN="$RESOLVED_TMP"

    UI_ARG=()
    if [ -f "$UI_SRC" ]; then
        prepare_exec "$UI_SRC" "/tmp/tssm_nxextract_ui_r36s"
        TMP_UI_BIN="$RESOLVED_TMP"
        UI_ARG=(--ui "$RESOLVED_BIN")
    fi

    sync
    "$EXTRACT_BIN" --game-dir "$GAMEDIR" "${UI_ARG[@]}" --title "The SpongeBob SquarePants Movie" --version "v1.0" >> "$LOG" 2>&1
    EX_RET=$?
    if [ "$EX_RET" -eq 126 ] && [ -z "$TMP_EXTRACT_BIN" ]; then
        TMP_EXTRACT_BIN="/tmp/tssm_extract_r36s"
        cp "$EXTRACT_SRC" "$TMP_EXTRACT_BIN" && chmod +x "$TMP_EXTRACT_BIN"
        EXTRACT_BIN="$TMP_EXTRACT_BIN"
        if [ -f "$UI_SRC" ] && [ -z "$TMP_UI_BIN" ]; then
            TMP_UI_BIN="/tmp/tssm_nxextract_ui_r36s"
            cp "$UI_SRC" "$TMP_UI_BIN" && chmod +x "$TMP_UI_BIN"
            UI_ARG=(--ui "$TMP_UI_BIN")
        fi
        echo "[launcher] Retrying NXExtract from /tmp due to noexec mount..." >> "$LOG"
        "$EXTRACT_BIN" --game-dir "$GAMEDIR" "${UI_ARG[@]}" --title "The SpongeBob SquarePants Movie" --version "v1.0" >> "$LOG" 2>&1
        EX_RET=$?
    fi

    if [ "$EX_RET" -ne 0 ] || ! disc_ready; then
        echo "ERRO: extracao via NXExtract falhou (codigo=$EX_RET). Veja $LOG" | tee -a "$LOG"
        sync
        sleep 3
        exit 1
    fi
fi

prepare_exec "$GAMEDIR/tssm" "/tmp/tssm_r36s"
BIN="$RESOLVED_BIN"
TMP_BIN="$RESOLVED_TMP"

mkdir -p "$GAMEDIR/cache"
export XDG_CACHE_HOME="$GAMEDIR/cache"
export MESA_SHADER_CACHE_DIR="$GAMEDIR/cache"

export TSSM_SURVEY="${TSSM_SURVEY:-1}"
export TSSM_ORIGINAL_CAMERA="${TSSM_ORIGINAL_CAMERA:-1}"
export TSSM_FPS="${TSSM_FPS:-60}"
# Internal resolution scale: 1.0 = 640x528 (native EFB)
export TSSM_SCALE="${TSSM_SCALE:-1.0}"
export TSSM_INVERT_CAM_X="${TSSM_INVERT_CAM_X:-1}"
export TSSM_INVERT_CAM_Y="${TSSM_INVERT_CAM_Y:-1}"
export TSSM_TRACE_PERF="${TSSM_TRACE_PERF:-1}"
export TSSM_PROFILE_LOG="${TSSM_PROFILE_LOG:-$GAMEDIR/tssm_profile.log}"
export TSSM_GX_THREADS="${TSSM_GX_THREADS:-3}"
# FMV story videos play by default (boot logos skipped).
# Uncomment below to force-skip all .BIK videos:
# export TSSM_SKIP_MOVIES=1

echo "[launcher] display=${DISPLAY_WIDTH}x${DISPLAY_HEIGHT} (src=$RES_SRC) scale=$TSSM_SCALE cam_invert=${TSSM_INVERT_CAM_X}/${TSSM_INVERT_CAM_Y}" >> "$LOG"
echo "[launcher] launching BIN=$BIN" >> "$LOG"
sync
"$BIN" "$GAMEDIR/disc" >> "$LOG" 2>&1
RET=$?

# Fallback if filesystem reports +x on stat but is mounted noexec (exit 126)
if [ "$RET" -eq 126 ] && [ -z "$TMP_BIN" ]; then
    TMP_BIN="/tmp/tssm_r36s"
    cp "$GAMEDIR/tssm" "$TMP_BIN" && chmod +x "$TMP_BIN"
    BIN="$TMP_BIN"
    echo "[info] Retrying from /tmp due to noexec mount..." >> "$LOG"
    "$BIN" "$GAMEDIR/disc" >> "$LOG" 2>&1
    RET=$?
fi

echo "[launcher] exit code: $RET" >> "$LOG"
if [ "$RET" -ge 128 ]; then
    echo "--- dmesg tail ---" >> "$LOG"
    dmesg 2>/dev/null | tail -n 15 >> "$LOG" || true
fi
sync

exit "$RET"
