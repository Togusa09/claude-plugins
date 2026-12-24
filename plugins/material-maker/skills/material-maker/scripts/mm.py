#!/usr/bin/env python3
"""Creates Material Maker materials without its user interface. Needs Python 3.8+, no packages.

The work is done by command line tools that run inside Material Maker. Versions that
do not have them (such as the official 1.8 release) are started from a private launch
directory, where an override.cfg file makes them run the copy in the godot directory.
The installed files are never modified.
"""
import argparse
import hashlib
import json
import mmap
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.request
from pathlib import Path

CONFIG = Path.home() / ".material_maker_skill.json"
TOOLS = Path(__file__).resolve().parent / "godot"
CLI_MARKER = "tools/cli/cli.gd"
DATA_DIRECTORIES = ("nodes", "library", "export")
TIMEOUT = 600
WEBSITE = "https://www.materialmaker.org"
ASSET_TYPES = {"material": 0, "brush": 1, "environment": 2, "node": 3}


class Failure(Exception):
    pass


def cache_directory():
    if sys.platform == "win32":
        base = os.environ.get("LOCALAPPDATA") or Path.home()
    else:
        base = os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache"
    return Path(base) / "material-maker-skill"


class MaterialMaker:
    def __init__(self, path, godot=None):
        self.path = Path(path).expanduser().resolve()
        self.godot = godot or os.environ.get("GODOT")
        self.source = (self.path / "project.godot").is_file()
        if self.source:
            self.builtin_tools = (self.path / "material_maker" / CLI_MARKER).is_file()
            self.examples = self.path / "material_maker" / "examples"
            return
        if self.path.is_dir():
            found = [p for pattern in ("material_maker*.exe", "material_maker*.x86_64", "*.app/Contents/MacOS/*")
                     for p in sorted(self.path.glob(pattern)) if ".console." not in p.name]
            if not found:
                raise Failure("No Material Maker executable in %s" % self.path)
            self.path = found[0]
        if not self.path.is_file():
            raise Failure("%s does not exist" % self.path)
        self.examples = self.path.parent / "examples"
        self.builtin_tools = self.contains_tools()

    def contains_tools(self):
        # Unknown options open the user interface, so look for the tools instead of trying them
        for candidate in [self.path] + list(self.path.parent.glob("*.pck")):
            with open(candidate, "rb") as f, mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) as data:
                if data.find(CLI_MARKER.encode()) != -1:
                    return True
        return False

    def command(self):
        if self.source:
            for name in ("godot_console", "godot4", "godot"):
                self.godot = self.godot or shutil.which(name)
            if not self.godot:
                raise Failure("Godot is needed to run Material Maker from its source code: use setup --godot <executable>")
            if not (self.path / ".godot" / "imported").is_dir():
                raise Failure("The source code must be imported once: \"%s\" --headless --path \"%s\" --import" % (self.godot, self.path))
            command = [self.godot, "--path", str(self.path)]
            return command if self.builtin_tools else command + [str(self.prepare(cache_directory() / "source") / "launcher.tscn")]
        if self.builtin_tools:
            return [str(self.path)]
        if sys.platform == "darwin":
            raise Failure("On macOS, only the source code and versions that have command line tools are supported")
        return [str(self.launch_directory() / self.path.name)]

    @staticmethod
    def prepare(directory):
        """Copies the tools, with a main scene that starts them"""
        directory.mkdir(parents=True, exist_ok=True)
        for f in TOOLS.glob("*.gd"):
            if not (directory / f.name).is_file() or (directory / f.name).read_bytes() != f.read_bytes():
                shutil.copyfile(f, directory / f.name)
        (directory / "launcher.tscn").write_text(
            "[gd_scene load_steps=2 format=3]\n\n[ext_resource type=\"Script\" path=\"%s\" id=\"1\"]\n\n"
            "[node name=\"Launcher\" type=\"Node\"]\nscript = ExtResource(\"1\")\n" % (directory / "launcher.gd").as_posix(), encoding="utf-8")
        return directory

    def launch_directory(self):
        """Godot reads override.cfg beside the executable, so the executable is linked in another directory"""
        root = self.path.parent
        files = [p for p in root.iterdir() if p.is_file() and p.name != "override.cfg"]
        data = [p for d in DATA_DIRECTORIES for p in sorted((root / d).rglob("*")) if p.is_file()]
        stamp = hashlib.sha256()
        for p in sorted(files) + data:
            stamp.update(("%s %d %d\n" % (p, p.stat().st_size, p.stat().st_mtime_ns)).encode())
        directory = cache_directory() / stamp.hexdigest()[:16]
        if not directory.is_dir():
            directory.parent.mkdir(parents=True, exist_ok=True)
            temporary = Path(tempfile.mkdtemp(dir=directory.parent))
            for p in files:
                try:
                    os.link(p, temporary / p.name)
                except OSError:  # Not on the same drive
                    shutil.copy2(p, temporary / p.name)
            for d in DATA_DIRECTORIES:
                if (root / d).is_dir():
                    shutil.copytree(root / d, temporary / d)
            try:
                temporary.rename(directory)
            except OSError:  # Another process was faster
                shutil.rmtree(temporary, ignore_errors=True)
        tools = self.prepare(directory / "tools")
        (directory / "override.cfg").write_text(
            "[application]\n\nrun/main_scene=\"%s\"\n" % (tools / "launcher.tscn").as_posix(), encoding="utf-8")
        return directory

    def run(self, arguments):
        """Returns the exit code and what was printed. Errors of the engine are in stderr, and mostly unrelated."""
        with tempfile.TemporaryFile() as output, tempfile.TemporaryFile() as errors:
            try:
                code = subprocess.run(self.command() + [str(a) for a in arguments], stdin=subprocess.DEVNULL,
                                      stdout=output, stderr=errors, timeout=TIMEOUT).returncode
            except subprocess.TimeoutExpired:
                raise Failure("Material Maker did not finish in %d seconds" % TIMEOUT)
            output.seek(0)
            errors.seek(0)
            self.errors = errors.read().decode("utf-8", "replace")
            return code, output.read().decode("utf-8", "replace")

    def query(self, arguments):
        """Runs a command that writes its result to a file"""
        with tempfile.TemporaryDirectory() as temporary:
            result = Path(temporary) / "result"
            code, log = self.run(list(arguments) + ["-o", result])
            if not result.is_file():
                raise Failure(self.failure_message(code, log))
            return code, result.read_text(encoding="utf-8").rstrip()

    def failure_message(self, code, log):
        messages = [line for line in log.splitlines() if line.startswith("ERROR: ")]
        if messages:
            return "\n".join(m[7:] for m in messages)
        return "Material Maker failed (exit code %d)\n%s" % (code, "\n".join((log + self.errors).splitlines()[-20:]))


def existing(path):
    if not Path(path).is_file():
        raise Failure("%s does not exist" % path)
    return Path(path).resolve()


def describe(nodes):
    """Shows JSON with one port, parameter or example per line: it is much shorter"""
    for node in nodes:
        print("## %s" % node.get("type", node.get("library_path", "")))
        for key, value in node.items():
            if isinstance(value, list) and value and isinstance(value[0], dict):
                print("%s:" % key)
                for item in value:
                    print("  " + json.dumps(item, ensure_ascii=False))
            else:
                print("%s: %s" % (key, value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)))
        print()


def command_check(mm, arguments):
    code, result = mm.query(["--check-material"] + [Path(f).resolve() for f in arguments.files])
    for r in json.loads(result):
        print("%s: %s" % (r["file"], "valid" if r["valid"] else "NOT VALID"))
        for i in r["issues"]:
            print("  %s: %s%s" % (i["level"], i["location"] + ": " if i["location"] else "", i["message"]))
    return code


def command_preview(mm, arguments):
    nodes = [v for n in arguments.node for v in ("--node", n)]
    code, log = mm.run(["--render-preview", existing(arguments.file), "-o", Path(arguments.output).resolve(), "--size", arguments.size] + nodes)
    print("\n".join(line for line in log.splitlines() if line.startswith("Rendered ")))
    if code:
        raise Failure(mm.failure_message(code, log))


def command_export(mm, arguments):
    source, output = existing(arguments.file), Path(arguments.output).resolve()
    output.mkdir(parents=True, exist_ok=True)
    before = {f.name: f.stat().st_mtime_ns for f in output.iterdir()}
    code, log = mm.run(["--export-material", "--target", arguments.target, "--size", arguments.size, "-o", output, source])
    # The exit code of this command does not depend on the result
    files = [f.name for f in sorted(output.iterdir()) if before.get(f.name) != f.stat().st_mtime_ns]
    if code or not files:
        raise Failure(mm.failure_message(code, log))
    print("Exported in %s:\n  %s" % (output, "\n  ".join(files)))
    replaced = re.search(r"Using target (.*) \(and not", log)
    if replaced:
        print("warning: there is no target '%s', '%s' was used" % (arguments.target, replaced.group(1)))
    if "SHADER ERROR" in log:
        raise Failure("Some shaders have errors, use the check command")


def fetch(path):
    request = urllib.request.Request(WEBSITE + path, headers={"User-Agent": "material-maker-skill"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def website_assets():
    """The website only provides the complete list, so it is kept for a day"""
    path = cache_directory() / "website.json"
    if not path.is_file() or time.time() - path.stat().st_mtime > 86400:
        data = fetch("/api/getMaterials")
        json.loads(data)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    return json.loads(path.read_text(encoding="utf-8"))


def asset_line(asset):
    description = " ".join(re.sub(r"<[^>]*>", " ", asset["description"] or "").split())
    return " | ".join([str(asset["id"]), asset["name"], "by " + asset["author"], asset["license"], asset["tags"] or "", description[:150]])


def command_search(arguments):
    words = [w.lower() for w in arguments.words]
    found = []
    for asset in website_assets():
        text = " ".join(str(asset[k] or "") for k in ("name", "tags", "description", "author")).lower()
        if int(asset["type"]) & 15 == ASSET_TYPES[arguments.type] and all(w in text for w in words):
            title = ("%s %s" % (asset["name"], asset["tags"])).lower()
            found.append((-sum(w in title for w in words), -int(asset["id"]), asset))
    found.sort(key=lambda f: f[:2])
    for _, _, asset in found[:arguments.limit]:
        print(asset_line(asset))
        if arguments.thumbnails:
            Path(arguments.thumbnails).mkdir(parents=True, exist_ok=True)
            (Path(arguments.thumbnails) / ("%s.webp" % asset["id"])).write_bytes(fetch("/data/materials/material_%s.webp" % asset["id"]))
    print("%d found, %d shown" % (len(found), min(len(found), arguments.limit)))


def command_download(arguments):
    asset = next((a for a in website_assets() if int(a["id"]) == arguments.id), None)
    if asset is None:
        raise Failure("The website has no asset %d" % arguments.id)
    content = json.loads(json.loads(fetch("/api/getMaterial?id=%d" % arguments.id))["json"])
    output = Path(arguments.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(content, indent=1), encoding="utf-8")
    print("Written %s\n%s\nCredit: \"%s\" by %s, %s, %s/material?id=%d" % (
        output, asset_line(asset), asset["name"], asset["author"], asset["license"], WEBSITE, arguments.id))


def command_cleanup():
    """Removes what this script saved. The executable in the cache may be a link: deleting it keeps the installed one."""
    cache = cache_directory()
    removed = []
    try:
        if cache.is_dir():
            shutil.rmtree(cache)
            removed.append(cache)
        if CONFIG.is_file():
            CONFIG.unlink()
            removed.append(CONFIG)
    except OSError as error:
        raise Failure("Cleanup is not complete, close Material Maker if this script started it and try again: %s" % error)
    print("\n".join("Removed %s" % p for p in removed) or "Nothing to remove")
    print("Material Maker, its settings and your materials were not touched")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--mm", metavar="PATH", help="Material Maker executable, install directory or source directory "
                        "(default: MATERIAL_MAKER variable, then the path given to setup)")
    commands = parser.add_subparsers(dest="command", required=True)
    p = commands.add_parser("setup", help="remember where Material Maker is")
    p.add_argument("path")
    p.add_argument("--godot", help="Godot executable, only for the source code")
    commands.add_parser("info", help="show which version is used")
    p = commands.add_parser("list", help="list nodes: type | library path | ports | description")
    p.add_argument("words", nargs="*", help="only list nodes that match all words")
    p = commands.add_parser("describe", help="show the ports, parameters and examples of nodes")
    p.add_argument("types", nargs="+")
    p = commands.add_parser("check", help="find the errors in materials")
    p.add_argument("files", nargs="+")
    p = commands.add_parser("preview", help="render a material, or the output of nodes")
    p.add_argument("file")
    p.add_argument("--node", action="append", default=[], metavar="NAME[:OUTPUT]")
    p.add_argument("--size", type=int, default=512)
    p.add_argument("-o", "--output", default=".", help="output directory")
    p = commands.add_parser("layout", help="position nodes, for the user interface")
    p.add_argument("file")
    p.add_argument("-o", "--output", required=True, help="output file")
    p = commands.add_parser("export", help="export textures")
    p.add_argument("file")
    p.add_argument("--target", required=True)
    p.add_argument("--size", type=int, default=2048)
    p.add_argument("-o", "--output", default=".", help="output directory")
    p = commands.add_parser("search", help="search materials shared on materialmaker.org")
    p.add_argument("words", nargs="*")
    p.add_argument("--type", choices=ASSET_TYPES, default="material")
    p.add_argument("--limit", type=int, default=12)
    p.add_argument("--thumbnails", metavar="DIR", help="save the images of the materials that are shown")
    p = commands.add_parser("download", help="download a material found with search")
    p.add_argument("id", type=int)
    p.add_argument("-o", "--output", required=True, help="output file")
    commands.add_parser("cleanup", help="remove the saved location and the cache, before uninstalling this skill")
    arguments = parser.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    try:
        if arguments.command == "search":
            return command_search(arguments)
        if arguments.command == "download":
            return command_download(arguments)
        if arguments.command == "cleanup":
            return command_cleanup()
        config = json.loads(CONFIG.read_text(encoding="utf-8")) if CONFIG.is_file() else {}
        if arguments.command == "setup":
            path, config = arguments.path, {"godot": arguments.godot}
        else:
            path = arguments.mm or os.environ.get("MATERIAL_MAKER") or config.get("path") or shutil.which("material_maker")
        if not path:
            raise Failure("Where is Material Maker? Use: mm.py setup <executable, install directory or source directory>")
        mm = MaterialMaker(path, config.get("godot"))
        if arguments.command in ("setup", "info"):
            mm.command()
            if arguments.command == "setup":
                CONFIG.write_text(json.dumps({"path": str(mm.path), "godot": arguments.godot}), encoding="utf-8")
            print("Material Maker: %s\nCommand line tools: %s\nExamples: %s" % (
                mm.path, "built in" if mm.builtin_tools else "provided by this skill", mm.examples))
        elif arguments.command == "list":
            print(mm.query(["--headless", "--list-nodes"] + arguments.words)[1] or "No node matches all words, try fewer or more general words")
        elif arguments.command == "describe":
            # Without the tools, Material Maker crashes if it loads nodes that have buffers without a rendering device
            options = ["--headless"] if mm.builtin_tools else []
            describe(json.loads(mm.query(options + ["--describe-node"] + arguments.types)[1]))
        elif arguments.command == "layout":
            code, log = mm.run(["--headless", "--layout-material", existing(arguments.file), "-o", Path(arguments.output).resolve()])
            if code:
                raise Failure(mm.failure_message(code, log))
            print("Written %s" % Path(arguments.output).resolve())
        else:
            return {"check": command_check, "preview": command_preview, "export": command_export}[arguments.command](mm, arguments)
    except (Failure, OSError) as error:
        print("error: %s" % error, file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
