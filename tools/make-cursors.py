#!/usr/bin/env python3
"""Draws LoDE's own mouse pointer theme, "Lona": black and white, rounded, with a soft shadow.
Writes Xcursor files (sizes 24, 32, 48, 64, 96) into cursors/Lona. Needs cairocffi and Pillow.
    python3 tools/make-cursors.py
"""
import math, os, struct, shutil
import cairocffi as cairo
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'cursors', 'Lona')
SIZES = [24, 32, 48, 64, 96]
INK, EDGE = (0.114, 0.114, 0.122), (1, 1, 1)

# ---------- shapes, drawn on a 24 x 24 grid (scaled up for bigger sizes)
def arrow(c, x=0, y=0, s=1.0):
    pts = [(4.6, 2.6), (4.6, 19.0), (8.6, 15.4), (11.4, 21.4), (14.2, 20.1), (11.5, 14.3), (16.9, 14.0)]
    c.move_to(x + pts[0][0] * s, y + pts[0][1] * s)
    for px, py in pts[1:]: c.line_to(x + px * s, y + py * s)
    c.close_path()

def rrect(c, x, y, w, h, r):
    r = min(r, w / 2, h / 2)
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    c.close_path()

def beam(c):
    rrect(c, 10.9, 4.0, 2.2, 16.0, 1.1)
    rrect(c, 8.2, 3.0, 7.6, 2.1, 1.05)
    rrect(c, 8.2, 18.9, 7.6, 2.1, 1.05)

def _fingertip(c, cx, cy, r):
    c.arc(cx, cy, r, math.pi, 2 * math.pi)        # a rounded top, drawn left to right

def _palm_and_thumb(c, right_x, left_x):
    # right side of the palm, the wrist, then the thumb sticking out to the left
    c.line_to(right_x, 16.0)
    c.curve_to(right_x, 19.0, 16.0, 21.2, 13.8, 21.2)
    c.line_to(10.6, 21.2)
    c.curve_to(9.4, 21.2, 8.7, 20.6, 8.1, 19.8)
    c.line_to(5.0, 15.9)
    c.curve_to(4.3, 15.0, 4.6, 13.9, 5.4, 13.6)
    c.curve_to(6.1, 13.3, 6.8, 13.6, 7.3, 14.2)
    c.line_to(left_x, 15.0)

def hand(c, fingers='point'):
    """One smooth outline of a hand: pointing, open (grab) or closed (grabbing)."""
    c.new_sub_path()
    if fingers == 'point':
        c.move_to(8.0, 3.7)
        _fingertip(c, 9.3, 3.7, 1.3)                  # index finger, up
        c.line_to(10.6, 10.6)
        _fingertip(c, 11.8, 10.6, 1.2)                # the other fingers, folded
        _fingertip(c, 14.15, 11.3, 1.15)
        _fingertip(c, 16.3, 12.3, 1.0)
        _palm_and_thumb(c, 17.3, 8.0)
    elif fingers == 'open':
        c.move_to(7.6, 6.4)
        _fingertip(c, 8.8, 6.4, 1.2)
        c.line_to(10.0, 5.0)
        _fingertip(c, 11.25, 5.0, 1.25)
        c.line_to(12.5, 5.6)
        _fingertip(c, 13.75, 5.6, 1.25)
        c.line_to(15.0, 7.4)
        _fingertip(c, 16.1, 7.4, 1.1)
        _palm_and_thumb(c, 17.2, 7.6)
    else:  # closed
        c.move_to(7.8, 10.2)
        _fingertip(c, 9.0, 10.2, 1.2)
        _fingertip(c, 11.4, 9.8, 1.2)
        _fingertip(c, 13.8, 10.1, 1.2)
        _fingertip(c, 16.05, 10.9, 1.05)
        _palm_and_thumb(c, 17.1, 7.8)
    c.close_path()

def hand_lines(c, fingers='point'):
    """Short creases between the fingers."""
    lines = {'point': [(10.6, 11.2, 13.4), (13.0, 11.6, 13.8), (15.3, 12.4, 14.2)],
             'open': [(10.0, 6.6, 11.0), (12.5, 6.4, 11.0), (15.0, 7.8, 11.4)],
             'closed': [(10.2, 10.6, 12.4), (12.6, 10.4, 12.4), (15.0, 10.8, 12.6)]}[fingers]
    for x, y0, y1 in lines:
        c.move_to(x, y0); c.line_to(x, y1)

def ring(c, cx, cy, r, w, a0=0, a1=2 * math.pi):
    c.new_sub_path(); c.arc(cx, cy, r + w / 2, a0, a1); c.arc_negative(cx, cy, r - w / 2, a1, a0); c.close_path()

def double_arrow(c, angle):
    c.save(); c.translate(12, 12); c.rotate(angle)
    c.move_to(-9.2, 0); c.line_to(-4.6, -4.4); c.line_to(-4.6, -1.3); c.line_to(4.6, -1.3); c.line_to(4.6, -4.4)
    c.line_to(9.2, 0); c.line_to(4.6, 4.4); c.line_to(4.6, 1.3); c.line_to(-4.6, 1.3); c.line_to(-4.6, 4.4); c.close_path()
    c.restore()

def four_way(c):
    for a in (0, math.pi / 2):
        c.save(); c.translate(12, 12); c.rotate(a)
        c.move_to(-9.6, 0); c.line_to(-6.0, -3.6); c.line_to(-6.0, -1.1); c.line_to(6.0, -1.1); c.line_to(6.0, -3.6)
        c.line_to(9.6, 0); c.line_to(6.0, 3.6); c.line_to(6.0, 1.1); c.line_to(-6.0, 1.1); c.line_to(-6.0, 3.6); c.close_path()
        c.restore()

def cross(c):
    for x, y, w, h in ((11.1, 3.0, 1.8, 6.4), (11.1, 14.6, 1.8, 6.4), (3.0, 11.1, 6.4, 1.8), (14.6, 11.1, 6.4, 1.8)): rrect(c, x, y, w, h, 0.9)
    rrect(c, 11.1, 11.1, 1.8, 1.8, 0.9)

def no(c):
    ring(c, 12, 12, 7.4, 2.4)
    c.save(); c.translate(12, 12); c.rotate(math.pi / 4); rrect(c, -7.6, -1.2, 15.2, 2.4, 1.2); c.restore()

# ---------- drawing one picture: white outline, black shape, soft shadow
def picture(size, draw, extras=None, frame=0):
    s = size / 24.0
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    c = cairo.Context(surf)
    c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.scale(s, s)
    c.set_fill_rule(cairo.FILL_RULE_WINDING)
    draw(c, frame); c.set_source_rgb(*EDGE); c.set_line_width(2.6); c.stroke_preserve(); c.fill(); c.new_path()
    draw(c, frame); c.set_source_rgb(*INK); c.fill(); c.new_path()
    if extras: extras(c, frame)
    surf.flush()
    shape = Image.frombuffer('RGBA', (size, size), bytes(surf.get_data()), 'raw', 'BGRA', 0, 1)  # premultiplied
    # shadow: the shape's alpha, blurred, moved down a little
    a = shape.getchannel('A')
    sh = Image.new('L', (size, size), 0); sh.paste(a, (0, max(1, round(s * 0.8))))
    sh = sh.filter(ImageFilter.GaussianBlur(max(0.8, s * 0.9))).point(lambda v: int(v * 0.38))
    base = Image.merge('RGBA', (Image.new('L', (size, size), 0),) * 3 + (sh,))
    out = Image.alpha_composite(base, unpremultiply(shape))
    return out

def unpremultiply(im):
    px = im.load(); w, h = im.size
    out = Image.new('RGBA', im.size)
    po = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            po[x, y] = (0, 0, 0, 0) if a == 0 else (min(255, r * 255 // a), min(255, g * 255 // a), min(255, b * 255 // a), a)
    return out

# ---------- Xcursor file
def xcursor(path, frames):
    """frames: list of (nominal size, image, xhot, yhot, delay ms)"""
    head, toc = 16, 12 * len(frames)
    chunks, pos = [], head + toc
    tocs = []
    for nom, im, xh, yh, delay in frames:
        w, h = im.size
        data = bytearray()
        for r, g, b, a in im.get_flattened_data() if hasattr(im, 'get_flattened_data') else im.getdata():   # Xcursor wants premultiplied ARGB
            data += struct.pack('<I', (a << 24) | ((r * a // 255) << 16) | ((g * a // 255) << 8) | (b * a // 255))
        chunk = struct.pack('<IIIIIIIII', 36, 0xfffd0002, nom, 1, w, h, xh, yh, delay) + bytes(data)
        tocs.append(struct.pack('<III', 0xfffd0002, nom, pos)); chunks.append(chunk); pos += len(chunk)
    with open(path, 'wb') as f:
        f.write(b'Xcur' + struct.pack('<III', head, 0x10000, len(frames)))
        for t in tocs: f.write(t)
        for ch in chunks: f.write(ch)

def badge(kind):
    def ex(c, fr):
        c.set_source_rgb(*EDGE); c.arc(17.6, 17.6, 4.6, 0, 2 * math.pi); c.fill()
        c.set_source_rgb(*INK); c.arc(17.6, 17.6, 3.6, 0, 2 * math.pi); c.fill()
        c.set_source_rgb(*EDGE); c.set_line_width(1.1)
        if kind == 'help':
            c.arc(17.6, 16.4, 1.2, math.pi, 2.3 * math.pi); c.line_to(17.6, 18.0); c.stroke(); c.arc(17.6, 19.6, 0.55, 0, 2 * math.pi); c.fill()
        elif kind == 'copy':
            c.move_to(15.8, 17.6); c.line_to(19.4, 17.6); c.move_to(17.6, 15.8); c.line_to(17.6, 19.4); c.stroke()
        elif kind == 'link':
            c.move_to(16.0, 19.2); c.line_to(19.0, 16.2); c.move_to(17.0, 16.2); c.line_to(19.0, 16.2); c.line_to(19.0, 18.2); c.stroke()
        elif kind == 'wait':
            c.set_line_width(1.2); a = fr * 2 * math.pi / 12
            c.arc(17.6, 17.6, 2.0, a, a + 4.2); c.stroke()
    return ex

def spinner(c, fr):
    a = fr * 2 * math.pi / 12
    ring(c, 12, 12, 7.0, 3.0, a, a + 2 * math.pi * 0.72)

CURSORS = {
    # file: (draw, extras, hotspot on the 24 grid, animated?, other names)
    'left_ptr': (lambda c, f: arrow(c), None, (4.9, 3.0), False,
                 ['default', 'arrow', 'top_left_arrow', 'left_arrow', 'context-menu', 'right_ptr', 'draft_large', 'draft_small', 'x-cursor', 'X_cursor']),
    'xterm': (lambda c, f: beam(c), None, (12, 12), False, ['text', 'ibeam', 'vertical-text']),
    'hand2': (lambda c, f: hand(c, 'point'), lambda c, f: (c.set_source_rgba(1, 1, 1, 0.5), c.set_line_width(0.6), hand_lines(c, 'point'), c.stroke()), (9.3, 2.5), False,
              ['pointer', 'hand1', 'hand', 'pointing_hand', 'e29285e634086352946a0e7090d73106', '9d800788f1b08800ae810202380a0822']),
    'openhand': (lambda c, f: hand(c, 'open'), lambda c, f: (c.set_source_rgba(1, 1, 1, 0.5), c.set_line_width(0.6), hand_lines(c, 'open'), c.stroke()), (12, 11), False, ['grab', 'dnd-none', '5aca4d189052212118709018842178c0']),
    'closedhand': (lambda c, f: hand(c, 'closed'), lambda c, f: (c.set_source_rgba(1, 1, 1, 0.5), c.set_line_width(0.6), hand_lines(c, 'closed'), c.stroke()), (12, 12), False, ['grabbing', 'dnd-move', '208530c400c041818281048008011002']),
    'watch': (spinner, None, (12, 12), True, ['wait']),
    'left_ptr_watch': (lambda c, f: arrow(c), badge('wait'), (4.9, 3.0), True, ['progress', 'half-busy', '00000000000000020006000e7e9ffc3f', '08e8e1c95fe2fc01f976f1e063a24ccd']),
    'question_arrow': (lambda c, f: arrow(c), badge('help'), (4.9, 3.0), False, ['help', 'whats_this', 'left_ptr_help', 'dnd-ask', 'd9ce0ab605698f320427677b458ad60b', '5c6cd98b3f3ebcb1f9c7f1c204630408']),
    'copy': (lambda c, f: arrow(c), badge('copy'), (4.9, 3.0), False, ['dnd-copy', '1081e37283d90000800003c07f3ef6bf', '6407b0e94181790501fd1e167b474872']),
    'alias': (lambda c, f: arrow(c), badge('link'), (4.9, 3.0), False, ['link', 'dnd-link', '3085a0e285430894940527032f8b26df', '640fb0e74195791501fd1ed57b41487f']),
    'crosshair': (lambda c, f: cross(c), None, (12, 12), False, ['cross', 'tcross', 'cell', 'plus', 'cross_reverse', 'diamond_cross']),
    'crossed_circle': (lambda c, f: no(c), None, (12, 12), False, ['not-allowed', 'no-drop', 'forbidden', 'circle', '03b6e0fcb3499374a867c041f52298f0']),
    'fleur': (lambda c, f: four_way(c), None, (12, 12), False, ['move', 'all-scroll', 'size_all', '4498f0e0c1937ffe01fd06f973665830', '9081237383d90e509aa00f00170e968f']),
    'sb_h_double_arrow': (lambda c, f: double_arrow(c, 0), None, (12, 12), False,
                          ['ew-resize', 'col-resize', 'size_hor', 'h_double_arrow', 'e-resize', 'w-resize', 'right_side', 'left_side', 'split_h', '14fef782d02440884392942c11205230', '028006030e0e7ebffc7f7070c0600140']),
    'sb_v_double_arrow': (lambda c, f: double_arrow(c, math.pi / 2), None, (12, 12), False,
                          ['ns-resize', 'row-resize', 'size_ver', 'v_double_arrow', 'n-resize', 's-resize', 'top_side', 'bottom_side', 'split_v', '2870a09082c103050810ffdffffe0204', '00008160000006810000408080010102']),
    'bd_double_arrow': (lambda c, f: double_arrow(c, math.pi / 4), None, (12, 12), False,
                        ['nwse-resize', 'size_fdiag', 'nw-resize', 'se-resize', 'top_left_corner', 'bottom_right_corner', 'c7088f0f3e6c8088236ef8e1e3e70000']),
    'fd_double_arrow': (lambda c, f: double_arrow(c, -math.pi / 4), None, (12, 12), False,
                        ['nesw-resize', 'size_bdiag', 'ne-resize', 'sw-resize', 'top_right_corner', 'bottom_left_corner', 'fcf1c3c7cd4491d801f1e1c78f100000']),
}

def main():
    if os.path.isdir(OUT): shutil.rmtree(OUT)
    os.makedirs(os.path.join(OUT, 'cursors'))
    with open(os.path.join(OUT, 'index.theme'), 'w') as f:
        f.write('[Icon Theme]\nName=Lona\nComment=The LoDE mouse pointer: black, white and rounded\nInherits=Adwaita\n')
    for name, (draw, extras, (hx, hy), animated, aliases) in CURSORS.items():
        frames = []
        for size in SIZES:
            s = size / 24.0
            for fr in range(12 if animated else 1):
                im = picture(size, draw, extras, fr)
                frames.append((size, im, min(size - 1, round(hx * s)), min(size - 1, round(hy * s)), 60 if animated else 0))
        xcursor(os.path.join(OUT, 'cursors', name), frames)
        for a in aliases:
            os.symlink(name, os.path.join(OUT, 'cursors', a))
    print('wrote', OUT)

if __name__ == '__main__':
    main()
