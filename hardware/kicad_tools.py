#!/usr/bin/env python3
# Helpers for the per-board KiCad projects.
#
# The system project (system/) holds the block diagram: one sheet per board,
# wired together like the real cables. Each board project (coil-module/,
# controller/) opens the same board sheet file as its root, so its PCB only
# gets that board's components. KiCad stores references per project inside the
# sheet files; `sync` copies them from the system project, so a part has the
# same reference in both (the coil module uses Module 1's references).
#
#   python3 kicad_tools.py sync
#       Run after annotating in the system project (annotate only there).
#   python3 kicad_tools.py perfboard <board.kicad_pcb> EKB11|EKB12
#       Creates an empty perfboard: outline, plated holes (footprint PB1),
#       M2.5 mounting holes, grid origin on a hole, and a .kicad_dru rule so DRC
#       ignores parts and tracks on top of the holes. Refuses to overwrite.
#       Needs KiCad's Python (pcbnew).
import json
import sys
from pathlib import Path

HW = Path(__file__).resolve().parent
SYSTEM = HW / "system" / "system.kicad_sch"
SYSTEM_PROJECT = "system"

# folder, project name, sheet name of the instance in the system project
BOARDS = [
    ("coil-module", "coil_module", "Module 1"),
    ("controller", "controller", "Controller"),
]


def block_end(text, start):
    depth = 0
    in_str = False
    i = start
    while i < len(text):
        c = text[i]
        if in_str:
            if c == "\\":
                i += 1
            elif c == '"':
                in_str = False
        elif c == '"':
            in_str = True
        elif c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    raise ValueError("unbalanced s-expression")


def blocks(text, head):
    out = []
    i = text.find(head)
    while i != -1:
        if text[i + len(head)] in " \t\n\r)":
            out.append((i, block_end(text, i)))
        i = text.find(head, i + 1)
    return out


def first_string(block, key):
    i = block.find(f'({key} "')
    return None if i == -1 else block[i:].split('"')[1]


def sub_sheet_files(path):
    text = path.read_text()
    out = []
    for s, e in blocks(text, "(sheet"):
        f = text[s:e].split('"Sheetfile" "')[1].split('"')[0] if '"Sheetfile"' in text[s:e] else None
        if f:
            out.append((path.parent / f).resolve())
    return out


def sheet_tree(root):
    seen = []
    todo = [root.resolve()]
    while todo:
        p = todo.pop()
        if p in seen:
            continue
        seen.append(p)
        todo.extend(sub_sheet_files(p))
    return seen


def convert_instances(inst, prefix, new_root, project):
    """Rewrite one (instances ...) block: add a `project` entry for every
    system path under `prefix`, rebased on the board root."""
    sys_proj = None
    for s, e in blocks(inst, "(project"):
        if first_string(inst[s:e], "project") == SYSTEM_PROJECT:
            sys_proj = inst[s:e]
    if sys_proj is None:
        return inst
    paths = []
    for s, e in blocks(sys_proj, "(path"):
        b = sys_proj[s:e]
        p = first_string(b, "path")
        if p == prefix or p.startswith(prefix + "/"):
            paths.append(b.replace(f'"{p}"', f'"/{new_root}{p[len(prefix):]}"', 1))
    for s, e in reversed(blocks(inst, "(project")):
        if first_string(inst[s:e], "project") == project:
            inst = inst[:s].rstrip() + inst[e:]
    if not paths:
        return inst
    entry = f'(project "{project}"\n\t\t\t\t' + "\n\t\t\t\t".join(paths) + "\n\t\t\t)"
    end = inst.rstrip().rfind(")")
    return inst[:end].rstrip() + "\n\t\t\t" + entry + "\n\t\t" + inst[end:]


def ensure_root_sheet_instances(text):
    if "(sheet_instances" in text:
        return text
    end = text.rstrip().rfind(")")
    return text[:end] + '\t(sheet_instances\n\t\t(path "/"\n\t\t\t(page "1")\n\t\t)\n\t)\n' + text[end:]


def write_project(folder, name, root_uuid):
    pro_path = folder / f"{name}.kicad_pro"
    pro = json.loads((HW / "system" / "system.kicad_pro").read_text())
    if pro_path.exists():
        pro = json.loads(pro_path.read_text())
    pro["meta"]["filename"] = f"{name}.kicad_pro"
    pro["sheets"] = [[root_uuid, "Root"]]
    pro["schematic"]["top_level_sheets"] = [{"filename": f"{name}.kicad_sch", "name": "Root", "uuid": root_uuid}]
    pro_path.write_text(json.dumps(pro, indent=2) + "\n")
    lib = folder / "sym-lib-table"
    lib.write_text((HW / "system" / "sym-lib-table").read_text())


def sync():
    system = SYSTEM.read_text()
    sys_root = first_string(system, "uuid")
    sheets = {}
    for s, e in blocks(system, "(sheet"):
        b = system[s:e]
        if '"Sheetname"' in b:
            sheets[b.split('"Sheetname" "')[1].split('"')[0]] = (first_string(b, "uuid"),
                                                                  b.split('"Sheetfile" "')[1].split('"')[0])
    for folder, name, sheet_name in BOARDS:
        if sheet_name not in sheets:
            print(f"{folder}: no sheet named '{sheet_name}' in the system schematic, skipped")
            continue
        sheet_uuid, sheet_file = sheets[sheet_name]
        root_file = (SYSTEM.parent / sheet_file).resolve()
        if root_file != (HW / folder / f"{name}.kicad_sch").resolve():
            print(f"{folder}: '{sheet_name}' points to {sheet_file}, expected {name}.kicad_sch, skipped")
            continue
        prefix = f"/{sys_root}/{sheet_uuid}"
        root_text = root_file.read_text()
        board_root = first_string(root_text, "uuid")
        for f in sheet_tree(root_file):
            text = f.read_text()
            text = text.replace("\r\n", "\n")
            spans = blocks(text, "(instances")
            for s, e in reversed(spans):
                text = text[:s] + convert_instances(text[s:e], prefix, board_root, name) + text[e:]
            if f == root_file:
                text = ensure_root_sheet_instances(text)
            f.write_text(text)
        write_project(HW / folder, name, board_root)
        print(f"{folder}: references synced from '{sheet_name}'")


DRU = """(version 1)
# The perfboard holes (footprint PB1) are part of the bought board: parts and
# solder traces sit on top of them by design.
(rule "Perfboard holes"
\t(severity ignore)
\t(condition "A.memberOfFootprint('PB1') || B.memberOfFootprint('PB1')")
\t(constraint clearance (min 0mm))
\t(constraint edge_clearance (min 0mm))
\t(constraint hole_clearance (min 0mm))
\t(constraint hole_to_hole (min 0mm))
\t(constraint physical_clearance (min 0mm))
\t(constraint physical_hole_clearance (min 0mm)))
"""
# DRC checks that are not rule based and only fire because of the perfboard holes
IGNORED_CHECKS = ("holes_co_located", "npth_inside_courtyard", "solder_mask_bridge")


# Board data. EKB11 from Electrokit's drawing (exp-70x90.pdf); EKB12 has no
# drawing, so it assumes the same layout (measure a real board).
BOARDS_PERF = {
    "EKB11": dict(width=90.2, height=69.8, cols=31, rows=26, corner=2.5, mount="MountingHole_2.5mm",
                  mount_dx=85.1, mount_dy=64.8),
    "EKB12": dict(width=120.0, height=80.0, cols=43, rows=30, corner=2.5, mount="MountingHole_3mm",
                  mount_dx=115.0, mount_dy=75.0),
}
PAD = 1.8          # round solder pad diameter (from the EKB11 drawing)
DRILL = 1.0
EDGE_PAD = (3.7, 1.8)   # oblong pads along the short edges, one per row except the corner rows
RAIL_W = 1.0            # power rails along the long edges


def perfboard(path, kind):
    """Empty perfboard as bought: outline with rounded corners, footprint PB1
    with one plated hole and solder pad per grid point, the oblong edge pads,
    the two power rails, four mounting holes, grid origin on a hole, and DRC
    settings so that parts and solder traces on top of the perfboard pads are
    not reported. The pads carry no net: a solder trace drawn over them is what
    connects them, as on the real board."""
    import pcbnew as P
    k = BOARDS_PERF[kind]
    path = Path(path)
    if path.exists():
        sys.exit(f"{path} exists, not overwritten")
    mm = P.FromMM
    pitch = 2.54
    bx, by = 100.0, 100.0
    W, H, cols, rows = k["width"], k["height"], k["cols"], k["rows"]
    x0 = bx + (W - (cols - 1) * pitch) / 2
    y0 = by + (H - (rows - 1) * pitch) / 2
    b = P.BOARD()
    b.SetLayerName(P.F_Cu, "F.Wires")
    b.SetLayerName(P.B_Cu, "B.Solder")
    ds = b.GetDesignSettings()
    ds.SetGridOrigin(P.VECTOR2I(mm(x0), mm(y0)))
    ds.SetAuxOrigin(P.VECTOR2I(mm(x0), mm(y0)))
    edge = P.PCB_SHAPE(b)
    edge.SetShape(P.SHAPE_T_RECT)
    edge.SetStart(P.VECTOR2I(mm(bx), mm(by)))
    edge.SetEnd(P.VECTOR2I(mm(bx + W), mm(by + H)))
    edge.SetCornerRadius(mm(k["corner"]))
    edge.SetLayer(P.Edge_Cuts)
    edge.SetWidth(mm(0.1))
    b.Add(edge)
    holes = [P.FootprintLoad("/usr/share/kicad/footprints/MountingHole.pretty", k["mount"]) for _ in range(4)]
    pb = P.FOOTPRINT(b)
    pb.SetReference("PB1")
    pb.SetValue(f"{kind} perfboard {cols}x{rows}")
    pb.SetBoardOnly(True)
    pb.SetExcludedFromBOM(True)
    pb.SetExcludedFromPosFiles(True)

    def pad(x, y, size, shape, drill=None, layers=None):
        p = P.PAD(pb)
        p.SetNumber("")
        p.SetAttribute(P.PAD_ATTRIB_PTH if drill else P.PAD_ATTRIB_SMD)
        p.SetShape(P.PADSTACK.ALL_LAYERS, shape)
        p.SetSize(P.PADSTACK.ALL_LAYERS, P.VECTOR2I(mm(size[0]), mm(size[1])))
        if drill:
            p.SetDrillSize(P.VECTOR2I(mm(drill), mm(drill)))
            p.SetLayerSet(P.PAD.PTHMask())
        else:
            p.SetLayerSet(layers)
        p.SetPosition(P.VECTOR2I(mm(x), mm(y)))
        pb.Add(p)

    for i in range(cols):
        for j in range(rows):
            pad(x0 + i * pitch, y0 + j * pitch, (PAD, PAD), P.PAD_SHAPE_CIRCLE, DRILL)
    top = P.LSET(); top.AddLayer(P.F_Cu); top.AddLayer(P.F_Mask)
    bot = P.LSET(); bot.AddLayer(P.B_Cu); bot.AddLayer(P.B_Mask)
    ew, eh = EDGE_PAD
    for j in range(1, rows - 1):
        for x in (bx + 0.25 + ew / 2, bx + W - 0.25 - ew / 2):
            for ls in (top, bot):
                pad(x, y0 + j * pitch, (ew, eh), P.PAD_SHAPE_OVAL, layers=ls)
    rx0, rx1 = x0 - 1.2, x0 + (cols - 1) * pitch + 1.2
    for y in (by + 1.05, by + H - 1.05):
        for ls in (top, bot):
            pad((rx0 + rx1) / 2, y, (rx1 - rx0, RAIL_W), P.PAD_SHAPE_RECT, layers=ls)
    b.Add(pb)
    pb.SetLocked(True)
    cx, cy = bx + W / 2, by + H / 2
    dx, dy = k["mount_dx"] / 2, k["mount_dy"] / 2
    for n, (f, (x, y)) in enumerate(zip(holes, [(cx - dx, cy - dy), (cx + dx, cy - dy),
                                                (cx - dx, cy + dy), (cx + dx, cy + dy)]), 1):
        f.SetReference(f"H{n}")
        f.SetValue(k["mount"].split("_")[-1])
        try:
            f.Reference().SetVisible(False)
        except Exception:
            pass
        f.SetPosition(P.VECTOR2I(mm(x), mm(y)))
        f.SetBoardOnly(True)
        f.SetExcludedFromBOM(True)
        b.Add(f)
        f.SetLocked(True)
    P.SaveBoard(str(path), b)
    path.with_suffix(".kicad_dru").write_text(DRU)
    pro = path.with_suffix(".kicad_pro")
    if pro.exists():
        cfg = json.loads(pro.read_text())
        sev = cfg.setdefault("board", {}).setdefault("design_settings", {}).setdefault("rule_severities", {})
        for c in IGNORED_CHECKS:
            sev[c] = "ignore"
        pro.write_text(json.dumps(cfg, indent=2) + "\n")
    print(f"{path}: {kind}, {cols} x {rows} plated holes on {W} x {H} mm")


if __name__ == "__main__":
    if len(sys.argv) >= 2 and sys.argv[1] == "sync":
        sync()
    elif len(sys.argv) == 4 and sys.argv[1] == "perfboard":
        perfboard(sys.argv[2], sys.argv[3])
    else:
        sys.exit("usage: kicad_tools.py sync | perfboard <pcb> <w> <h> <cols> <rows>")
