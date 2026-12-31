# SPDX-License-Identifier: GPL-2.0-or-later
"""Every module Blender's own scripts import, and whether Blender can import it with the packages installed.

Run in a new system that has Blender and nothing but its dependencies:
  blender -b --factory-startup --python-exit-code 9 --python blender-python-modules.py
Reads the .py files of the packages blender and blender-data. For each module that is neither the standard library's nor
one of Blender's own files it prints the result of the import and each place that names it:
  try         the import stands in a try that catches the failure
  platform    under a test for another system
  typing only read by a type checker, never run
  UNGUARDED   nothing catches it: the module is needed where that line is reached
and whether the line runs when the file is loaded ("module") or in a call ("function")."""
import ast
import collections
import importlib
import importlib.util
import os
import subprocess
import sys

import addon_utils
import bpy

SCRIPTS = os.path.dirname(os.path.dirname(os.path.realpath(addon_utils.__file__)))
CATCHES = {"ImportError", "ModuleNotFoundError", "Exception", "BaseException"}
places, unread = collections.defaultdict(list), []


def catches(handler):
    if handler.type is None:
        return True
    kinds = handler.type.elts if isinstance(handler.type, ast.Tuple) else [handler.type]
    return bool(CATCHES & {k.id if isinstance(k, ast.Name) else getattr(k, "attr", "") for k in kinds})


def walk(node, path, guard, where):
    for child in ast.iter_child_nodes(node):
        g, w, names = guard, where, []
        if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
            w = "function"
        elif isinstance(child, ast.If):
            test = ast.dump(child.test)
            if "TYPE_CHECKING" in test:
                g = "typing only"
            elif any(word in test for word in ("win32", "darwin", "Windows")):
                g = g or "platform"
        elif isinstance(child, ast.Import):
            names = [a.name for a in child.names]
        elif isinstance(child, ast.ImportFrom) and child.level == 0:
            names = [child.module]
        if isinstance(node, ast.Try) and child in node.body and any(map(catches, node.handlers)):
            g = "try"
        for name in names:
            places[name].append((path, child.lineno, g or "UNGUARDED", w))
        walk(child, path, g, w)


def blenders_own(name):
    """Built into Blender, found under its scripts, or standing beside a file that names it."""
    top = name.split(".")[0]
    if top in sys.builtin_module_names:
        return True
    spec = sys.modules[top].__spec__ if top in sys.modules else importlib.util.find_spec(top)
    if spec and (spec.origin or "").startswith(SCRIPTS):
        return True
    for path, *_ in places[name]:
        folder = os.path.dirname(path)
        while folder.startswith(SCRIPTS) and not (os.path.isfile(f"{folder}/{top}.py") or os.path.isdir(f"{folder}/{top}")):
            folder = os.path.dirname(folder)
        if not folder.startswith(SCRIPTS):
            return False
    return True


files = [line for package in ("blender", "blender-data")
         for line in subprocess.run(["dpkg", "-L", package], capture_output=True, text=True, check=True).stdout.split("\n")
         if line.endswith(".py") and os.path.isfile(line)]
for path in files:
    try:
        walk(ast.parse(open(path, encoding="utf-8").read(), path), path, "", "module")
    except SyntaxError as error:
        unread.append((path, str(error)))
print(f"SCAN {len(files)} files, {len(places)} modules named, {len(unread)} files not parsed {unread}")

enabled = {addon.module for addon in bpy.context.preferences.addons}
print("ADDONS on by default:", " ".join(sorted(enabled)))
count = collections.Counter()
for name in sorted(places):
    standard = name.split(".")[0] in sys.stdlib_module_names
    if not standard and blenders_own(name):
        count["Blender's own"] += 1
        continue
    try:
        importlib.import_module(name)
        result = "ok"
    except BaseException as error:
        result = f"{type(error).__name__}: {error}"
    if standard and result == "ok":
        count["standard library"] += 1
        continue
    count["other"] += 1
    print(f"MODULE {name} -> {result} ({getattr(sys.modules.get(name), '__file__', None) or 'no file'})")
    for path, line, guard, where in places[name]:
        shown = os.path.relpath(path, SCRIPTS)
        addon = shown.split("/")[1] if shown.startswith("addons") else ""
        print(f"    {guard:11} {where:8} {shown}:{line}" + (f" [add-on {addon}, {'on' if addon in enabled else 'off'}]" if addon else ""))
print("SCAN END", dict(count))
