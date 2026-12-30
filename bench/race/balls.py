"""A ball for each language, as quick as it was measured: balls.py RACE [RACE …] OUT.gif

RACE is what the program of the race prints. With two of them, made with two versions of Zig, the faster one counts. C and C++ are
one, and there the faster one counts, too. Two of the six tasks are draws. Needs Pillow, ffmpeg and a Mac's fonts."""
import subprocess, sys
from PIL import Image, ImageDraw, ImageFont
*files, out = sys.argv[1:]
R = [{l.split("\t")[0]: [None if v == "-" else float(v) for v in l.split("\t")[1:7]] for l in open(f)} for f in files]
TASKS = [("find text in 1 MB", "Find 10 characters in 1 MB of text", "each language's own library"),
         ("order, 4-32 bytes, mixed", "Put pairs of short strings in order", "each language's own library"),
         ("pow of 4096 numbers", "pow(x, y) of 4096 numbers", "each language's own library"),
         ("sum a 1 MB list, mixed", "Sum the numbers in 1 MB of text", "the same loop in each"),
         ("quicksort 20000 ints", "Quicksort 20,000 ints", "the same code in each: a draw"),
         ("hash 1 MB", "Hash 1 MB", "the same loop in each: a draw")]
W, H, S, FPS, SECONDS, CROSS = 960, 540, 2, 20, 3.6, 0.55
INK, DIM, BACK, LINE = "#e8e6e3", "#8f8b86", "#17171a", "#2c2c31"
COLOR = {"Wyve": "#ffb000", "C / C++": "#6aa5ff", "Rust": "#e0704a", "Zig": "#7fd07f"}
font = lambda size, bold=False: ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", size * S, index=1 if bold else 0)
BIG, MID, SMALL, TINY = font(30, True), font(22, True), font(18), font(14)
def times(task):
    a = [r[task] for r in R]; best = lambda *v: min(x for x in v if x is not None)
    return {"Wyve": a[0][1], "C / C++": best(a[0][0], a[0][2]), "Rust": a[0][3], "Zig": best(*(x[5] for x in a))}
say = lambda us: f"{us / 1000:.2f} ms" if us >= 1000 else f"{us:.0f} µs" if us >= 100 else f"{us:.1f} µs"
cmd = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-filter_complex",
       "split[a][b];[a]palettegen=max_colors=64:stats_mode=full[p];[b][p]paletteuse=dither=none:diff_mode=rectangle", out]
pipe = subprocess.Popen(cmd, stdin=subprocess.PIPE)
LEFT, RIGHT, TOP, STEP = 150, 790, 170, 78
for k, (task, title, how) in enumerate(TASKS):
    t = times(task); fastest = min(t.values())
    base = Image.new("RGB", (W * S, H * S), BACK); d = ImageDraw.Draw(base)
    d.text((40 * S, 34 * S), title, font=BIG, fill=INK); d.text((40 * S, 76 * S), how, font=SMALL, fill=DIM)
    for i in range(len(TASKS)): d.ellipse([((W - 40 - (len(TASKS) - i) * 18) + x) * S if j % 2 == 0 else (50 + x) * S for j, x in enumerate((0, 0, 8, 8))], fill=INK if i == k else LINE)
    for i, (name, us) in enumerate(t.items()):
        y = TOP + i * STEP; d.text((40 * S, y * S), name, font=MID, fill=COLOR[name], anchor="lm")
        d.line([LEFT * S, y * S, RIGHT * S, y * S], fill=LINE, width=3 * S); d.text(((W - 40) * S, y * S), say(us), font=MID, fill=INK, anchor="rm")
    d.text((40 * S, (H - 34) * S), "Apple M4 Pro, median of 25 runs. Zig: the faster of 0.15.2 and 0.17.1, ReleaseFast. C -O3, Rust opt-level 3.", font=TINY, fill=DIM, anchor="lm")
    for f in range(int(SECONDS * FPS)):
        im = base.copy(); d = ImageDraw.Draw(im)
        for i, (name, us) in enumerate(t.items()):
            far = f / FPS / (CROSS * us / fastest) % 2; at = far if far <= 1 else 2 - far
            x, y, r = LEFT + 14 + at * (RIGHT - LEFT - 28), TOP + i * STEP, 14; d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=COLOR[name])
        pipe.stdin.write(im.resize((W, H), Image.LANCZOS).tobytes())
    print(task, {n: round(us / t["Wyve"], 2) for n, us in t.items()})
pipe.stdin.close(); sys.exit(pipe.wait())
