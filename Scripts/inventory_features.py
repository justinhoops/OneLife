#!/usr/bin/env python3
"""Inventory source-level feature connections. References are leads, not runtime proof."""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "OneLife"
OUTPUT = ROOT / "Documentation/Working/FeatureIntegrationInventory.json"


def mask(text):
    # Keep offsets and line numbers while ignoring Swift strings and comments.
    pattern = r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*[\s\S]*?\*/'
    return re.sub(pattern, lambda m: re.sub(r'[^\n]', ' ', m.group()), text)


def line(text, offset):
    return text.count("\n", 0, offset) + 1


def balanced_end(masked, start):
    depth = 0
    for pos in range(start, len(masked)):
        if masked[pos] == "(":
            depth += 1
        elif masked[pos] == ")":
            depth -= 1
            if depth == 0:
                return pos + 1
    raise ValueError(f"Unclosed call at {start}")


def references(sources, identifier, files):
    pattern = re.compile(r'\.' + re.escape(identifier) + r'\b')
    return [{"file": name, "line": line(sources[name], m.start())}
            for name in files for m in pattern.finditer(mask(sources[name]))]


def inventory():
    sources = {p.name: p.read_text() for p in sorted(SOURCE.glob("*.swift"))}
    masked_sources = {name: mask(source) for name, source in sources.items()}
    registry = sources["DomainActionRegistry.swift"]
    clean = mask(registry)
    actions = []
    pattern = re.compile(r'\baction\s*\(\s*\.(\w+)\s*,\s*\.(\w+)')
    ui = ["ContentView.swift", "LifeConsoleView.swift", "EconomyViews.swift",
          "SituationViews.swift", "GamePresentation.swift"]
    handlers = ["LifeSimulator.swift", "PersistentSituations.swift", "EssentialLifeDomains.swift",
                "LifeSystems.swift", "PoliticsCareerSystem.swift", "LawEnforcementState.swift"]
    tests = (ROOT / "OneLifeTests/OneLifeTests.swift").read_text()
    test_ui = (ROOT / "OneLifeUITests/OneLifeUITests.swift").read_text()
    masked_tests, masked_test_ui = mask(tests), mask(test_ui)
    for match in pattern.finditer(clean):
        end = balanced_end(clean, clean.index("(", match.start()))
        call = clean[match.start():end]
        name, domain = match.groups()
        category = re.search(r'\bcategory:\s*\.(\w+)', call)
        actions.append({
            "id": name, "domain": domain,
            "category": category.group(1) if category else None,
            "contextualOnly": bool(re.search(r'\bcontextualOnly:\s*true', call)),
            "registry": {"file": "DomainActionRegistry.swift", "line": line(registry, match.start())},
            "hasDomainEffects": "domainEffects:" in call,
            "hasRequirements": "requirements:" in call,
            "uiReferences": references(sources, name, ui),
            "handlerReferences": references(sources, name, handlers),
            "unitTestReferences": [line(tests, m.start()) for m in
                                   re.finditer(r'\.' + re.escape(name) + r'\b', masked_tests)],
            "uiTestReferences": [line(test_ui, m.start()) for m in
                                 re.finditer(r'\.' + re.escape(name) + r'\b', masked_test_ui)],
        })
    if len({a["id"] for a in actions}) != len(actions):
        raise ValueError("Duplicate registered action")
    # Cross-check against the declared IDs, including cases split over lines.
    action_source = sources["DomainAction.swift"]
    action_enum = re.search(r'enum ActionID\b[\s\S]*?\n}', action_source).group()
    declared = set(re.findall(r'\bcase\s+([^\n/{]+)', mask(action_enum)))
    declared_ids = {v.strip() for group in declared for v in group.split(",") if re.fullmatch(r'\s*\w+\s*', v)}
    found = {a["id"] for a in actions}
    if declared_ids != found:
        raise ValueError(f"Action inventory mismatch: missing={sorted(declared_ids-found)} extra={sorted(found-declared_ids)}")

    command_enum = re.search(r'enum DomainCommandRequest\s*\{([\s\S]*?)\n}', action_source).group(1)
    commands = []
    for match in re.finditer(r'^\s*case\s+(.+)$', command_enum, re.M):
        # Split only at top-level commas so associated values remain intact.
        depth, start = 0, 0
        group = match.group(1)
        for i, char in enumerate(group + ","):
            if char in "([":
                depth += 1
            elif char in ")]":
                depth -= 1
            elif char == "," and depth == 0:
                name = group[start:i].strip().split("(")[0].strip()
                commands.append({"id": name, "uiReferences": references(sources, name, ui),
                                 "executionReferences": references(sources, name, ["LifeSimulator.swift"])})
                start = i + 1
    systems = []
    declaration = re.compile(r'\b(?:enum|struct|class)\s+(\w+(?:System|Coordinator|Resolver))\b')
    for filename, source in masked_sources.items():
        for match in declaration.finditer(source):
            name = match.group(1)
            usage = re.compile(r'\b' + re.escape(name) + r'\s*\.')
            locations = [{"file": file, "line": line(sources[file], ref.start())}
                         for file, contents in masked_sources.items()
                         for ref in usage.finditer(contents)]
            systems.append({"id": name, "declaration": {"file": filename, "line": line(sources[filename], match.start())},
                            "references": locations})
    return {"scope": "Static source references only. Generic UI routes may have no explicit ID reference. "
                     "A reference does not prove reachability or execution.",
            "actionCount": len(actions), "commandCount": len(commands),
            "systemCount": len(systems), "actions": actions, "domainCommands": commands,
            "systems": systems}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    result = json.dumps(inventory(), indent=2, ensure_ascii=False) + "\n"
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text() != result:
            raise SystemExit("Inventory is stale. Run python3 Scripts/inventory_features.py")
    else:
        OUTPUT.write_text(result)
    print("Feature source inventory checked" if args.check else f"Wrote {OUTPUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
