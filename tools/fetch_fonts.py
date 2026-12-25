"""Download the redistributable TypeShift reading-font library."""

from __future__ import annotations

import json
import shutil
import urllib.parse
import urllib.request
from pathlib import Path

from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parents[1]
HOST_FONTS = ROOT / "TypeShift" / "Fonts"
EXT_FONTS = ROOT / "TypeShift Extension" / "Resources" / "fonts"
LICENSES = ROOT / "licenses"
CATALOG_SWIFT = ROOT / "TypeShift" / "Shared" / "FontCatalog.swift"
CATALOG_JS = ROOT / "TypeShift Extension" / "Resources" / "fonts.js"
INFO_PLIST = ROOT / "TypeShift" / "Info.plist"

USER_AGENT = "TypeShiftFontFetch"

# family is the preferred CSS/Swift name; the downloaded file's name table wins if needed.
FONTS = [
    {"id": "atkinson-hyperlegible", "family": "Atkinson Hyperlegible", "category": "accessibility", "source": "ofl/atkinsonhyperlegible"},
    {"id": "atkinson-hyperlegible-next", "family": "Atkinson Hyperlegible Next", "category": "accessibility", "source": "ofl/atkinsonhyperlegiblenext"},
    {"id": "opendyslexic", "family": "OpenDyslexic", "category": "accessibility", "source": "opendyslexic"},
    {"id": "lexend", "family": "Lexend", "category": "accessibility", "source": "ofl/lexend"},
    {"id": "andika", "family": "Andika", "category": "accessibility", "source": "ofl/andika"},
    {"id": "comic-neue", "family": "Comic Neue", "category": "accessibility", "source": "ofl/comicneue"},
    {"id": "readex-pro", "family": "Readex Pro", "category": "accessibility", "source": "ofl/readexpro"},
    {"id": "literata", "family": "Literata", "category": "serif", "source": "ofl/literata"},
    {"id": "merriweather", "family": "Merriweather", "category": "serif", "source": "ofl/merriweather"},
    {"id": "source-serif-4", "family": "Source Serif 4", "category": "serif", "source": "ofl/sourceserif4"},
    {"id": "lora", "family": "Lora", "category": "serif", "source": "ofl/lora"},
    {"id": "libre-baskerville", "family": "Libre Baskerville", "category": "serif", "source": "ofl/librebaskerville"},
    {"id": "eb-garamond", "family": "EB Garamond", "category": "serif", "source": "ofl/ebgaramond"},
    {"id": "crimson-pro", "family": "Crimson Pro", "category": "serif", "source": "ofl/crimsonpro"},
    {"id": "newsreader", "family": "Newsreader", "category": "serif", "source": "ofl/newsreader"},
    {"id": "spectral", "family": "Spectral", "category": "serif", "source": "ofl/spectral"},
    {"id": "cardo", "family": "Cardo", "category": "serif", "source": "ofl/cardo"},
    {"id": "vollkorn", "family": "Vollkorn", "category": "serif", "source": "ofl/vollkorn"},
    {"id": "alegreya", "family": "Alegreya", "category": "serif", "source": "ofl/alegreya"},
    {"id": "pt-serif", "family": "PT Serif", "category": "serif", "source": "ofl/ptserif"},
    {"id": "noto-serif", "family": "Noto Serif", "category": "serif", "source": "ofl/notoserif"},
    {"id": "libre-caslon-text", "family": "Libre Caslon Text", "category": "serif", "source": "ofl/librecaslontext"},
    {"id": "bitter", "family": "Bitter", "category": "serif", "source": "ofl/bitter"},
    {"id": "roboto-slab", "family": "Roboto Slab", "category": "serif", "source": "apache/robotoslab"},
    {"id": "zilla-slab", "family": "Zilla Slab", "category": "serif", "source": "ofl/zillaslab"},
    {"id": "domine", "family": "Domine", "category": "serif", "source": "ofl/domine"},
    {"id": "gelasio", "family": "Gelasio", "category": "serif", "source": "ofl/gelasio"},
    {"id": "tinos", "family": "Tinos", "category": "serif", "source": "ofl/tinos"},
    {"id": "gentium-book-plus", "family": "Gentium Book Plus", "category": "serif", "source": "ofl/gentiumbookplus"},
    {"id": "charis-sil", "family": "Charis SIL", "category": "serif", "source": "ofl/charissil"},
    {"id": "ibm-plex-serif", "family": "IBM Plex Serif", "category": "serif", "source": "ofl/ibmplexserif"},
    {"id": "fraunces", "family": "Fraunces", "category": "serif", "source": "ofl/fraunces"},
    {"id": "petrona", "family": "Petrona", "category": "serif", "source": "ofl/petrona"},
    {"id": "neuton", "family": "Neuton", "category": "serif", "source": "ofl/neuton"},
    {"id": "source-sans-3", "family": "Source Sans 3", "category": "sans", "source": "ofl/sourcesans3"},
    {"id": "nunito-sans", "family": "Nunito Sans", "category": "sans", "source": "ofl/nunitosans"},
    {"id": "nunito", "family": "Nunito", "category": "sans", "source": "ofl/nunito"},
    {"id": "inter", "family": "Inter", "category": "sans", "source": "ofl/inter"},
    {"id": "roboto", "family": "Roboto", "category": "sans", "source": "ofl/roboto"},
    {"id": "open-sans", "family": "Open Sans", "category": "sans", "source": "ofl/opensans"},
    {"id": "lato", "family": "Lato", "category": "sans", "source": "ofl/lato"},
    {"id": "noto-sans", "family": "Noto Sans", "category": "sans", "source": "ofl/notosans"},
    {"id": "ibm-plex-sans", "family": "IBM Plex Sans", "category": "sans", "source": "ofl/ibmplexsans"},
    {"id": "work-sans", "family": "Work Sans", "category": "sans", "source": "ofl/worksans"},
    {"id": "karla", "family": "Karla", "category": "sans", "source": "ofl/karla"},
    {"id": "mulish", "family": "Mulish", "category": "sans", "source": "ofl/mulish"},
    {"id": "figtree", "family": "Figtree", "category": "sans", "source": "ofl/figtree"},
    {"id": "public-sans", "family": "Public Sans", "category": "sans", "source": "ofl/publicsans"},
    {"id": "dm-sans", "family": "DM Sans", "category": "sans", "source": "ofl/dmsans"},
    {"id": "cabin", "family": "Cabin", "category": "sans", "source": "ofl/cabin"},
    {"id": "fira-sans", "family": "Fira Sans", "category": "sans", "source": "ofl/firasans"},
    {"id": "pt-sans", "family": "PT Sans", "category": "sans", "source": "ofl/ptsans"},
    {"id": "ubuntu", "family": "Ubuntu", "category": "sans", "source": "ufl/ubuntu"},
    {"id": "hind", "family": "Hind", "category": "sans", "source": "ofl/hind"},
    {"id": "overpass", "family": "Overpass", "category": "sans", "source": "ofl/overpass"},
    {"id": "red-hat-text", "family": "Red Hat Text", "category": "sans", "source": "ofl/redhattext"},
    {"id": "source-code-pro", "family": "Source Code Pro", "category": "mono", "source": "ofl/sourcecodepro"},
    {"id": "ibm-plex-mono", "family": "IBM Plex Mono", "category": "mono", "source": "ofl/ibmplexmono"},
    {"id": "jetbrains-mono", "family": "JetBrains Mono", "category": "mono", "source": "ofl/jetbrainsmono"},
    {"id": "atkinson-hyperlegible-mono", "family": "Atkinson Hyperlegible Mono", "category": "mono", "source": "ofl/atkinsonhyperlegiblemono"},
]


def fetch(url: str) -> bytes:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=60) as response:
        return response.read()


def github_json(url: str):
    return json.loads(fetch(url).decode("utf-8"))


def raw_google(path: str) -> str:
    return "https://raw.githubusercontent.com/google/fonts/main/" + urllib.parse.quote(path)


def is_font(name: str) -> bool:
    return name.lower().endswith((".ttf", ".otf"))


def is_italic(name: str) -> bool:
    lowered = name.lower()
    return "italic" in lowered or "oblique" in lowered


def pick_upright(names: list[str]) -> str:
    fonts = [name for name in names if is_font(name) and not is_italic(name)]
    variable = [name for name in fonts if "[" in name]
    if variable:
        variable.sort(key=lambda name: (0 if "wght" in name else 1, len(name)))
        return variable[0]
    regular = [name for name in fonts if "regular" in name.lower()]
    if regular:
        return sorted(regular)[0]
    if not fonts:
        raise RuntimeError(f"No upright font in {names}")
    return sorted(fonts)[0]


def pick_bold(names: list[str], upright: str) -> str | None:
    if "[" in upright:
        return None
    bolds = [
        name
        for name in names
        if is_font(name) and not is_italic(name) and "bold" in name.lower() and "semibold" not in name.lower()
    ]
    return sorted(bolds)[0] if bolds else None


def family_name(path: Path, fallback: str) -> str:
    font = TTFont(path)
    names = {record.nameID: record.toUnicode() for record in font["name"].names if record.nameID in (1, 16)}
    return names.get(16) or names.get(1) or fallback


def license_name(files: list[str], font_id: str) -> tuple[str | None, str]:
    for candidate, label in (
        ("OFL.txt", "SIL Open Font License 1.1"),
        ("UFL.txt", "Ubuntu Font Licence 1.0"),
        ("LICENSE.txt", "Apache License 2.0"),
        ("LICENCE.txt", "Ubuntu Font Licence 1.0"),
    ):
        if candidate in files:
            return candidate, label
    if font_id == "tinos":
        return None, "SIL Open Font License 1.1"
    raise RuntimeError(f"No license file for {font_id}: {files}")


def download_google(entry: dict, tree_files: dict[str, list[str]]) -> dict:
    files = tree_files[entry["source"]]
    upright = pick_upright(files)
    bold = pick_bold(files, upright)
    license_file, license_label = license_name(files, entry["id"])
    downloaded = []
    for remote_name in [upright, bold]:
        if not remote_name:
            continue
        local_name = remote_name.replace("[", "-").replace("]", "").replace(",", "-")
        data = fetch(raw_google(f"{entry['source']}/{remote_name}"))
        downloaded.append((local_name, data))
    if license_file:
        license_bytes = fetch(raw_google(f"{entry['source']}/{license_file}"))
    else:
        license_bytes = fetch("https://raw.githubusercontent.com/googlefonts/tinos/main/OFL.txt")
    return {
        "files": downloaded,
        "upright": downloaded[0][0],
        "bold": downloaded[1][0] if len(downloaded) > 1 else None,
        "license_bytes": license_bytes,
        "license": license_label,
    }


def download_opendyslexic() -> dict:
    upright = "OpenDyslexic-Regular.otf"
    bold = "OpenDyslexic-Bold.otf"
    base = "https://raw.githubusercontent.com/antijingoist/opendyslexic/main/"
    files = [
        (upright, fetch(base + "compiled/" + upright)),
        (bold, fetch(base + "compiled/" + bold)),
    ]
    return {
        "files": files,
        "upright": upright,
        "bold": bold,
        "license_bytes": fetch(base + "OFL.txt"),
        "license": "SIL Open Font License 1.1",
    }


def write_bytes(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def generate_swift(records: list[dict]) -> str:
    lines = [
        "import Foundation",
        "",
        "enum FontCatalog {",
        "    static let fonts: [FontRecord] = [",
    ]
    for record in records:
        bold = f'"{record["boldFileName"]}"' if record["boldFileName"] else "nil"
        lines.append(
            "        FontRecord("
            f'id: "{record["id"]}", '
            f'family: "{record["family"]}", '
            f'category: "{record["category"]}", '
            f'fileName: "{record["fileName"]}", '
            f"boldFileName: {bold}, "
            f'license: "{record["license"]}", '
            "bundled: true),"
        )
    lines.extend(["    ]", "}", ""])
    return "\n".join(lines)


def generate_js(records: list[dict]) -> str:
    payload = json.dumps(records, indent=2)
    return (
        "(function (root) {\n"
        f"  root.TypeShiftFonts = {payload};\n"
        "})(typeof globalThis !== \"undefined\" ? globalThis : window);\n"
    )


def update_info_plist(file_names: list[str]) -> None:
    text = INFO_PLIST.read_text(encoding="utf-8")
    start = text.index("<key>UIAppFonts</key>")
    end = text.index("</array>", start) + len("</array>")
    items = "\n".join(f"\t\t<string>Fonts/{name}</string>" for name in file_names)
    replacement = f"<key>UIAppFonts</key>\n\t<array>\n{items}\n\t</array>"
    INFO_PLIST.write_text(text[:start] + replacement + text[end:], encoding="utf-8")


def main() -> None:
    tree = github_json("https://api.github.com/repos/google/fonts/git/trees/main?recursive=1")
    tree_files: dict[str, list[str]] = {}
    for item in tree["tree"]:
        path = item["path"]
        parts = path.split("/")
        if len(parts) == 3 and item["type"] == "blob":
            tree_files.setdefault("/".join(parts[:2]), []).append(parts[2])

    if HOST_FONTS.exists():
        shutil.rmtree(HOST_FONTS)
    if EXT_FONTS.exists():
        shutil.rmtree(EXT_FONTS)
    HOST_FONTS.mkdir(parents=True)
    EXT_FONTS.mkdir(parents=True)
    LICENSES.mkdir(parents=True, exist_ok=True)

    records = []
    registered = []
    for entry in FONTS:
        print("Downloading", entry["family"], flush=True)
        payload = download_opendyslexic() if entry["source"] == "opendyslexic" else download_google(entry, tree_files)
        for name, data in payload["files"]:
            write_bytes(HOST_FONTS / name, data)
            write_bytes(EXT_FONTS / name, data)
            registered.append(name)
        license_path = LICENSES / f"{entry['id']}.txt"
        write_bytes(license_path, payload["license_bytes"])
        upright_path = HOST_FONTS / payload["upright"]
        family = family_name(upright_path, entry["family"])
        records.append(
            {
                "id": entry["id"],
                "family": family,
                "category": entry["category"],
                "fileName": f"fonts/{payload['upright']}",
                "boldFileName": f"fonts/{payload['bold']}" if payload["bold"] else None,
                "license": payload["license"],
                "bundled": True,
            }
        )

    CATALOG_SWIFT.write_text(generate_swift(records), encoding="utf-8")
    CATALOG_JS.write_text(generate_js(records), encoding="utf-8")
    update_info_plist(registered)
    print(f"Installed {len(records)} families and {len(registered)} font files.", flush=True)


if __name__ == "__main__":
    main()
