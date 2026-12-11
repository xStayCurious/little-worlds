#!/usr/bin/env python3
"""Generates content/core/sets/characters.tres (T10): the two initial characters from data only.

Run after gen_art.py, from the repo root:  python3 art-src/characters/gen_content.py
A character is a table row below (skin, hair, eyes colours, hairstyle); everything else is shared. Joints are the
rig's rest layout (see scripts/character/part_layout.gd); a different body proportion is a different joints table.
"""
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
LAYOUT = json.load(open(os.path.join(HERE, "layout.json")))
RIG_PARTS = ["hip", "torso", "neck", "head", "hair_back", "hair_front", "eyes", "mouth", "arm_upper_l", "arm_lower_l", "hand_l",
             "arm_upper_r", "arm_lower_r", "hand_r", "leg_upper_l", "leg_lower_l", "foot_l", "leg_upper_r", "leg_lower_r", "foot_r"]
TEX_OF = {"hip": "hip", "torso": "torso", "neck": "neck", "head": "head", "mouth": "mouth_neutral", "eyes": "eyes_neutral"}
for side in "lr":
    TEX_OF.update({"arm_upper_" + side: "arm_upper", "arm_lower_" + side: "arm_lower", "hand_" + side: "hand",
                   "leg_upper_" + side: "leg_upper", "leg_lower_" + side: "leg_lower", "foot_" + side: "foot"})
JOINTS = {"hip": (0, -96), "torso": (0, -8), "neck": (0, -84), "head": (0, -18),
          "hair_back": (0, 0), "hair_front": (0, 0), "eyes": (0, 0), "mouth": (0, 0),
          "arm_upper_l": (-44, -76), "arm_upper_r": (44, -76), "arm_lower_l": (0, 40), "arm_lower_r": (0, 40),
          "hand_l": (0, 36), "hand_r": (0, 36), "leg_upper_l": (-20, 12), "leg_upper_r": (20, 12),
          "leg_lower_l": (0, 44), "leg_lower_r": (0, 44), "foot_l": (0, 26), "foot_r": (0, 26)}
CHARACTERS = [  # id, skin, hair, eyes, hairstyle
    ("juniper", "#8A5A3C", "#2E2A3A", "#6B4226", "puffs"),
    ("theo", "#F0BE9C", "#C7683A", "#4A9AAE", "swoop"),
    ("kid", "#D9A47F", "#5A4632", "#5B7C99", "bob"),  # template for player-made characters (appearance overrides the look)
]
EXPRESSIONS = ["neutral", "happy", "surprised", "sleepy", "blink"]  # blink = eyes swap only, mouth stays neutral


def color(h):
    return "Color(%.4f, %.4f, %.4f, 1)" % tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


ext, sub, n = {}, [], 0


def res(kind, path):
    key = (kind, path)
    if key not in ext:
        ext[key] = "%d_%s" % (len(ext) + 1, os.path.basename(path).split(".")[0])
    return 'ExtResource("%s")' % ext[key]


def script(name):
    return res("Script", "res://scripts/content/%s.gd" % name)


def tex(name):
    return res("Texture2D", "res://assets/core/characters/%s/%s.svg" % (LAYOUT[name][0], name))


def add(script_name, **fields):
    global n
    n += 1
    body = '[sub_resource type="Resource" id="R%d"]\nscript = %s\n' % (n, script(script_name))
    body += "".join("%s = %s\n" % kv for kv in fields.items())
    sub.append(body)
    return 'SubResource("R%d")' % n


def build():
    expr = {e: add("expression_set", eyes=tex("eyes_" + e), mouth=tex("mouth_" + ("neutral" if e == "blink" else e))) for e in EXPRESSIONS}
    chars = []
    for cid, skin, hair, eyes, style in CHARACTERS:
        tex_of = dict(TEX_OF, hair_back="hair_%s_back" % style, hair_front="hair_%s_front" % style)
        parts = ",\n".join('&"%s": %s' % (p, tex(tex_of[p])) for p in sorted(RIG_PARTS))
        joints = ",\n".join('&"%s": Vector2(%d, %d)' % (p, *JOINTS[p]) for p in sorted(RIG_PARTS))
        chars.append(add(
            "character_def",
            body_shape='&"child"',
            parts="Dictionary[StringName, Texture2D]({\n%s\n})" % parts,
            joints="Dictionary[StringName, Vector2]({\n%s\n})" % joints,
            palette="Dictionary[StringName, Color]({\n&\"skin\": %s,\n&\"hair\": %s,\n&\"eyes\": %s\n})" % (color(skin), color(hair), color(eyes)),
            expressions="Dictionary[StringName, ExpressionSet]({\n%s\n})" % ",\n".join('&"%s": %s' % (e, expr[e]) for e in EXPRESSIONS),
            id='&"core:%s"' % cid, tags='PackedStringArray("character")', material='&"soft"',
            pivot="Vector2(0, 0)", hitbox="Rect2(-60, -334, 120, 334)",
            capabilities="Array[%s]([%s])" % (script("capability"), add("draggable_cap"))))
    final = "Array[%s]([%s])" % (script("character_def"), ", ".join(chars))
    set_script = script("def_set")
    head = '[gd_resource type="Resource" script_class="DefSet" format=3]\n\n'
    head += "".join('[ext_resource type="%s" path="%s" id="%s"]\n' % (k, p, i) for (k, p), i in ext.items())
    return head + "\n" + "\n".join(sub) + "\n[resource]\nscript = %s\ncharacters = %s\n" % (set_script, final)


open(os.path.join(ROOT, "content/core/sets/characters.tres"), "w").write(build())
print("wrote characters.tres")
