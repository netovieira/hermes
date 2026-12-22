#!/usr/bin/env python3
"""Lista os apps instalados no Mac no formato de catálogo do Hermes.

Roda localmente no Mac (sem dependências externas, só a biblioteca padrão):

    python3 scripts/mac/list-installed-apps.py > apps.json

O servidor nativo vai usar a mesma varredura (LaunchServices + pastas de
aplicativos) para alimentar o evento `apps` da casca React. Inclui Finder e
Lixeira (~/.Trash), que não ficam em /Applications.

Nomes: usa o nome localizado em pt-BR (InfoPlist.strings) quando existir,
depois o nome em inglês, depois CFBundleDisplayName/CFBundleName.

Execução: heurística por `pgrep -x <CFBundleExecutable>` (Finder é sempre
considerado em execução numa sessão gráfica).
"""
from __future__ import annotations

import json
import os
import plistlib
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

HOME = Path.home()
BUNDLE_ROOTS = [
    Path("/Applications"),
    HOME / "Applications",
    Path("/System/Applications"),
    Path("/Applications/Xcode.app/Contents/Applications"),
]
CORESERVICES = Path("/System/Library/CoreServices")

# Apps que não aparecem como pasta comum ou que precisam de categoria/glifo explícitos.
OVERRIDES = {
    "com.apple.Safari": ("browser", "browser"),
    "com.apple.AppStore": ("system", "store"),
    "com.apple.systempreferences": ("system", "settings"),
    "com.apple.finder": ("special", "finder"),
    "special.trash": ("special", "trash"),
    "com.apple.ScreenContinuity": ("communication", "phone"),
    "com.apple.mobilephone": ("communication", "phone"),
    "com.apple.dt.Devices": ("emulator", "emulator"),
    "com.apple.dt.Xcode": ("development", "code"),
    "com.apple.Terminal": ("development", "terminal"),
    "com.apple.TextEdit": ("productivity", "editor"),
    "com.apple.Preview": ("productivity", "editor"),
    "com.apple.ScriptEditor2": ("development", "code"),
    "com.apple.iWork.Pages": ("productivity", "editor"),
    "com.apple.iWork.Keynote": ("productivity", "slides"),
    "com.apple.iWork.Numbers": ("productivity", "editor"),
    "com.apple.mail": ("communication", "mail"),
    "com.apple.MobileSMS": ("communication", "message"),
    "com.apple.FaceTime": ("communication", "message"),
    "net.whatsapp.WhatsApp": ("communication", "message"),
    "com.apple.AddressBook": ("communication", "message"),
    "com.apple.iCal": ("productivity", "calendar"),
    "com.apple.Photos": ("media", "photo"),
    "com.apple.Image_Capture": ("media", "photo"),
    "com.apple.screenshot.launcher": ("utilities", "photo"),
    "com.apple.PhotoBooth": ("media", "photo"),
    "com.apple.Music": ("media", "music"),
    "com.apple.podcasts": ("media", "music"),
    "com.apple.TV": ("media", "video"),
    "com.apple.QuickTimePlayerX": ("media", "video"),
    "com.apple.weather": ("utilities", "weather"),
    "com.apple.Maps": ("productivity", "map"),
    "com.apple.Notes": ("productivity", "notes"),
    "com.apple.journal": ("productivity", "notes"),
    "com.apple.freeform": ("productivity", "notes"),
    "com.apple.Stickies": ("productivity", "notes"),
    "com.apple.reminders": ("productivity", "reminder"),
    "com.apple.clock": ("utilities", "clock"),
    "com.apple.Home": ("utilities", "home"),
    "com.apple.Passwords": ("system", "security"),
    "com.apple.campo": ("system", "utility"),
    "com.apple.siri.launcher": ("system", "utility"),
    "io.tailscale.ipn.macsys": ("utilities", "network"),
    "com.apple.airport.airportutility": ("utilities", "network"),
    "com.apple.BluetoothFileExchange": ("utilities", "network"),
    "com.apple.ScreenSharing": ("utilities", "network"),
    "com.apple.DiskUtility": ("utilities", "disk"),
    "com.apple.backup.launcher": ("utilities", "disk"),
    "com.apple.FontBook": ("productivity", "book"),
    "com.apple.iBooksX": ("media", "book"),
    "com.apple.Dictionary": ("productivity", "book"),
    "com.apple.calculator": ("utilities", "calculator"),
    "com.apple.helpviewer": ("productivity", "book"),
    "com.valvesoftware.steam": ("games", "game"),
    "com.daigangames.pokemonprototype": ("games", "game"),
    "com.apple.games": ("games", "game"),
    "com.apple.Chess": ("games", "game"),
    "com.apple.PrintCenter": ("utilities", "utility"),
    "com.apple.printcenter": ("utilities", "utility"),
    "com.crystalidea.macsfancontrol": ("utilities", "utility"),
    "com.apple.Shortcuts": ("utilities", "utility"),
    "ai.storyteller.artcraft-launcher": ("media", "photo"),
    "ai.storyteller.cadcraft": ("productivity", "editor"),
    "ai.storyteller.gridcraft": ("productivity", "notes"),
    "ai.storyteller.pdfcraft": ("productivity", "editor"),
    "ai.storyteller.soundcraft": ("media", "music"),
    "ai.storyteller.wordcraft": ("productivity", "editor"),
}

CATEGORY_BY_LS = {
    "public.app-category.business": ("productivity", "editor"),
    "public.app-category.developer-tools": ("development", "code"),
    "public.app-category.education": ("productivity", "book"),
    "public.app-category.entertainment": ("media", "video"),
    "public.app-category.finance": ("utilities", "utility"),
    "public.app-category.games": ("games", "game"),
    "public.app-category.graphics-design": ("media", "photo"),
    "public.app-category.healthcare-fitness": ("utilities", "utility"),
    "public.app-category.lifestyle": ("utilities", "utility"),
    "public.app-category.medical": ("utilities", "utility"),
    "public.app-category.music": ("media", "music"),
    "public.app-category.news": ("media", "book"),
    "public.app-category.photography": ("media", "photo"),
    "public.app-category.productivity": ("productivity", "editor"),
    "public.app-category.reference": ("productivity", "book"),
    "public.app-category.social-networking": ("communication", "message"),
    "public.app-category.sports": ("media", "video"),
    "public.app-category.travel": ("productivity", "map"),
    "public.app-category.utilities": ("utilities", "utility"),
    "public.app-category.video": ("media", "video"),
    "public.app-category.weather": ("utilities", "weather"),
}

NAME_OVERRIDES = {
    "com.daigangames.pokemonprototype": "Pokémon Battle Advanced",
    "net.whatsapp.WhatsApp": "WhatsApp",
}


def normalize_text(value: str | None) -> str | None:
    if not value:
        return None
    value = unicodedata.normalize("NFC", value)
    value = value.replace("\u200e", "").replace("\xad", "").strip()
    return re.sub(r"\s+", " ", value) or None


def read_plist(path: Path) -> dict:
    try:
        with path.open("rb") as handle:
            data = plistlib.load(handle)
            return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def read_localized_name(resources: Path, bundle_id: str) -> str | None:
    """Lê CFBundleDisplayName/CFBundleName em pt-BR, depois en.

    macOS recente guarda os nomes localizados em `InfoPlist.loctable` (plist
    indexado por idioma, ex.: `pt_BR`, `pt_BR~mac`); apps antigos usam
    `InfoPlist.strings` dentro de `<idioma>.lproj`.
    """
    if bundle_id in NAME_OVERRIDES:
        return NAME_OVERRIDES[bundle_id]

    loctable = resources / "InfoPlist.loctable"
    if loctable.is_file():
        data = read_plist(loctable)
        for language in ("pt_BR", "pt_BR~mac", "pt-BR", "pt", "en", "en~mac", "Base"):
            entry = data.get(language)
            if not isinstance(entry, dict):
                continue
            for key in ("CFBundleDisplayName", "CFBundleName"):
                name = normalize_text(entry.get(key))
                if name:
                    return name

    for lproj in ("pt-BR.lproj", "pt_BR.lproj", "pt.lproj", "en.lproj", "Base.lproj"):
        strings = resources / lproj / "InfoPlist.strings"
        if not strings.is_file():
            continue
        try:
            result = subprocess.run(
                ["/usr/bin/plutil", "-convert", "json", "-o", "-", str(strings)],
                capture_output=True,
                text=True,
                check=False,
            )
            if result.returncode != 0:
                continue
            data = json.loads(result.stdout)
        except Exception:
            continue
        for key in ("CFBundleDisplayName", "CFBundleName"):
            name = normalize_text(data.get(key))
            if name:
                return name
    return None


def is_running(executable: str | None, bundle_id: str) -> bool:
    if bundle_id == "com.apple.finder":
        return True
    if not executable:
        return False
    try:
        return subprocess.run(
            ["/usr/bin/pgrep", "-x", executable],
            capture_output=True,
            check=False,
        ).returncode == 0
    except Exception:
        return False


def classify(name: str, bundle_id: str, ls_category: str) -> tuple[str, str]:
    if bundle_id in OVERRIDES:
        return OVERRIDES[bundle_id]
    if ls_category in CATEGORY_BY_LS:
        return CATEGORY_BY_LS[ls_category]
    lower = name.lower()
    if any(word in lower for word in ("game", "jogo")):
        return ("games", "game")
    if any(word in lower for word in ("music", "música")):
        return ("media", "music")
    if any(word in lower for word in ("photo", "foto")):
        return ("media", "photo")
    if any(word in lower for word in ("book", "livro")):
        return ("media", "book")
    if any(word in lower for word in ("video", "vídeo", "tv")):
        return ("media", "video")
    if "mail" in lower:
        return ("communication", "mail")
    if any(word in lower for word in ("message", "mensagem")):
        return ("communication", "message")
    if "terminal" in lower:
        return ("development", "terminal")
    if any(word in lower for word in ("notes", "notas")):
        return ("productivity", "notes")
    return ("utilities", "utility")


def slug(value: str) -> str:
    decomposed = unicodedata.normalize("NFD", value)
    ascii_only = "".join(ch for ch in decomposed if unicodedata.category(ch) != "Mn")
    return re.sub(r"[^a-zA-Z0-9]+", "-", ascii_only).strip("-").lower() or "app"


def find_bundles(root: Path, descend_into_apps: bool = False) -> list[Path]:
    """Lista bundles .app de uma pasta; por padrão não entra dentro de outro .app."""
    if not root.is_dir():
        return []
    found: list[Path] = []
    for current, dirs, _files in os.walk(root):
        current_path = Path(current)
        for name in list(dirs):
            child = current_path / name
            if name.endswith(".app"):
                found.append(child)
                dirs.remove(name)
                if descend_into_apps:
                    inner = child / "Contents" / "Applications"
                    if inner.is_dir():
                        found.extend(find_bundles(inner))
        # Limita a profundidade para não varrer árvores gigantes dentro de apps.
        if current_path != root and len(current_path.relative_to(root).parts) >= 2:
            dirs[:] = []
    return found


def collect_apps() -> list[dict]:
    bundles: dict[str, Path] = {}
    for root in BUNDLE_ROOTS:
        # Na pasta do Xcode, os .app internos (Device Hub etc.) são apps de verdade.
        descend = root == Path("/Applications/Xcode.app/Contents/Applications")
        for bundle in find_bundles(root, descend_into_apps=descend):
            resolved = str(bundle)
            if resolved not in bundles:
                bundles[resolved] = bundle
    # Em CoreServices só o Finder é app de usuário; o resto são agentes internos
    # do sistema (Dock, ControlCenter, WindowManager...) que não devem virar janela.
    finder = CORESERVICES / "Finder.app"
    if finder.is_dir():
        bundles.setdefault(str(finder), finder)

    apps: list[dict] = []
    for path_str, bundle in sorted(bundles.items()):
        info = read_plist(bundle / "Contents" / "Info.plist")
        bundle_id = normalize_text(info.get("CFBundleIdentifier")) or ""
        resources = bundle / "Contents" / "Resources"
        name = (
            read_localized_name(resources, bundle_id)
            or normalize_text(info.get("CFBundleDisplayName"))
            or normalize_text(info.get("CFBundleName"))
            or bundle.stem
        )
        executable = normalize_text(info.get("CFBundleExecutable"))
        version = normalize_text(info.get("CFBundleShortVersionString"))
        ls_category = normalize_text(info.get("LSApplicationCategoryType")) or ""
        category, glyph = classify(name, bundle_id, ls_category)

        if bundle_id == "com.apple.finder":
            source = "special"
        elif ".app/Contents/" in path_str:
            # Ferramentas embutidas em outro app (ex.: Device Hub dentro do Xcode).
            source = "system"
        elif path_str.startswith(str(HOME / "Applications")) or path_str.startswith("/Applications"):
            source = "applications"
        else:
            source = "system"

        apps.append(
            {
                "id": bundle_id or f"local.{slug(bundle.stem)}",
                "name": name,
                "bundleId": bundle_id or None,
                "path": path_str.replace(str(HOME), "~", 1) if path_str.startswith(str(HOME)) else path_str,
                "version": version,
                "category": category,
                "source": source,
                "glyph": glyph,
                "running": is_running(executable, bundle_id),
            }
        )

    apps.append(
        {
            "id": "special.trash",
            "name": "Lixeira",
            "bundleId": None,
            "path": "~/.Trash",
            "version": None,
            "category": "special",
            "source": "special",
            "glyph": "trash",
            "running": False,
        }
    )

    source_order = {"special": 0, "applications": 1, "system": 2}
    apps.sort(
        key=lambda item: (
            0 if item["category"] == "emulator" else 1,
            source_order.get(item["source"], 9),
            item["name"].casefold(),
        )
    )
    return apps


def main() -> int:
    apps = collect_apps()
    json.dump(apps, sys.stdout, ensure_ascii=False, indent=2)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
