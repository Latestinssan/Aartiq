#!/usr/bin/env bash
# =====================================================================
#  Aartiq — Linux installer
#  Install:  curl -fsSL https://aartiq.ponsrischool.in/install-linux.sh | bash
#  Repo:     https://github.com/Latestinssan/Aartiq
#  Palette:  cyan-400 #22D3EE → sky-400 #38BDF8 → blue-500 #3B82F6
# =====================================================================
set -euo pipefail

REPO="Latestinssan/Aartiq"
APP_NAME="Aartiq"
API="https://api.github.com/repos/${REPO}/releases/latest"
INSTALL_DIR="${AARTIQ_INSTALL_DIR:-${HOME}/.local/bin}"
DESKTOP_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/applications"
ICON_DIR="${XDG_DATA_HOME:-${HOME}/.local/share}/icons/hicolor/256x256/apps"
STEPS=5
STEP=0
TMP=""
ASSET_PATH=""
BANNER_PID=""
BANNER_SCROLL=0
COLOR_MODE=""

# ---------------------------------------------------------------- colours
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  case "${COLORTERM:-}" in
    *truecolor*|*24bit*|*24BIT*)
      G1=$(printf '\033[38;2;34;211;238m')
      G3=$(printf '\033[38;2;56;189;248m')
      ;;
    *)
      if [[ "$(tput colors 2>/dev/null || echo 0)" -ge 256 ]]; then
        G1=$(printf '\033[38;5;51m')
        G3=$(printf '\033[38;5;39m')
      else
        G1=$(printf '\033[36m'); G3=$G1
      fi
      ;;
  esac
  R=$(printf '\033[31m'); G=$(printf '\033[32m'); Y=$(printf '\033[33m')
  D=$(printf '\033[2m');  N=$(printf '\033[0m'); BOLD=$(printf '\033[1m')
else
  G1=""; G3=""
  R=""; G=""; Y=""; D=""; N=""; BOLD=""
fi

# ---------------------------------------------------------------- helpers
pause_banner() { if [[ -n "$BANNER_PID" ]]; then kill -STOP "$BANNER_PID" 2>/dev/null || true; fi; }
resume_banner() { if [[ -n "$BANNER_PID" ]]; then kill -CONT "$BANNER_PID" 2>/dev/null || true; fi; }
stop_banner() {
  if [[ -n "$BANNER_PID" ]]; then
    kill -CONT "$BANNER_PID" 2>/dev/null || true
    kill "$BANNER_PID" 2>/dev/null || true
    wait "$BANNER_PID" 2>/dev/null || true
    BANNER_PID=""
  fi
  if [[ "$BANNER_SCROLL" == "1" ]]; then
    printf '\0337\033[r\0338\033[?25h' 2>/dev/null || true
    BANNER_SCROLL=0
  fi
}
run_sudo() {
  pause_banner
  sudo "$@"
  local rc=$?
  resume_banner
  return $rc
}
step() { STEP=$((STEP + 1)); printf '%s\n' "  ${BOLD}${G3}[${STEP}/${STEPS}]${N} ${BOLD}${1}${N}"; }
ok()   { printf '%s\n' "  ${G}✓${N} ${1}"; }
info() { printf '%s\n' "  ${D}·${N} ${1}"; }
warn() { printf '%s\n' "  ${Y}!${N} ${1}"; }
die()  { printf '%s\n' "  ${R}✗${N} ${1}" >&2; cleanup; exit 1; }

cleanup() {
  stop_banner
  if [[ -t 1 ]]; then printf '\033[?25h' 2>/dev/null || true; fi
  if [[ -n "$TMP" && -d "$TMP" ]]; then rm -rf "$TMP" 2>/dev/null || true; fi
}
trap cleanup EXIT INT TERM

banner() {
  if [[ -t 1 && -z "${NO_COLOR:-}" && "${TERM:-}" != "dumb" ]]; then
    case "${COLORTERM:-}" in
      *truecolor*|*24bit*|*24BIT*) COLOR_MODE="truecolor" ;;
      *) if [[ "$(tput colors 2>/dev/null || echo 0)" -ge 256 ]]; then COLOR_MODE="256"; else COLOR_MODE="16"; fi ;;
    esac

    local TERM_LINES PIN_HEADER
    TERM_LINES=$(tput lines 2>/dev/null || echo 24)
    if [[ "$TERM_LINES" -ge 14 ]]; then
      printf '\033[2J\033[H\033[?25l\n'
      PIN_HEADER=1
    else
      printf '\033[?25l\n'
      PIN_HEADER=0
    fi

    awk -v mode="$COLOR_MODE" -v pin="$PIN_HEADER" '
    BEGIN {
      rows[1] = "  ##      ##    #####   ######  ######   ####  "
      rows[2] = " #  #    #  #   #    #    ##      ##    #    # "
      rows[3] = "######  ######  #####     ##      ##    #    # "
      rows[4] = "#    #  #    #  #   #     ##      ##    #  # # "
      rows[5] = "#    #  #    #  #    #    ##    ######   #### #"
      W = 48; H = 5
      for (y = 1; y <= H; y++)
        for (x = 1; x <= W; x++)
          g[y, x] = (substr(rows[y], x, 1) == "#") ? 1 : 0
      c256[0] = 51; c256[1] = 39; c256[2] = 33; c256[3] = 63; c256[4] = 99; c256[5] = 135
      PI2 = 6.283185307
      frames = (pin == 1) ? 12 : 34
      for (f = 1; f <= frames; f++) {
        if (f > 1) printf "\033[8A"
        reveal = (f <= 12) ? (f / 12) : 1.0
        sweep_shift = (f - 1) * 0.014
        for (y = 1; y <= H; y++) {
          line = ""; last_esc = ""
          for (x = 1; x <= W; x++) {
            t = ((x - 1) / (W - 1)) * 0.85 + ((y - 1) / (H - 1)) * 0.15
            local = (reveal - t * 0.45) / 0.55
            ch = " "; bri = 0
            if (g[y, x]) {
              if (local > 0.78) { ch = "█"; bri = 1.00 }
              else if (local > 0.52) { ch = "▓"; bri = 0.82 }
              else if (local > 0.28) { ch = "▒"; bri = 0.58 }
              else if (local > 0.05) { ch = "░"; bri = 0.35 }
            }
            if (ch == " ") {
              if (last_esc != "") { line = line "\033[0m"; last_esc = "" }
              line = line " "
            } else {
              t_flow = (pin == 0 && f == frames) ? t : (0.5 - 0.5 * cos(PI2 * (t * 0.85 - sweep_shift)))
              esc = color_esc(mode, t_flow, bri)
              if (esc != last_esc) { line = line esc; last_esc = esc }
              line = line ch
            }
          }
          if (last_esc != "") line = line "\033[0m"
          printf "%s\033[K\n", line
        }
        div_w = int(44 * (reveal > 0.85 ? 1 : reveal / 0.85))
        div = ""; for (i = 1; i <= div_w; i++) div = div "─"
        div_t = (pin == 0 && f == frames) ? 0.25 : (0.5 - 0.5 * cos(PI2 * (0.25 - sweep_shift)))
        printf "  %s%s\033[0m\033[K\n", color_esc(mode, div_t, 0.65), div
        if (reveal >= 0.65) {
          tag_esc = (reveal >= 0.92) ? "\033[2m" : "\033[2;38;5;240m"
          printf "%s      for the questions that matter\033[0m\033[K\n", tag_esc
          printf "%s   plan · explain · ask · execute\033[0m\033[K\n", tag_esc
        } else { printf "\033[K\n\033[K\n" }
        fflush()
        if (f < frames) system("sleep 0.055")
      }
      printf "\n"; fflush()
    }
    function color_esc(mode, t, bri,    u, r, g_c, b, idx) {
      if (mode == "truecolor") {
        if (t <= 0.5) {
          u = t * 2; r = 34 + (59 - 34) * u; g_c = 211 + (130 - 211) * u; b = 238 + (246 - 238) * u
        } else {
          u = (t - 0.5) * 2; r = 59 + (139 - 59) * u; g_c = 130 + (92 - 130) * u; b = 246
        }
        r = int(r * bri); g_c = int(g_c * bri); b = int(b * bri)
        return sprintf("\033[38;2;%d;%d;%dm", r, g_c, b)
      } else if (mode == "256") {
        idx = int(t * 5.99)
        if (bri < 0.45) return "\033[2;38;5;" c256[idx] "m"
        return "\033[38;5;" c256[idx] "m"
      } else {
        if (bri < 0.45) return "\033[2;36m"
        return "\033[36m"
      }
    }
    '
    printf '\033[?25h'

    if [[ "$PIN_HEADER" == "1" ]]; then
      printf '\033[11;%dr\033[11;1H' "$TERM_LINES"
      BANNER_SCROLL=1
      awk -v mode="$COLOR_MODE" '
      BEGIN {
        rows[1] = "  ##      ##    #####   ######  ######   ####  "
        rows[2] = " #  #    #  #   #    #    ##      ##    #    # "
        rows[3] = "######  ######  #####     ##      ##    #    # "
        rows[4] = "#    #  #    #  #   #     ##      ##    #  # # "
        rows[5] = "#    #  #    #  #    #    ##    ######   #### #"
        W = 48; H = 5
        for (y = 1; y <= H; y++)
          for (x = 1; x <= W; x++)
            g[y, x] = (substr(rows[y], x, 1) == "#") ? 1 : 0
        c256[0] = 51; c256[1] = 39; c256[2] = 33; c256[3] = 63; c256[4] = 99; c256[5] = 135
        PI2 = 6.283185307
        div = ""; for (i = 1; i <= 44; i++) div = div "─"
        sweep_shift = 12 * 0.014
        while (1) {
          sweep_shift += 0.014
          buf = "\0337\033[2;1H"
          for (y = 1; y <= H; y++) {
            line = ""; last_esc = ""
            for (x = 1; x <= W; x++) {
              if (!g[y, x]) {
                if (last_esc != "") { line = line "\033[0m"; last_esc = "" }
                line = line " "
              } else {
                t = ((x - 1) / (W - 1)) * 0.85 + ((y - 1) / (H - 1)) * 0.15
                t_flow = 0.5 - 0.5 * cos(PI2 * (t * 0.85 - sweep_shift))
                esc = color_esc(mode, t_flow)
                if (esc != last_esc) { line = line esc; last_esc = esc }
                line = line "█"
              }
            }
            if (last_esc != "") line = line "\033[0m"
            buf = buf line "\033[K\n"
          }
          div_t = 0.5 - 0.5 * cos(PI2 * (0.25 - sweep_shift))
          buf = buf "  " color_esc(mode, div_t) div "\033[0m\033[K\0338"
          printf "%s", buf
          fflush()
          system("sleep 0.07")
        }
      }
      function color_esc(mode, t,    u, r, g_c, b, idx) {
        if (mode == "truecolor") {
          if (t <= 0.5) {
            u = t * 2; r = 34 + (59 - 34) * u; g_c = 211 + (130 - 211) * u; b = 238 + (246 - 238) * u
          } else {
            u = (t - 0.5) * 2; r = 59 + (139 - 59) * u; g_c = 130 + (92 - 130) * u; b = 246
          }
          return sprintf("\033[38;2;%d;%d;%dm", int(r), int(g_c), int(b))
        } else if (mode == "256") {
          idx = int(t * 5.99)
          return "\033[38;5;" c256[idx] "m"
        } else { return "\033[36m" }
      }
      ' &
      BANNER_PID=$!
    fi
  else
    printf '\n'
    printf '%s\n' "  ##      ##    #####   ######  ######   ####  "
    printf '%s\n' " #  #    #  #   #    #    ##      ##    #    # "
    printf '%s\n' "######  ######  #####     ##      ##    #    # "
    printf '%s\n' "#    #  #    #  #   #     ##      ##    #  # # "
    printf '%s\n' "#    #  #    #  #    #    ##    ######   #### #"
    printf '%s\n' "  ────────────────────────────────────────────"
    printf '%s\n' "      for the questions that matter"
    printf '%s\n' "   plan · explain · ask · execute"
    printf '\n'
  fi
}

# ---------------------------------------------------------------- checks
[[ "$(uname -s)" == "Linux" ]] || die "This installer only supports Linux. Use install.sh on macOS or install.ps1 on Windows."
for cmd in curl grep sed awk basename; do
  command -v "$cmd" >/dev/null 2>&1 || die "${cmd} is required."
done

ARCH=$(uname -m)
case "$ARCH" in
  x86_64|amd64) ARCH_LABEL="x86_64"; ARCH_PATTERN="x86_64|x64|amd64|intel" ;;
  aarch64|arm64) ARCH_LABEL="arm64"; ARCH_PATTERN="arm64|aarch64" ;;
  *) ARCH_LABEL="$ARCH"; ARCH_PATTERN="" ;;
esac
# shellcheck disable=SC1091
OS_NAME=$(. /etc/os-release 2>/dev/null && printf '%s' "${PRETTY_NAME:-Linux}" || printf 'Linux')
if [[ ":$PATH:" != *":${INSTALL_DIR}:"* ]]; then
  warn "${INSTALL_DIR} is not on your PATH — add it after installation if 'aartiq' is not found."
fi

banner
printf '%s\n' "  ${D}${OS_NAME} · ${ARCH_LABEL} · installs to ${INSTALL_DIR}${N}"
printf '\n'

# ------------------------------------------------------------- [1/5]
step "Checking for the latest release…"
RELEASE_JSON=$(curl -fsSL --retry 2 --max-time 20 "$API" 2>/dev/null || true)
[[ -n "$RELEASE_JSON" ]] || die "Could not reach the GitHub releases API. Check your connection."
LATEST=$(printf '%s' "$RELEASE_JSON" | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n 1 || true)
LATEST=${LATEST:-"latest"}
ok "Aartiq ${LATEST}"

APPIMAGE_URLS=$(printf '%s' "$RELEASE_JSON" | grep -o '"browser_download_url": *"[^"]*\.AppImage"' | sed 's/"browser_download_url": *"//;s/"$//' || true)
[[ -n "$APPIMAGE_URLS" ]] || die "No Linux .AppImage asset found in release ${LATEST}."

ASSET_URL=""
if [[ -n "$ARCH_PATTERN" ]]; then
  ASSET_URL=$(printf '%s\n' "$APPIMAGE_URLS" | grep -iE "$ARCH_PATTERN" | head -n 1 || true)
fi
if [[ -z "$ASSET_URL" ]]; then
  ASSET_URL=$(printf '%s\n' "$APPIMAGE_URLS" | head -n 1)
  warn "No ${ARCH_LABEL}-tagged AppImage found — using ${ASSET_URL##*/}; it may need emulation on this machine."
fi
ASSET_NAME=$(basename "$ASSET_URL")
SUM_URL="${ASSET_URL}.sha256"
info "selected ${ASSET_NAME}"

# ------------------------------------------------------------- [2/5]
step "Downloading ${ASSET_NAME}…"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/aartiq-install.XXXXXX")
ASSET_PATH="${TMP}/${ASSET_NAME}"
if [[ -t 2 ]]; then
  CURL_DL=(curl -fL --retry 3 --connect-timeout 15 --progress-bar --max-time 900 --speed-limit 5120 --speed-time 30)
else
  CURL_DL=(curl -fsSL --retry 3 --connect-timeout 15 --max-time 900 --speed-limit 5120 --speed-time 30)
  info "downloading…"
fi

DL_OK=0
for attempt in 1 2 3 4; do
  if [[ "$attempt" -gt 1 ]]; then
    warn "Connection dropped — resuming (attempt ${attempt}/4)…"
    sleep 2
  fi
  RESUME=()
  if [[ -f "$ASSET_PATH" ]] && [[ "$(stat -c%s "$ASSET_PATH" 2>/dev/null || echo 0)" -gt 0 ]]; then RESUME=(-C -); fi
  if "${CURL_DL[@]}" "${RESUME[@]}" -o "$ASSET_PATH" "$ASSET_URL"; then DL_OK=1; break; fi
done
printf '\033[2K\r' 2>/dev/null || true
[[ "$DL_OK" == "1" ]] || die "Download failed after 4 attempts — check your connection and try again."
FILE_SIZE=$(stat -c%s "$ASSET_PATH" 2>/dev/null || echo 0)
[[ "$FILE_SIZE" -ge 1048576 ]] || die "Downloaded file looks corrupt (${FILE_SIZE} bytes)."
ok "$(du -h "$ASSET_PATH" | cut -f1 | tr -d ' ') downloaded"

# ------------------------------------------------------------- [3/5]
step "Verifying SHA-256…"
if command -v sha256sum >/dev/null 2>&1; then
  COMPUTED=$(sha256sum "$ASSET_PATH" | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  COMPUTED=$(shasum -a 256 "$ASSET_PATH" | awk '{print $1}')
else
  die "sha256sum or shasum is required to verify the download."
fi
if curl -fsSL --retry 2 --max-time 15 -o "${TMP}/published.sha256" "$SUM_URL" 2>/dev/null; then
  EXPECTED=$(awk 'NF {print $1; exit}' "${TMP}/published.sha256")
  if [[ -n "$EXPECTED" ]] && [[ "$(printf '%s' "$EXPECTED" | tr 'A-F' 'a-f')" == "$COMPUTED" ]]; then
    SHA_NOTE="verified against the published checksum"
    ok "SHA-256 matches the published checksum"
  else
    die "SHA-256 mismatch — expected ${EXPECTED:-<none>}, got ${COMPUTED}."
  fi
else
  SHA_NOTE="computed · no published checksum for ${LATEST} yet"
  warn "No published checksum for ${LATEST} — could not verify authenticity."
  ok "SHA-256 computed (integrity only, not authenticity)"
fi
info "${D}${COMPUTED}${N}"

# ------------------------------------------------------------- [4/5]
step "Installing → ${INSTALL_DIR}…"
mkdir -p "$INSTALL_DIR"
chmod +x "$ASSET_PATH"

TARGET="${INSTALL_DIR}/Aartiq.AppImage"
if [[ -e "$TARGET" ]]; then
  BACKUP="${TARGET}.backup"
  rm -f "$BACKUP"
  mv "$TARGET" "$BACKUP"
  info "previous AppImage kept at ${BACKUP}"
fi
if cp "$ASSET_PATH" "$TARGET" && chmod +x "$TARGET"; then
  ok "${APP_NAME} installed"
else
  die "Installation failed — could not write to ${INSTALL_DIR}."
fi

# Optional command-line launcher and .desktop file (do not fail install if these fail)
if ln -sfn "$TARGET" "${INSTALL_DIR}/aartiq" 2>/dev/null; then
  info "launcher: ${INSTALL_DIR}/aartiq"
fi
if mkdir -p "$DESKTOP_DIR" 2>/dev/null; then
  cat > "${DESKTOP_DIR}/aartiq.desktop" << EOF
[Desktop Entry]
Type=Application
Name=Aartiq
Comment=For the questions that matter
Exec="${TARGET}" %U
Icon=aartiq
Terminal=false
Categories=Network;WebBrowser;
StartupNotify=true
EOF
  info "desktop entry: ${DESKTOP_DIR}/aartiq.desktop"
fi

# Try to extract the AppImage icon for the desktop entry
ICON_URL="https://raw.githubusercontent.com/${REPO}/main/aartiq-browser/assets/icon.png"
if mkdir -p "$ICON_DIR" 2>/dev/null && curl -fsSL --retry 1 --max-time 15 -o "${ICON_DIR}/aartiq.png" "$ICON_URL" 2>/dev/null; then
  info "icon: ${ICON_DIR}/aartiq.png"
fi

# ------------------------------------------------------------- [5/5]
step "Cleaning up…"
ok "Temporary files removed"

printf '\n'
printf '%s\n' "  ${G}${BOLD}✓ Aartiq installed${N}"
printf '%s\n' "  ${D}  release ${LATEST} · ${OS_NAME} · ${ARCH_LABEL}${N}"
printf '%s\n' "  ${D}  SHA-256 ${SHA_NOTE}${N}"
printf '%s\n' "  ${D}  → Run:  ${TARGET}${N}"
if [[ ":$PATH:" == *":${INSTALL_DIR}:"* ]]; then
  printf '%s\n' "  ${D}  → Or:   aartiq${N}"
fi
printf '%s\n' "  ${D}  → Describe the goal. Aartiq plans, asks, then executes.${N}"
printf '\n'
printf '%s\n' "  ${G1}Built with ${R}♥${G1} by ${BOLD}Latestinssan${N}${D} (Ponsri School)${N}"
printf '%s\n' "  ${D}github.com/Latestinssan/Aartiq · aartiq.ponsrischool.in${N}"
printf '\n'

stop_banner
if command -v "$TARGET" >/dev/null 2>&1 && [[ -n "${AARTIQ_LAUNCH:-}" ]]; then
  printf '%s\n' "  ${G3}▸${N} Launching Aartiq…"
  "$TARGET" >/dev/null 2>&1 &
fi
