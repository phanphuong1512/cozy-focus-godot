# /// script
# requires-python = ">=3.11.5,<3.15"
# dependencies = ["graphifyy==0.9.133"]
# ///
"""Build graphify-out/ for this Godot project: `uv run tools/graphify_gd.py`.

graphify has no GDScript extractor, so `graphify update .` silently skips every
.gd file. This feeds graphify's own schema from a line-based scan instead; all
read commands (def, callers, callees, chain, outline, query...) then work.
"""
# shortcut: regex scan, no type inference. Drop this file once graphify parses .gd natively.
import re
from collections import Counter
from pathlib import Path

FUNC = re.compile(r"^(\t?)(?:static )?func (\w+)\(")
CLASS = re.compile(r"^class (\w+)")
SIGNAL = re.compile(r"^signal (\w+)")
REF = re.compile(r"(?<![\w.])(?:(\w+)\.)?(\w+)(?:\.(emit|connect|new))?\b(\()?")
METHOD = re.compile(r"\.(\w+)\(")
NOISE = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|#.*')


def strip_noise(line: str) -> str:
    return NOISE.sub(lambda m: "" if m[0][0] == "#" else '""', line)


def extract(root: Path) -> dict:
    nodes, edges, seen = [], [], set()
    files = {p.relative_to(root).as_posix(): p.read_text(encoding="utf-8").splitlines()
             for p in sorted((root / "scripts").rglob("*.gd"))}
    project = (root / "project.godot").read_text(encoding="utf-8")
    autoloads = dict(re.findall(r'^(\w+)="\*res://(.+?\.gd)"', project, re.M))

    def node(nid, label, src, line):
        nodes.append({"id": nid, "label": label, "file_type": "code", "_origin": "ast",
                      "source_file": src, "source_location": f"L{line}"})

    def edge(a, b, relation, src, line, confidence="EXTRACTED"):
        if a != b and (a, b, relation, line) not in seen:
            seen.add((a, b, relation, line))
            edges.append({"source": a, "target": b, "relation": relation, "confidence": confidence, "_origin": "ast",
                          "source_file": src, "source_location": f"L{line}", "weight": 1.0})

    # Pass 1: symbols. symbols[(file, class or "", name)] = (id, kind)
    symbols = {}
    for src, lines in files.items():
        node(src, Path(src).name, src, 1)
        cls = ""
        for n, line in enumerate(lines, 1):
            if line[:1] not in ("", "\t", "#", " ", "}", ")", "]"):
                cls = ""
            if m := CLASS.match(line):
                name, kind, label, owner = m[1], "class", m[1], ""
                cls = name
            elif m := FUNC.match(line):
                name, kind, label = m[2], "func", f"{m[2]}()"
                owner = cls if m[1] else ""
            elif m := SIGNAL.match(line):
                name, kind, label, owner = m[1], "signal", m[1], ""
            else:
                continue
            nid = "::".join(filter(None, (src, owner, name)))
            symbols[src, owner, name] = (nid, kind)
            node(nid, label, src, n)
            edge(f"{src}::{owner}" if owner else src, nid, "method" if owner else "contains", src, n)

    names = Counter(name for (_, _, name), (_, kind) in symbols.items() if kind == "func")
    by_name = {name: nid for (_, _, name), (nid, kind) in symbols.items() if kind == "func"}

    # Pass 2: references inside function bodies.
    for src, lines in files.items():
        cls, current, imported = "", src, set()
        for n, raw in enumerate(lines, 1):
            if raw[:1] not in ("", "\t", "#", " ", "}", ")", "]"):
                cls, current = "", src
            if m := CLASS.match(raw):
                cls = m[1]
                continue
            if m := FUNC.match(raw):
                current = symbols[src, cls if m[1] else "", m[2]][0]
                continue
            line = strip_noise(raw)
            for owner, name, action, call in REF.findall(line):
                target_file = autoloads.get(owner)
                if target_file and target_file != src and target_file not in imported:
                    imported.add(target_file)
                    edge(src, target_file, "imports", src, n)
                if target_file:
                    hit = symbols.get((target_file, "", name))
                elif owner in ("", "self"):
                    hit = symbols.get((src, cls, name)) or symbols.get((src, "", name))
                else:  # `signal_name.emit` / `ClassName.new` parse as owner.name
                    hit = symbols.get((src, "", owner))
                    action = name if hit else action
                if not hit:
                    continue
                nid, kind = hit
                if kind == "signal":
                    edge(current, nid, {"emit": "emits", "connect": "listens_to"}.get(action, "references"), src, n)
                elif kind == "class":
                    edge(current, nid, "calls" if action == "new" else "references", src, n)
                else:
                    edge(current, nid, "calls" if call else "indirect_call", src, n)
            # Untyped receivers (room_node.foo()): link only when the name is unique in the project.
            for m in METHOD.finditer(line):
                receiver = re.search(r"(\w+)$", line[:m.start()])
                if receiver and receiver[1] in (*autoloads, "self"):
                    continue
                if names[m[1]] == 1:
                    edge(current, by_name[m[1]], "calls", src, n, "INFERRED")

    for scene in sorted(root.glob("*.tscn")):
        src = scene.name
        node(src, src, src, 1)
        for n, line in enumerate(scene.read_text(encoding="utf-8").splitlines(), 1):
            if (m := re.search(r'path="res://(.+?\.gd)"', line)) and m[1] in files:
                edge(src, m[1], "imports", src, n)
    return {"nodes": nodes, "edges": edges}


def main() -> None:
    from graphify.analyze import god_nodes, suggest_questions, surprising_connections
    from graphify.build import build_from_json
    from graphify.cluster import cluster, label_communities_by_hub, score_all
    from graphify.export import to_json
    from graphify.exporters.html import to_html
    from graphify.report import generate
    from graphify.validate import assert_valid

    root = Path(__file__).resolve().parent.parent
    out = root / "graphify-out"
    out.mkdir(exist_ok=True)
    # Without this, export_presets.cfg (include_filter="*.json") packs graph.json into the game.
    (out / ".gdignore").touch()

    data = extract(root)
    assert_valid(data)
    graph = build_from_json(data, root=root, directed=True)
    groups = cluster(graph)
    labels = label_communities_by_hub(graph, groups)
    to_json(graph, groups, str(out / "graph.json"), force=True, community_labels=labels)
    to_html(graph, groups, str(out / "graph.html"), community_labels=labels)
    sources = {n["source_file"] for n in data["nodes"]}
    detection = {"total_files": len(sources), "total_words": 0, "files": {"code": sorted(sources)}}
    report = generate(graph, groups, score_all(graph, groups), labels, god_nodes(graph),
                      surprising_connections(graph, groups), detection, {"input": 0, "output": 0},
                      ".", suggested_questions=suggest_questions(graph, groups, labels))
    (out / "GRAPH_REPORT.md").write_text(report, encoding="utf-8")
    print(f"{len(sources)} files, {graph.number_of_nodes()} nodes, {graph.number_of_edges()} edges -> graphify-out/")


if __name__ == "__main__":
    main()
