"""Build and verify the BiblioTech desktop MSIX using the Windows SDK."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from xml.dom import minidom

from PIL import Image, ImageOps

STORE = Path(__file__).resolve().parent
sys.path.insert(0, str(STORE.parent))
from build import ROOT, make_images, prepare_assistant


def manifest(destination, production):
    doc = minidom.parse(str(STORE / "AppxManifest.xml"))
    if production:
        names = ["STORE_IDENTITY_NAME", "STORE_PUBLISHER", "STORE_PUBLISHER_DISPLAY_NAME"]
        values = [os.getenv(key, "").strip() for key in names]
        if not all(values) or any("piloto" in value.lower() for value in values):
            raise ValueError("Falta la identidad definitiva de Partner Center")
        identity = doc.getElementsByTagName("Identity")[0]
        identity.setAttribute("Name", values[0])
        identity.setAttribute("Publisher", values[1])
        doc.getElementsByTagName("PublisherDisplayName")[0].firstChild.nodeValue = values[2]
    destination.write_bytes(doc.toxml(encoding="utf-8"))


def prepare_assets(folder, listing):
    folder.mkdir()
    source = ROOT / "assets" / "BiblioTech.png"
    shutil.copyfile(source, folder / "Marca.png")
    with Image.open(source) as logo:
        logo = logo.convert("RGBA")
        logo = logo.crop(logo.getchannel("A").getbbox())
        for filename, size in [("StoreLogo", 50), ("Logo150", 150), ("Logo44", 44), ("Icono", 300)]:
            tile = Image.new("RGBA", (size, size), "white")
            fitted = ImageOps.contain(logo, (size, size), Image.Resampling.LANCZOS)
            tile.alpha_composite(fitted, ((size-fitted.width)//2, (size-fitted.height)//2))
            destination = listing if filename == "Icono" else folder
            tile.save(destination / (filename + ".png"))


def build(production):
    sdk = Path(os.environ["ProgramFiles(x86)"]) / "Windows Kits/10/bin"
    candidates = list(sdk.glob("10.*/x64/makeappx.exe"))
    makeappx = max(candidates, key=lambda p: tuple(map(int, p.parents[1].name.split("."))))
    csc = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319/csc.exe"
    output = ROOT / "dist/store"
    output.mkdir(parents=True, exist_ok=True)
    package = output / ("Soporte-BiblioTech-x64.msix" if production else "Soporte-BiblioTech-piloto-x64.msix")
    assistant = prepare_assistant("BiblioTech")
    with TemporaryDirectory() as temporary:
        work = Path(temporary)
        layout = work / "layout"
        layout.mkdir()
        listing = output / "ficha"
        listing.mkdir(exist_ok=True)
        prepare_assets(layout / "Assets", listing)
        make_images("BiblioTech", work)
        manifest(layout / "AppxManifest.xml", production)
        for name in ("LICENSE", "NOTICE"):
            shutil.copyfile(ROOT / name, layout / (name + ".txt"))
        shutil.copyfile(assistant, layout / "Asistente.exe")
        shutil.copyfile(assistant.with_suffix(".msh"), layout / "Asistente.msh")
        compiler = [csc, "/nologo", "/platform:x64", "/optimize+", "/codepage:65001",
                    "/r:System.Drawing.dll", "/r:System.Windows.Forms.dll"]
        subprocess.run([*compiler, "/target:winexe", "/win32icon:" + str(work / "marca.ico"),
                        "/out:" + str(layout / "Soporte.exe"), STORE / "Launcher.cs"], check=True)
        tests = work / "LauncherTests.exe"
        subprocess.run([*compiler, "/target:exe", "/main:BiblioTech.Store.LauncherTests",
                        "/out:" + str(tests), STORE / "Launcher.cs", STORE / "LauncherTests.cs"], check=True)
        shutil.copytree(layout / "Assets", work / "Assets")
        capture = work / "form.png"
        subprocess.run([tests, capture], check=True, timeout=60)
        with Image.open(capture) as form:
            canvas = Image.new("RGB", (1366, 768), "#e9eef2")
            canvas.paste(form, ((canvas.width-form.width)//2, (canvas.height-form.height)//2))
            canvas.save(listing / "Primer-inicio.png")
        subprocess.run([makeappx, "pack", "/o", "/d", layout, "/p", package], check=True)
        expanded = work / "expanded"
        subprocess.run([makeappx, "unpack", "/o", "/p", package, "/d", expanded], check=True)
        for item in layout.rglob("*"):
            if item.is_file() and item.read_bytes() != (expanded / item.relative_to(layout)).read_bytes():
                raise ValueError("El contenido empaquetado ha cambiado: " + item.name)
    print("MSIX verificado:", package.name)


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--store", action="store_true")
    build(cli.parse_args().store)
