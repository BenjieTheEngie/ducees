#!/usr/bin/env python3
"""Static checks for the active Duckees store (no Godot binary required)."""
from pathlib import Path
from collections import deque
import math
import re

ROOT = Path(__file__).resolve().parents[1]
errors = []
checks = 0


def check(value, label):
    global checks
    checks += 1
    if not value:
        errors.append(label)


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


def parse_vector(value):
    return tuple(float(x.strip()) for x in value.split(","))


def nodes(text):
    """Return node headers and their property blocks."""
    for match in re.finditer(r"(?m)^\[node ([^\n]+)\]\n([^\[]*)", text):
        yield match.group(1), match.group(2)


def property_vector(block, name, default=None):
    m = re.search(r"(?m)^" + re.escape(name) + r" = Vector3\(([^)]+)\)", block)
    return parse_vector(m.group(1)) if m else default


def check_active_resources():
    paths = [ROOT / p for p in ["project.godot", "level.tscn", "player.gd",
                               "carriage_body.gd", "prototype/shopping_round.gd",
                               "prototype/checkout_zone.gd"]]
    for directory in ["store", "game", "ui", "assets/products", "tests", "network"]:
        paths.extend(p for p in (ROOT / directory).rglob("*") if p.suffix in {".gd", ".tscn"})
    for path in paths:
        check(path.is_file(), f"missing active file: {path.relative_to(ROOT)}")
        if not path.is_file():
            continue
        content = path.read_text(encoding="utf-8")
        refs = re.findall(r'"res://([^"]+)"', content)
        for ref in refs:
            check((ROOT / ref).is_file(), f"{path.relative_to(ROOT)}: missing {ref}")
        if path.suffix != ".tscn":
            continue
        declared_sub = set(re.findall(r'\[sub_resource [^\]]*id="([^"]+)"\]', content))
        declared_ext = set(re.findall(r'\[ext_resource [^\]]*id="([^"]+)"\]', content))
        for value in re.findall(r'SubResource\("([^"]+)"\)', content):
            check(value in declared_sub, f"{path.relative_to(ROOT)}: unknown subresource {value}")
        for value in re.findall(r'ExtResource\("([^"]+)"\)', content):
            check(value in declared_ext, f"{path.relative_to(ROOT)}: unknown external resource {value}")
        seen = set()
        for header, _ in nodes(content):
            name_match = re.search(r'name="([^"]+)"', header)
            parent_match = re.search(r'parent="([^"]+)"', header)
            if not name_match:
                check(False, f"{path.relative_to(ROOT)}: node without name")
                continue
            name = name_match.group(1)
            parent = parent_match.group(1) if parent_match else None
            node_path = "." if parent is None else name if parent == "." else parent + "/" + name
            check(parent is None or parent in seen, f"{path.relative_to(ROOT)}: missing parent {parent}")
            check(node_path not in seen, f"{path.relative_to(ROOT)}: duplicate node {node_path}")
            seen.add(node_path)


def check_layout():
    layout = read("store/DuckeesStoreLayout.tscn")
    stock = read("store/StoreStock.tscn")
    products = list((ROOT / "assets/products").glob("*.tscn"))
    check(len(products) == 24, "24 original product scenes")
    check(len(re.findall(r'\[node name="Egg_\d_\d"', read("assets/products/eggs.tscn"))) == 12, "12 individually modeled eggs")
    check(len(re.findall(r'\[node name="Banana_\d+"', read("assets/products/bananas.tscn"))) == 6, "six bananas in bunch")
    check(len(re.findall(r'instance=ExtResource\("1_shelf"\)', layout)) == 36, "36 shelf units")
    ids = re.findall(r'(?m)^item_id = &"([^"]+)"$', stock)
    check(len(ids) == 24 and len(set(ids)) == 24, "24 unique interactive product IDs")
    check(len(re.findall(r'instance=ExtResource\("p_[^"]+"\)', stock)) >= 300, "stocked product displays")
    game = read("store/StoreGame.tscn")
    check(game.count('instance=ExtResource("1_level")') == 1, "exactly one player level")
    check('game_scene_path = "res://store/StoreGame.tscn"' in read("ui/main_menu.tscn"), "menu targets active store")
    check_walkability(layout, stock, game)


def check_walkability(layout, stock, game):
    # Conservative planar clearance calculation, not a physics or cart test.
    # Shelves use the reconstructed prefab's solid 2.8 x .92 footprint.
    # Include static fixtures whose collision intersects a standing player.
    shape_sizes = {
        shape_id: parse_vector(dim)
        for shape_id, dim in re.findall(r'\[sub_resource type="BoxShape3D" id="([^"]+)"\]\nsize = Vector3\(([^)]+)\)', layout)
    }
    positions = {}
    boxes = []
    circles = []
    for header, block in nodes(layout):
        name = re.search(r'name="([^"]+)"', header).group(1)
        parent_match = re.search(r'parent="([^"]+)"', header)
        parent = parent_match.group(1) if parent_match else None
        node_path = "." if parent is None else name if parent == "." else parent + "/" + name
        local = property_vector(block, "position", (0, 0, 0))
        origin = positions.get(parent, (0, 0, 0))
        world = tuple(a + b for a, b in zip(origin, local))
        positions[node_path] = world
        if 'instance=ExtResource("1_shelf")' in header:
            boxes.append((world[0], world[2], .46, 1.4))
        if 'type="CollisionShape3D"' not in header:
            continue
        match = re.search(r'shape = SubResource\("([^"]+)"\)', block)
        if not match:
            continue
        shape = match.group(1)
        if shape in shape_sizes:
            dx, dy, dz = shape_sizes[shape]
            if world[1] - dy / 2 < 1.95 and world[1] + dy / 2 > .05:
                boxes.append((world[0], world[2], dx / 2, dz / 2))
        elif shape == "ProduceBounds":
            circles.append((world[0], world[2], 2.15))
        elif shape == "StatueBounds":
            circles.append((world[0], world[2], 1.48))

    radius = .5
    step = .25
    min_x, max_x = -19.5, 19.5
    min_z, max_z = -27.25, 13.0
    nx, nz = int((max_x - min_x) / step) + 1, int((max_z - min_z) / step) + 1

    def point(cell):
        return min_x + cell[0] * step, min_z + cell[1] * step

    def cell(x, z):
        return round((x - min_x) / step), round((z - min_z) / step)

    def clear(x, z):
        for cx, cz, hx, hz in boxes:
            dx, dz = max(abs(x - cx) - hx, 0), max(abs(z - cz) - hz, 0)
            if dx * dx + dz * dz < radius * radius:
                return False
        return all((x - cx) ** 2 + (z - cz) ** 2 >= (r + radius) ** 2 for cx, cz, r in circles)

    walkable = {(ix, iz) for ix in range(nx) for iz in range(nz) if clear(*point((ix, iz)))}
    spawn = cell(6, 10)
    check(spawn in walkable, "entrance spawn clear")
    visited = set()
    queue = deque([spawn]) if spawn in walkable else deque()
    while queue:
        item = queue.popleft()
        if item in visited:
            continue
        visited.add(item)
        x, z = item
        for next_item in [(x+1,z), (x-1,z), (x,z+1), (x,z-1)]:
            if next_item in walkable and next_item not in visited:
                queue.append(next_item)
    for content in [stock, game]:
        for header, block in nodes(content):
            if 'instance=ExtResource("1_pickup")' not in header and not re.search(r'name="Checkout(?:One|Two)" type="Area3D"', header):
                continue
            name = re.search(r'name="([^"]+)"', header).group(1)
            x, _, z = property_vector(block, "position")
            target = cell(x, z)
            # Grid sampling uses a 25cm step, so check the actual center too.
            check(clear(x, z), f"{name}: trigger center has player clearance")
            check(target in visited, f"{name}: reachable from entrance on planar grid")
    print(f"Planar walkability: {len(visited)} connected cells (not a cart physics test).")


if __name__ == "__main__":
    check_active_resources()
    check_layout()
    print(f"Static validation: {checks - len(errors)}/{checks} checks passed")
    for error in errors:
        print("FAIL:", error)
    raise SystemExit(1 if errors else 0)
