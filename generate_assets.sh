#!/bin/bash
set -e
cd "$(dirname "$0")"

# Generate PCB images, works with native kicad-cli or flatpak

# Detect kicad-cli: prefer native, fallback to flatpak
if command -v kicad-cli >/dev/null 2>&1; then
    KICAD_CLI="kicad-cli"
elif flatpak info org.kicad.KiCad >/dev/null 2>&1; then
    KICAD_CLI="flatpak run --command=kicad-cli org.kicad.KiCad"
else
    echo "Error: kicad-cli not found, install natively or via Flatpak"
    exit 1
fi

if ! python3 -c "import PIL" 2>/dev/null; then
    echo "Error: Pillow not found, install it with: sudo apt install python3-pil"
    exit 1
fi

if ! command -v pdftoppm >/dev/null 2>&1; then
    echo "Error: pdftoppm not found, install it with: sudo apt install poppler-utils"
    exit 1
fi

# Use the only board in kicad/, so the script works in other projects too
BOARDS=(kicad/*.kicad_pcb)
if [ ${#BOARDS[@]} -ne 1 ] || [ ! -f "${BOARDS[0]}" ]; then
    echo "Error: expected exactly one .kicad_pcb file in kicad/"
    exit 1
fi
PCB="${BOARDS[0]}"

# Create assets folder
mkdir -p assets

# Width of all PNG images, in pixels
SIZE=1920

# Scale and centre the board to fill the image, with a small margin.
# Uses the lowest format the board fits in: 16:9, 4:3 or square
# (1920x1080, 1920x1440 or 1920x1920).
# Fails if the board touches the image edge, because then it may be cut off.
fit() {
    python3 - "$1" "$SIZE" <<'EOF'
import sys
from PIL import Image

path, size = sys.argv[1], int(sys.argv[2])
img = Image.open(path).convert("RGBA")
box = img.getchannel("A").getbbox()
if box is None:
    sys.exit(f"Error: {path} is empty")
left, top, right, bottom = box
if left == 0 or top == 0 or right == img.width or bottom == img.height:
    sys.exit(f"Error: board is cut off in {path}, use a lower zoom")
board = img.crop(box)
scale = 0.94 * size / max(board.size)
board = board.resize([round(n * scale) for n in board.size], Image.LANCZOS)
heights = (size * 9 // 16, size * 3 // 4, size)
height = next(h for h in heights if board.height <= round(0.94 * h))
canvas = Image.new("RGBA", (size, height))
canvas.paste(board, ((size - board.width) // 2, (height - board.height) // 2))
canvas.save(path)
EOF
}

# render NAME [kicad-cli options]
# Renders at double size with room around the board, then fit() scales it down.
render() {
    local out="assets/$1.png"
    shift
    $KICAD_CLI pcb render "$PCB" \
        --output "$out" \
        --width $((SIZE * 2)) --height $((SIZE * 2)) \
        --zoom 0.6 \
        --background transparent \
        "$@"
    fit "$out"
}

# Flat views
render pcb_top --side top
render pcb_bottom --side bottom

# 3D views with components: top and underside, each from the USB end and the receiver end
render pcb_iso_3d --rotate 325,0,45 --perspective --quality user
render pcb_iso_receiver_3d --rotate 325,0,225 --perspective --quality user
render pcb_iso_bottom_3d --rotate 145,0,45 --perspective --quality user
render pcb_iso_bottom_usb_3d --rotate 145,0,225 --perspective --quality user

# Copper images, all seen from the top (the back is not mirrored):
#   pcb_copper_F.png, pcb_copper_B.png, ... one per copper layer
#   pcb_overlay.png  all copper, pads and silkscreen in one see-through view
# Each layer is plotted in black and white, then coloured and stacked here.
WORK="assets/.layers"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK"
python3 - "$PCB" "$WORK" "$SIZE" "$KICAD_CLI" <<'EOF'
import re
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageOps

pcb, work, size, cli = Path(sys.argv[1]), Path(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split()

BOARD = (22, 27, 34)
PAD = (240, 200, 70)
FRONT = (225, 60, 55)
BACK = (50, 125, 235)
INNER = [(70, 190, 90), (200, 110, 220), (240, 150, 50), (60, 200, 200)]
SILK_FRONT = (255, 255, 255)
SILK_BACK = (150, 185, 225)

text = pcb.read_text()
copper = re.findall(r'^\s*\(\d+ "((?:F|B|In\d+)\.Cu)"', text, re.M)
inner = sorted((n for n in copper if n.startswith("In")), key=lambda n: int(n[2:-3]))
copper = ["F.Cu", *inner, "B.Cu"]
colour = {"F.Cu": FRONT, "B.Cu": BACK}
colour.update({n: INNER[i % len(INNER)] for i, n in enumerate(inner)})

# Copy of the board without zone fills, to tell tracks and pads from the fills
no_fill = work / "no_fill.kicad_pcb"
no_fill.write_text(re.sub(r"^(\t+)\(filled_polygon\n.*?^\1\)\n", "", text, flags=re.M | re.S))


def plot(layer, board=pcb):
    pdf = work / f"{board.stem}-{layer}.pdf"
    holes = "2" if layer.endswith(".Cu") else "0"  # only cut holes out of copper
    subprocess.run([*cli, "pcb", "export", "pdf", str(board), "--output", str(pdf),
                    "--layers", layer, "--mode-single", "--black-and-white",
                    "--drill-shape-opt", holes],
                   check=True, stdout=subprocess.DEVNULL)
    return pdf


def raster(pdf, dpi, *area):
    """Return the plot as a mask: 255 where something is drawn."""
    out = pdf.with_suffix("")
    subprocess.run(["pdftoppm", "-gray", "-singlefile", "-r", str(dpi), *map(str, area),
                    str(pdf), str(out)], check=True)
    return ImageOps.invert(Image.open(f"{out}.pgm").convert("L"))


# Find the board on the page, then pick the resolution and image height
edge_pdf = plot("Edge.Cuts")
page = raster(edge_pdf, 300)
box = page.getbbox()
if box is None:
    sys.exit("Error: no board outline on Edge.Cuts")
if box[0] == 0 or box[1] == 0 or box[2] == page.width or box[3] == page.height:
    sys.exit("Error: the board does not fit on the drawing page")
w, h = box[2] - box[0], box[3] - box[1]
scale = 0.94 * size / max(w, h)
height = next(n for n in (size * 9 // 16, size * 3 // 4, size) if round(h * scale) <= round(0.94 * n))
x = round((box[0] + box[2]) / 2 * scale - size / 2)
y = round((box[1] + box[3]) / 2 * scale - height / 2)
# The board may sit close to the page edge, so only ask for what is on the page
x0, y0 = max(x, 0), max(y, 0)


def mask(layer, board=pcb):
    pdf = edge_pdf if layer == "Edge.Cuts" else plot(layer, board)
    part = raster(pdf, 300 * scale, "-x", x0, "-y", y0, "-W", size - (x0 - x), "-H", height - (y0 - y))
    full = Image.new("L", (size, height))
    full.paste(part, (x0 - x, y0 - y))
    return full


def paint(img, colour, area, opacity=1.0):
    layer = Image.new("RGBA", img.size, colour + (0,))
    layer.putalpha(area.point(lambda v: round(v * opacity)))
    img.alpha_composite(layer)


# Board shape: everything the outline encloses
edge = mask("Edge.Cuts")
outside = edge.point(lambda v: 255 if v > 127 else 0)
ImageDraw.floodfill(outside, (0, 0), 128)
shape = outside.point(lambda v: 0 if v == 128 else 255)
shape = ImageChops.lighter(shape, edge)


def blank():
    img = Image.new("RGBA", (size, height))
    paint(img, BOARD, shape)
    return img


full = {n: mask(n) for n in copper}
tracks = {n: mask(n, no_fill) for n in copper}

for name in copper:
    img = blank()
    paint(img, colour[name], full[name])
    img.save(f"assets/pcb_copper_{name[:-3]}.png")

img = blank()
for name in reversed(copper):
    paint(img, colour[name], full[name], 0.25)
paint(img, SILK_BACK, ImageChops.multiply(mask("B.SilkS"), shape), 0.6)
for name in reversed(copper):
    paint(img, colour[name], tracks[name], 0.75)
paint(img, PAD, ImageChops.multiply(tracks["B.Cu"], mask("B.Mask")), 0.35)
paint(img, PAD, ImageChops.multiply(tracks["F.Cu"], mask("F.Mask")), 0.8)
paint(img, SILK_FRONT, ImageChops.multiply(mask("F.SilkS"), shape))
img.save("assets/pcb_overlay.png")
EOF

# SVG export
$KICAD_CLI pcb export svg "$PCB" \
    --output assets/pcb_stack.svg \
    --layers B.SilkS,B.Cu,F.SilkS,Edge.Cuts,F.Cu \
    --mode-single \
    --page-size-mode 2 \
    --theme documentation

echo "All PCB images generated in assets/"
