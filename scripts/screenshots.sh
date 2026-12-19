#!/bin/sh
# Regenerates the README previews in assets/ without a display server:
# Neovim's UI grid is rendered to HTML, then screenshot with headless Chromium.
#
#   scripts/screenshots.sh            (run from the repository root)
#   CHROMIUM=chromium-browser scripts/screenshots.sh
#
# Needs: nvim (0.10+), git (only to fetch missing deps), ImageMagick 7 (magick),
# a Chromium binary and the "JetBrainsMono Nerd Font" font.
set -eu

CHROMIUM="${CHROMIUM:-chromium}"
DEPS=.tests/deps
WORK=.tests/screenshots
SCALE=2

[ -f scripts/screenshots.lua ] || {
  echo "run scripts/screenshots.sh from the repository root" >&2
  exit 1
}
mkdir -p "$WORK" assets "$DEPS"

clone() { # name url ref
  [ -d "$DEPS/$1" ] && return 0
  git clone --quiet "$2" "$DEPS/$1"
  git -C "$DEPS/$1" checkout --quiet "$3"
}
clone render-markdown.nvim https://github.com/MeanderingProgrammer/render-markdown.nvim v8.15.0
clone no-neck-pain.nvim https://github.com/shortcuts/no-neck-pain.nvim v3.0.8
clone kanso.nvim https://github.com/webhooked/kanso.nvim 1afbbb449aa0254823dbe1932e3cbb51886ff9fe

# render name colorscheme background style cols rows center margin
render() {
  rm -f "$WORK/$1.png"
  nvim -l scripts/screenshots.lua "$WORK/$1.html" "$2" "$3" "$4" "$5" "$6" "$7" "$8"
  read -r width height <"$WORK/$1.html.size"
  "$CHROMIUM" --headless --disable-gpu --no-sandbox --hide-scrollbars \
    --force-device-scale-factor="$SCALE" --window-size="$width,$height" \
    --virtual-time-budget=3000 --screenshot="$WORK/$1.png" "file://$PWD/$WORK/$1.html" \
    >/dev/null 2>&1 || true
  [ -f "$WORK/$1.png" ] || {
    echo "screenshots: Chromium did not write $WORK/$1.png (CHROMIUM=$CHROMIUM)" >&2
    exit 1
  }
}

# Palette reduction keeps flat colours crisp and the files small.
optimise() { # in out
  magick "$1" -strip -colors 256 -dither None -define png:compression-level=9 "$2"
}

render dark kanso-zen dark book 150 40 1 40
render light kanso-pearl light book 150 40 1 40
optimise "$WORK/dark.png" assets/preview-dark.png
optimise "$WORK/light.png" assets/preview-light.png

CAPTION_FONT="$(fc-match -f '%{file}' 'sans:bold' 2>/dev/null || true)"
for style in book staircase outline minimal; do
  render "tile-$style" kanso-zen dark "$style" 100 22 0 40
done

# 2x2 grid, a small neutral caption under each tile.
caption() { # style label out
  magick "$WORK/tile-$1.png" \
    \( -size "$(magick identify -format '%wx' "$WORK/tile-$1.png")60" xc:'#e6e8ec' \
    ${CAPTION_FONT:+-font "$CAPTION_FONT"} -fill '#6b7280' -pointsize 30 -gravity north \
    -annotate +0+4 "$2" \) -append "$3"
}
caption book Book "$WORK/cap-book.png"
caption staircase Staircase "$WORK/cap-staircase.png"
caption outline Outline "$WORK/cap-outline.png"
caption minimal Minimal "$WORK/cap-minimal.png"
magick \( "$WORK/cap-book.png" "$WORK/cap-staircase.png" +append \) \
  \( "$WORK/cap-outline.png" "$WORK/cap-minimal.png" +append \) -append \
  -background '#e6e8ec' -resize 1640x "$WORK/styles-full.png"
optimise "$WORK/styles-full.png" PNG8:assets/styles.png

for f in assets/preview-dark.png assets/preview-light.png assets/styles.png; do
  printf '%s %s %s bytes\n' "$f" "$(magick identify -format '%wx%h' "$f")" "$(wc -c <"$f")"
done
