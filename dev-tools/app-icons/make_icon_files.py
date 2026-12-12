# Writes the Notepad, Goal and Light Icon Composer files and Settings' pictures into the app.
import json, os, re, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
APP = sys.argv[1]                      # the app's Tasquel folder
src = open(os.path.join(HERE, "make_svgs.py")).read()
ns = {"__file__": os.path.join(HERE, "make_svgs.py")}
sys_argv = sys.argv; sys.argv = ["x", os.path.join(HERE, "svg")]
exec(src[:src.index("for name, fn in")], ns)
sys.argv = sys_argv
svg = ns["svg"]

def p3(hexcolor, alpha=1.0):
    # sRGB hex → Icon Composer's display-p3 string.
    def lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    def enc(c): return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    r, g, b = (lin(int(hexcolor[i:i + 2], 16) / 255) for i in (1, 3, 5))
    m = ((0.8225, 0.1774, 0.0), (0.0332, 0.9669, 0.0), (0.0171, 0.0724, 0.9108))
    out = [enc(min(1, max(0, m[i][0] * r + m[i][1] * g + m[i][2] * b))) for i in range(3)]
    return "display-p3:" + ",".join(f"{v:.5f}" for v in out + [alpha])

def gradient(top, bottom, stop_y=0.7):
    return {"linear-gradient": [top, bottom],
            "orientation": {"start": {"x": 0.5, "y": 0}, "stop": {"x": 0.5, "y": stop_y}}}

def layer(name, glass, fill=None, dark_fill=None):
    d = {"glass": glass, "image-name": f"{name}.svg", "name": name,
         "position": {"scale": 1, "translation-in-points": [0, 0]}}
    # A dark fill keeps a light layer light in the Dark home screen look: without one, iOS
    # darkened the Notepad's cream rim and the Goal's white t until they all but vanished.
    specs = ([{"value": fill}] if fill is not None else []) + ([{"appearance": "dark", "value": dark_fill}] if dark_fill else [])
    if specs:
        d["fill-specializations"] = specs
    return d

def group(layers, scale=1, shadow=0.25, see_through=True):
    return {"blur-material": 0.5, "hidden": False, "layers": layers, "lighting": "combined",
            "name": "layers", "position": {"scale": scale, "translation-in-points": [0, 0]},
            "shadow": {"kind": "layer-color", "opacity": shadow}, "specular": False,
            "translucency": {"enabled": see_through, "value": 0.5}}

PLATFORMS = {"circles": ["watchOS"], "squares": "shared"}
NAVY_GROUND = gradient(p3("#3d3d5e"), p3("#14142a"))
# The background in both looks: with only a plain fill, iOS's Dark home screen look put its own
# near-black behind the Notepad and the Goal (the user, on the phone, 2026-12-07). A list per
# look, and no plain "fill" beside it: with one, iOS took that and ignored the list's dark entry.
NAVY_BOTH = [{"value": NAVY_GROUND}, {"appearance": "dark", "value": NAVY_GROUND}]

def write_icon(name, doc, assets):
    folder = os.path.join(APP, f"{name}.icon")
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(os.path.join(folder, "Assets"))
    for file, text in assets.items():
        open(os.path.join(folder, "Assets", file), "w").write(text)
    json.dump(doc, open(os.path.join(folder, "icon.json"), "w"), indent=2)
    print("wrote", folder, sorted(assets))

def without_ground(body):
    return re.sub(r'^<rect width="1024" height="1024" fill="url\(#[a-z]+\)"/>', "", body)

# Notepad: the page (rim and holes) and the list over it.
body, _ = ns["notepad"]()
body = without_ground(body)
rim = re.match(r'<path [^>]*fill-rule="evenodd"/>', body).group(0)
holes = "".join(re.findall(r'<circle [^>]*r="25" [^>]*/>', body))
rows = body[len(rim):].replace(holes, "")
write_icon("AppIconNotepad",
           {"fill-specializations": NAVY_BOTH, "groups": [group([layer("Notepad_list", False), layer("Notepad_page", False, dark_fill={"solid": p3(ns["PAPER"])})])],
            "supported-platforms": PLATFORMS},
           {"Notepad_page.svg": svg(rim + holes), "Notepad_list.svg": svg(rows)})

# Goal: the t, the ring's arc and its track.
body, goal_defs = ns["goal"]()
body = without_ground(body)
ring_gradient = re.search(r'<radialGradient id="ring".*?</radialGradient>', goal_defs).group(0)
track = re.match(r'<path [^>]*fill-rule="evenodd"/>', body).group(0)
t = re.search(r'<g transform=[^>]*><path d="[^"]*" fill="#ffffff"/></g>', body).group(0)
ring = body[len(track):].replace(t, "")
write_icon("AppIconGoal",
           {"fill-specializations": NAVY_BOTH,
            "groups": [group([layer("Goal_t", True, dark_fill={"solid": "extended-gray:1.00000,1.00000"}), layer("Goal_ring", False), layer("Goal_track", False)],
                              # Opaque: seen through, the navy dulled the ring's gradient to a fade.
                              see_through=False)],
            "supported-platforms": PLATFORMS},
           {"Goal_t.svg": svg(t), "Goal_ring.svg": svg(ring, ring_gradient), "Goal_track.svg": svg(track)})

# Light: the Tasquel icon's own three layers, a navy t and rim on a pale coin over cream, in
# both home screen looks (the user, 2026-12-07: with the Tasquel icon's own dark colors in the
# Dark look, picking Light changed nothing there).
base = os.path.join(APP, "AppIcon.icon")
main = json.load(open(os.path.join(base, "icon.json")))
light = json.loads(json.dumps(main))
cream = gradient(p3("#fbf8f1"), p3("#e8e2d4"))
# The t solid and dark (the user, 2026-12-07: "the 't' in the light icon should be darker"): the
# group's see-through let the pale coin through, the t fading to gray at its foot.
LIGHT_T = ns["LIGHT_T"]
light["groups"][0]["translucency"] = {"enabled": False, "value": 0.5}
light.pop("fill")
light["fill-specializations"] = [{"value": cream}, {"appearance": "dark", "value": cream}]
for lay in light["groups"][0]["layers"]:
    if lay["name"] == "Tasquel_t_logo":
        value = {"solid": p3(LIGHT_T)}
        lay["blend-mode-specializations"] = [{"value": "normal"}, {"appearance": "dark", "value": "normal"}]
    elif lay["name"] == "Tasquel_t_border":
        value = {"solid": p3("#373754")}
    else:
        value = gradient(p3("#ecebf5"), p3("#d6d6e8"))
    lay["fill-specializations"] = [{"value": value}, {"appearance": "dark", "value": value}]
    # The light look's opacities too (the Tasquel icon's dark ones differ).
    if "opacity-specializations" in lay:
        plain = next((s["value"] for s in lay["opacity-specializations"] if "appearance" not in s), 1)
        lay["opacity-specializations"] = [{"value": plain}, {"appearance": "dark", "value": plain}]
write_icon("AppIconLight", light,
           {f: open(os.path.join(base, "Assets", f)).read() for f in os.listdir(os.path.join(base, "Assets"))})

# Settings' pictures: the flat drawings, 180 px (a 40 pt row at 3x and a little more).
catalog = os.path.join(APP, "Assets.xcassets")
for choice, drawing in [("MatchTheme", "match"), ("Tasquel", "tasquel"), ("Retro", "retro"),
                        ("Notepad", "notepad"), ("Goal", "goal"), ("Light", "light")]:
    png = os.path.join(HERE, "pictures", f"icon-{drawing}.svg.png")
    assert os.path.exists(png), png
    folder = os.path.join(catalog, f"AppIconPicture{choice}.imageset")
    shutil.rmtree(folder, ignore_errors=True); os.makedirs(folder)
    shutil.copy(png, os.path.join(folder, f"AppIconPicture{choice}.png"))
    json.dump({"images": [{"filename": f"AppIconPicture{choice}.png", "idiom": "universal"}],
               "info": {"author": "xcode", "version": 1}}, open(os.path.join(folder, "Contents.json"), "w"), indent=2)
    print("picture", choice)
