import os, sys
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
T = "M148.58,313.7c47.9-20.19,88.82-53.2,123.12-125.16.13-.27-.05-.58-.34-.63,0,0-12.5-2.43-12.5-2.43-1.57-.3-3.170.27-4.18,1.51-22.71,27.86-53.84,65.8-92.7,65.8-25.79,0-35.37-14-35.37-29.48,0-11.79,3.68-20.64,8.84-32.43l29.640-66.34c.8-1.78,2.57-2.930,4.52-2.93,0,0,35.91,0,35.91,0,1.31,0,2.5-.76,3.06-1.94l9.33-19.76c1.06-2.24-.58-4.83-3.06-4.83h-32.47c-2.33,0-3.9-2.39-2.97-4.53,0,0,39.03-89.9,39.03-89.9.13-.3-.09-.64-.42-.64,0,0-35.35,0-35.35,0-1.87,0-3.58.99-4.56,2.59-29.55,48.41-95.43,84.91-149.63,93.44,0,0-9.5,20.78-9.5,20.78-1.02,2.24.61,4.790,3.08,4.79,0,0,24,0,24,0,3.57,0,5.97,3.67,4.54,6.94L12.39,215.93C4.66,233.73-.86,253.31.11,272.91s12.73,38.27,35.63,47.030c45.09,17.26,89.08,3.77,112.84-6.24Z"
# The exact path from Tasquel_t_logo.svg (copied byte for byte below; the line above is not used).
T = open(os.path.join(os.path.dirname(__file__), "t_path.txt")).read().strip()
RIM = open(os.path.join(os.path.dirname(__file__), "rim_path.txt")).read().strip()
BR = "M12,30H96V66H48V377H96V413H12Z M488,30H404V66H452V377H404V413H488Z"

def svg(body, defs=""):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">'
            f'<defs>{defs}</defs>{body}</svg>')

def coin(prefix, ground_top, ground_bottom, oval_top, oval_bottom, rim, mark, scale=1.7, ground=True):
    defs = (f'<linearGradient id="{prefix}g" x1="0" y1="0" x2="0" y2="0.7"><stop offset="0" stop-color="{ground_top}"/><stop offset="1" stop-color="{ground_bottom}"/></linearGradient>'
            f'<linearGradient id="{prefix}o" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{oval_top}"/><stop offset="1" stop-color="{oval_bottom}"/></linearGradient>')
    def place(w, h, dx=0):
        return f'translate({(1024 - w*scale)/2 + dx*scale:.1f},{(1024 - h*scale)/2:.1f}) scale({scale})'
    body = (f'<rect width="1024" height="1024" fill="url(#{prefix}g)"/>' if ground else "")
    body += (f'<g transform="{place(374.72, 408.57)}"><ellipse cx="187.36" cy="204.29" rx="210.3" ry="180.5" transform="rotate(-62.31 187.36 204.29)" fill="url(#{prefix}o)"/></g>'
             f'<g transform="{place(408.04, 443.31)}"><path d="{RIM}" fill="{rim}"/></g>'
             f'<g transform="{place(271.75, 328.23, 16.99)}"><path d="{T}" fill="{mark}"/></g>')
    return body, defs

def tasquel():
    b, d = coin("q", "#373754", "#000000", "#555783", "#373754", "#c9cad3", "#ffffff")
    return b, d

def retro():
    s = 1.55
    defs = ('<linearGradient id="rg" x1="0" y1="0" x2="0" y2="0.7"><stop offset="0" stop-color="#081408"/><stop offset="1" stop-color="#000000"/></linearGradient>'
            '<filter id="glow" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="14"/></filter>')
    br = f'translate({(1024-500*s)/2 + 10*s:.1f},{(1024-443.31*s)/2:.1f}) scale({s})'
    tt = f'translate({(1024-271.75*s)/2 + 16.99*s:.1f},{(1024-328.23*s)/2:.1f}) scale({s})'
    art = f'<g transform="{br}"><path d="{BR}" fill="#33ff33"/></g><g transform="{tt}"><path d="{T}" fill="#33ff33"/></g>'
    body = f'<rect width="1024" height="1024" fill="url(#rg)"/><g filter="url(#glow)" opacity="0.55">{art}</g>{art}'
    return body, defs

CHECK = '<path d="M-20,2 L-6,16 L22,-14" fill="none" stroke="#ffffff" stroke-width="13" stroke-linecap="round" stroke-linejoin="round"/>'
def row(x, y, done, bar_end, ink="#373754"):
    circle = (f'<g transform="translate({x},{y})"><circle r="44" fill="#30d158"/>{CHECK.replace("-20,2","-21,2")}</g>' if done
              else f'<circle cx="{x}" cy="{y}" r="38" fill="none" stroke="#8b8ea6" stroke-width="12"/>')
    bar = f'<rect x="{x+78}" y="{y-15}" width="{bar_end - x - 78}" height="30" rx="15" fill="{ink}" opacity="{0.28 if done else 0.62}"/>'
    return circle + bar

GROUND = ('<linearGradient id="{p}g" x1="0" y1="0" x2="0" y2="0.7"><stop offset="0" stop-color="#3d3d5e"/><stop offset="1" stop-color="#14142a"/></linearGradient>')
PAPER = "#f4f0e6"
LIGHT_T = "#25253c"          # the Light icon's t, darker than its rim
NAVY = "#373754"
GREEN = "#30d158"
RING_INNER, RING_OUTER = "#0b5c22", "#8dffb2"   # the Goal ring: deep inside, bright outside

def check_circle(cx, cy, r):
    k = r / 44
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{GREEN}"/>'
            f'<path d="M{cx-20*k:.1f},{cy+1*k:.1f} L{cx-6*k:.1f},{cy+15*k:.1f} L{cx+21*k:.1f},{cy-14*k:.1f}" fill="none" stroke="#ffffff" stroke-width="{12*k:.1f}" stroke-linecap="round" stroke-linejoin="round"/>')

OVAL_SCALE = 1.12  # the Notepad's oval, a little larger than the logo's for room inside

def oval_point(t, inset=0):
    import math
    a, b = 210.3*1.7*OVAL_SCALE - inset, 180.5*1.7*OVAL_SCALE - inset
    th = math.radians(-62.31)
    return (512 + a*math.cos(t)*math.cos(th) - b*math.sin(t)*math.sin(th),
            512 + a*math.cos(t)*math.sin(th) + b*math.sin(t)*math.cos(th))

def notepad():
    # Tasquel's own oval as the page, three punched holes following its top curve, and a
    # short list, the first row checked. Flat shapes only.
    import math
    defs = GROUND.format(p="n")
    body = '<rect width="1024" height="1024" fill="url(#ng)"/>'
    # The rim: the space between the oval and a smaller one nudged up, so it's thin at the
    # top and thick at the bottom, like the edge of a coin seen from a little above.
    def ellipse(cx, cy, rx, ry):
        th = math.radians(-62.31)
        def pt(t):
            return (cx + rx*math.cos(t)*math.cos(th) - ry*math.sin(t)*math.sin(th),
                    cy + rx*math.cos(t)*math.sin(th) + ry*math.sin(t)*math.cos(th))
        (x0, y0), (x1, y1) = pt(0), pt(math.pi)
        return (f'M{x0:.1f},{y0:.1f} A{rx:.1f},{ry:.1f} -62.31 1 1 {x1:.1f},{y1:.1f} '
                f'A{rx:.1f},{ry:.1f} -62.31 1 1 {x0:.1f},{y0:.1f} Z')
    a, b = 210.3*1.7*OVAL_SCALE, 180.5*1.7*OVAL_SCALE
    rim = ellipse(512, 512, a, b) + " " + ellipse(512, 512 - 14, a - 32, b - 32)
    body += f'<path d="{rim}" fill="{PAPER}" fill-rule="evenodd"/>'
    # Holes 72 in from the edge, about 118 apart along the curve, centered on its top.
    top = math.radians(335.7)
    def arc_to(t0, dist, step):
        t, gone, (x, y) = t0, 0.0, oval_point(t0, 80)
        while gone < dist:
            t += step; nx, ny = oval_point(t, 80); gone += math.hypot(nx - x, ny - y); x, y = nx, ny
        return (x, y)
    for d, step in ((118, -0.0005), (0, 0.0005), (118, 0.0005)):
        x, y = arc_to(top, d, step) if d else oval_point(top, 80)
        body += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="25" fill="{PAPER}"/>'
    rows = [(430, 730, True), (560, 700, False), (690, 630, False)]
    for y, end, done in rows:
        if done:
            body += check_circle(318, y, 46)
        else:
            body += f'<circle cx="318" cy="{y}" r="38" fill="none" stroke="#a3a5bd" stroke-width="15"/>'
        body += f'<rect x="396" y="{y-20}" width="{end-396}" height="40" rx="20" fill="{PAPER}" opacity="{0.35 if done else 0.92}"/>'
    return body, defs

def goal():
    # The app's progress ring, three quarters of the way round from 12 o'clock with round ends
    # over a faint track, the t inside. Like the Notepad's rim, the ring is the space between
    # two circles, the inner one nudged up: thin at the top, thick at the bottom. Its green is a
    # radial gradient from the middle, deep where the ring starts (its inner edge at the bottom)
    # and bright at its outer edge, so the thick lower part shows it most (the user, 2026-12-07:
    # pieces brightening along the arc read as a plain top-to-bottom fade on the phone). A plain
    # one: iOS's icon drawing ignores a gradient's inner circle (`fr`) and a focal point, which
    # put nearly all of the ring in the bright half.
    import math
    defs = GROUND.format(p="g")
    body = '<rect width="1024" height="1024" fill="url(#gg)"/>'
    R, r, d = 344, 240, 32          # outer radius, inner radius, how far up the inner circle sits
    def outer(deg):
        a = math.radians(deg - 90); return 512 + R*math.cos(a), 512 + R*math.sin(a)
    def inner(deg):
        a = math.radians(deg - 90); return 512 + r*math.cos(a), 512 - d + r*math.sin(a)
    track = (f'M512,{512-R} A{R},{R} 0 1 1 512,{512+R} A{R},{R} 0 1 1 512,{512-R} Z '
             f'M512,{512-d-r} A{r},{r} 0 1 1 512,{512-d+r} A{r},{r} 0 1 1 512,{512-d-r} Z')
    body += f'<path d="{track}" fill="{GREEN}" fill-opacity="0.25" fill-rule="evenodd"/>'
    defs += (f'<radialGradient id="ring" gradientUnits="userSpaceOnUse" cx="512" cy="512" r="{R}">'
             f'<stop offset="{(r - d) / R:.3f}" stop-color="{RING_INNER}"/>'
             f'<stop offset="1" stop-color="{RING_OUTER}"/></radialGradient>')
    sweep = 270
    (x0, y0), (x1, y1) = outer(0), outer(sweep)
    (i1x, i1y), (i0x, i0y) = inner(sweep), inner(0)
    band = (f'M{x0:.1f},{y0:.1f} A{R},{R} 0 1 1 {x1:.1f},{y1:.1f} L{i1x:.1f},{i1y:.1f} '
            f'A{r},{r} 0 1 0 {i0x:.1f},{i0y:.1f} Z')
    body += f'<path d="{band}" fill="url(#ring)"/>'
    for deg in (0, sweep):          # round ends, in the same gradient
        (xo, yo), (xi, yi) = outer(deg), inner(deg)
        body += f'<circle cx="{(xo+xi)/2:.1f}" cy="{(yo+yi)/2:.1f}" r="{math.hypot(xo-xi, yo-yi)/2:.1f}" fill="url(#ring)"/>'
    s = 0.95
    body += f'<g transform="translate({512 - 271.75*s/2 + 16.99*s:.1f},{512 - d*0.6 - 328.23*s/2:.1f}) scale({s})"><path d="{T}" fill="#ffffff"/></g>'
    return body, defs

def light():
    return coin("l", "#fbf8f1", "#e8e2d4", "#ecebf5", "#d6d6e8", "#373754", LIGHT_T)

def match():
    tb, td = tasquel(); rb, rd = retro()
    defs = td + rd + ('<clipPath id="tl"><polygon points="0,0 1024,0 0,1024"/></clipPath>'
                      '<clipPath id="br"><polygon points="1024,0 1024,1024 0,1024"/></clipPath>')
    body = f'<g clip-path="url(#tl)">{tb}</g><g clip-path="url(#br)">{rb}</g>'
    body += '<line x1="1024" y1="0" x2="0" y2="1024" stroke="#ffffff" stroke-opacity="0.55" stroke-width="10"/>'
    return body, defs

for name, fn in [("tasquel", tasquel), ("retro", retro), ("notepad", notepad), ("goal", goal), ("light", light), ("match", match)]:
    b, d = fn()
    open(os.path.join(OUT, f"icon-{name}.svg"), "w").write(svg(b, d))
    print(name, len(svg(b, d)))
