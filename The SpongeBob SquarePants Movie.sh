#!/bin/bash
# PORTMASTER: tssm, The SpongeBob SquarePants Movie.sh

if [ -z "${BASH_VERSION:-}" ] && [ -z "${TSSM_REEXEC:-}" ] && command -v bash >/dev/null 2>&1; then
    TSSM_REEXEC=1
    export TSSM_REEXEC
    exec bash +o posix "$0" "$@"
fi

SCRIPT_SELF="$(readlink -f -- "$0" 2>/dev/null || true)"
case "$SCRIPT_SELF" in
    /*) SCRIPT_DIR="${SCRIPT_SELF%/*}" ;;
    *)
        case "$0" in
            */*) _sdir="${0%/*}" ;;
            *) _sdir="." ;;
        esac
        SCRIPT_DIR="$(CDPATH= cd -- "$_sdir" && pwd -P 2>/dev/null || pwd)"
        ;;
esac

# Locate PortMaster controlfolder across ArkOS, ROCKNIX, JELOS, muOS and Knulli.
controlfolder=""
for pm_dir in \
    "${XDG_DATA_HOME:-$HOME/.local/share}/PortMaster" \
    "/opt/system/Tools/PortMaster" \
    "/opt/tools/PortMaster" \
    "/mnt/mmc/MUOS/PortMaster" \
    "/mnt/sdcard/MUOS/PortMaster" \
    "/mnt/union/MUOS/PortMaster" \
    "/roms/ports/PortMaster" \
    "/roms2/ports/PortMaster"
do
    if [ -d "$pm_dir" ] && [ -f "$pm_dir/control.txt" ]; then
        controlfolder="$pm_dir"
        break
    fi
done

if [ -n "${BASH_VERSION:-}" ] && [ -n "$controlfolder" ] && [ -f "$controlfolder/control.txt" ]; then
    . "$controlfolder/control.txt" 2>/dev/null || true
    set +e
    if [ -n "${CFW_NAME:-}" ] && [ -f "$controlfolder/mod_${CFW_NAME}.txt" ]; then
        . "$controlfolder/mod_${CFW_NAME}.txt" 2>/dev/null || true
        set +e
    fi
    if command -v get_controls >/dev/null 2>&1; then
        get_controls 2>/dev/null || true
        set +e
    fi
    if [ -n "${sdl_controllerconfig:-}" ] && [ -z "${SDL_GAMECONTROLLERCONFIG:-}" ]; then
        export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"
    fi
    if [ -n "${PM_PIPE:-}" ] && [ -p "$PM_PIPE" ] && command -v PortMasterDialogExit >/dev/null 2>&1; then
        PortMasterDialogExit 2>/dev/null || true
    fi
fi

# Locate GAMEDIR (handles same-folder ports as well as muOS ROMS/Ports + /ports split layout).
is_tssm_dir() {
    [ -d "$1" ] || return 1
    [ -f "$1/tssm" ] || [ -f "$1/runtime/nxextract/tssm-extract" ] || [ -f "$1/disc/sys/main.dol" ] || [ -d "$1/gamedata" ]
}

GAMEDIR=""
for _pm_parent in \
    "$SCRIPT_DIR" \
    "$SCRIPT_DIR/.." \
    "$SCRIPT_DIR/../.." \
    "${directory:+/$directory/ports}" \
    "${directory:+/$directory/ROMS/Ports}" \
    "/mnt/union/ports" \
    "/mnt/sdcard/ports" \
    "/mnt/mmc/ports" \
    "/mnt/union/ROMS/Ports" \
    "/mnt/sdcard/ROMS/Ports" \
    "/mnt/mmc/ROMS/Ports" \
    "/storage/roms/ports" \
    "/userdata/roms/ports" \
    "/roms/ports" \
    "/roms2/ports"
do
    [ -n "$_pm_parent" ] || continue
    for _pm_root in "$_pm_parent" "$_pm_parent/.ports" "$_pm_parent/ports"; do
        if is_tssm_dir "$_pm_root/tssm"; then
            GAMEDIR="$(CDPATH= cd -- "$_pm_root/tssm" && pwd -P 2>/dev/null || echo "$_pm_root/tssm")"
            break 2
        fi
    done
done

if [ -z "$GAMEDIR" ] || ! cd -- "$GAMEDIR"; then
    _err_msg="[launcher] ERRO: pasta 'tssm' nao encontrada (SCRIPT_DIR=$SCRIPT_DIR PWD=$(pwd) directory=${directory:-} CFW=${CFW_NAME:-})"
    printf '%s\n' "$_err_msg" > "$SCRIPT_DIR/tssm_launcher_error.log" 2>/dev/null || true
    printf '%s\n' "$_err_msg" > "/tmp/tssm_launcher_error.log" 2>/dev/null || true
    sync
    sleep 3
    exit 1
fi

LOG="$GAMEDIR/tssm_log.txt"
: > "$LOG"
{
    echo "[launcher] starting tssm (pwd=$(pwd) script_dir=$SCRIPT_DIR cfw=${CFW_NAME:-unknown} controlfolder=${controlfolder:-none})"
    uname -a 2>/dev/null || true
    ls -la "$GAMEDIR/tssm" 2>&1 || true
    head -c 20 "$GAMEDIR/tssm" 2>/dev/null | od -An -tx1 || true
} >> "$LOG"
sync

disc_ready() {
    [ -f "$GAMEDIR/disc/sys/main.dol" ] && [ -f "$GAMEDIR/disc/sys/fst.bin" ] && [ -f "$GAMEDIR/disc/sys/boot.bin" ] && [ -d "$GAMEDIR/disc/files" ]
}

is_valid_dim() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
    esac
    [ "$1" -ge 160 ] && [ "$1" -le 7680 ]
}

accept_landscape_or_square() {
    _als_w="$1"
    _als_h="$2"
    _als_src="$3"
    if is_valid_dim "$_als_w" && is_valid_dim "$_als_h"; then
        if [ "$_als_w" -ge "$_als_h" ]; then
            DISPLAY_WIDTH="$_als_w"
            DISPLAY_HEIGHT="$_als_h"
            RES_SRC="$_als_src"
        else
            RES_SRC="sdl-portrait-skip"
        fi
    fi
}

RES_SRC="portmaster"
if ! is_valid_dim "${DISPLAY_WIDTH:-}" || ! is_valid_dim "${DISPLAY_HEIGHT:-}"; then
    DISPLAY_WIDTH=""
    DISPLAY_HEIGHT=""
    RES_SRC=""

    # Under Wayland/X11 compositors (e.g. AYN Odin / ROCKNIX), fb0 reports the unrotated physical panel.
    if [ -n "${WAYLAND_DISPLAY:-}" ] || [ -n "${DISPLAY:-}" ]; then
        RES_SRC="sdl-compositor"
    else
        # 1) Try Linux framebuffer virtual_size (W,H)
        if [ -r /sys/class/graphics/fb0/virtual_size ]; then
            IFS=',' read -r fb_w fb_h < /sys/class/graphics/fb0/virtual_size 2>/dev/null || true
            accept_landscape_or_square "${fb_w:-}" "${fb_h:-}" "fb0"
        fi

        # 2) Try DRM connector preferred mode (WxH)
        if [ -z "$DISPLAY_WIDTH" ]; then
            for mode_file in /sys/class/drm/card*-*/modes; do
                if [ -r "$mode_file" ]; then
                    read -r drm_mode < "$mode_file" 2>/dev/null || true
                    drm_mode="${drm_mode%%p*}"
                    drm_mode="${drm_mode%%i*}"
                    case "$drm_mode" in
                        *x*)
                            drm_w="${drm_mode%%x*}"
                            drm_h="${drm_mode#*x}"
                            accept_landscape_or_square "$drm_w" "$drm_h" "drm"
                            ;;
                    esac
                    if [ -n "$DISPLAY_WIDTH" ]; then
                        break
                    fi
                fi
            done
        fi

        # 3) Try fbset if available
        if [ -z "$DISPLAY_WIDTH" ] && command -v fbset >/dev/null 2>&1; then
            fbset_geom="$(fbset -s 2>/dev/null | awk '/geometry/ {print $2, $3; exit}')"
            if [ -n "$fbset_geom" ]; then
                set -- $fbset_geom
                accept_landscape_or_square "${1:-}" "${2:-}" "fbset"
            fi
        fi

        # 4) Safe fallback (skip when a portrait panel was deferred to SDL2)
        if [ -z "$DISPLAY_WIDTH" ] && [ "$RES_SRC" != "sdl-portrait-skip" ]; then
            DISPLAY_WIDTH=640
            DISPLAY_HEIGHT=480
            RES_SRC="fallback"
        fi
    fi
fi

if is_valid_dim "${DISPLAY_WIDTH:-}" && is_valid_dim "${DISPLAY_HEIGHT:-}"; then
    export DISPLAY_WIDTH DISPLAY_HEIGHT
else
    unset DISPLAY_WIDTH DISPLAY_HEIGHT 2>/dev/null || true
fi

TMP_BIN=""
TMP_EXTRACT_BIN=""
TMP_UI_BIN=""

RESOLVED_BIN=""
RESOLVED_TMP=""
prepare_exec() {
    _pe_src="$1"
    _pe_tmp="$2"
    RESOLVED_BIN="$_pe_src"
    RESOLVED_TMP=""
    chmod +x "$_pe_src" 2>/dev/null || true
    if [ ! -x "$_pe_src" ]; then
        cp "$_pe_src" "$_pe_tmp" && chmod +x "$_pe_tmp"
        RESOLVED_BIN="$_pe_tmp"
        RESOLVED_TMP="$_pe_tmp"
    fi
}

run_extract() {
    _re_bin="$1"
    _re_ui="$2"
    if [ -n "$_re_ui" ]; then
        "$_re_bin" --game-dir "$GAMEDIR" --ui "$_re_ui" --title "The SpongeBob SquarePants Movie" --version "v1.0" >> "$LOG" 2>&1
    else
        "$_re_bin" --game-dir "$GAMEDIR" --title "The SpongeBob SquarePants Movie" --version "v1.0" >> "$LOG" 2>&1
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
    if command -v pm_finish >/dev/null 2>&1; then
        pm_finish 2>/dev/null || true
    fi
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

    UI_BIN=""
    if [ -f "$UI_SRC" ]; then
        prepare_exec "$UI_SRC" "/tmp/tssm_nxextract_ui_r36s"
        UI_BIN="$RESOLVED_BIN"
        TMP_UI_BIN="$RESOLVED_TMP"
    fi

    sync
    run_extract "$EXTRACT_BIN" "$UI_BIN"
    EX_RET=$?
    if [ "$EX_RET" -eq 126 ] && [ -z "$TMP_EXTRACT_BIN" ]; then
        TMP_EXTRACT_BIN="/tmp/tssm_extract_r36s"
        cp "$EXTRACT_SRC" "$TMP_EXTRACT_BIN" && chmod +x "$TMP_EXTRACT_BIN"
        EXTRACT_BIN="$TMP_EXTRACT_BIN"
        if [ -f "$UI_SRC" ] && [ -z "$TMP_UI_BIN" ]; then
            TMP_UI_BIN="/tmp/tssm_nxextract_ui_r36s"
            cp "$UI_SRC" "$TMP_UI_BIN" && chmod +x "$TMP_UI_BIN"
            UI_BIN="$TMP_UI_BIN"
        fi
        echo "[launcher] Retrying NXExtract from /tmp due to noexec mount..." >> "$LOG"
        run_extract "$EXTRACT_BIN" "$UI_BIN"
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

if command -v pm_platform_helper >/dev/null 2>&1; then
    pm_platform_helper "$BIN" >> "$LOG" 2>&1 || true
fi

echo "[launcher] display=${DISPLAY_WIDTH:-auto}x${DISPLAY_HEIGHT:-auto} (src=$RES_SRC) scale=$TSSM_SCALE cam_invert=${TSSM_INVERT_CAM_X}/${TSSM_INVERT_CAM_Y}" >> "$LOG"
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
