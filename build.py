"""Build the two branded, per-user Windows installers on Linux."""
import base64
import hashlib
import io
from pathlib import Path
import subprocess
import shutil
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parent
VERSION = "0.2.1.0"
UPSTREAM_URL = "https://raw.githubusercontent.com/Ylianst/MeshCentral/01f2d97fd818bbc7c7bb61a0d93c580e8eb10ba4/agents/MeshCentralAssistant.exe"
UPSTREAM_SHA256 = "b4a974f75435a50b2ebdcdc862eeb5ac310a4b68b44a8b3bce8e46b9e60dcb99"
PROFILE_SHA256 = {
    "BiblioTech": "8dab1176d7c771573da01c23d734e0c960d8afafb513ce480e8c655bb62e610c",
    "Yvotyhub": "9420ec4e642e4bc6e3741770c96a3f04a1f7a6f0c66348db10a28550e5668df6",
}

def check_file(path, expected):
    if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
        raise ValueError(f"SHA-256 incorrecto: {path.name}")

def make_images(brand, work):
    with Image.open(ROOT / "assets" / f"{brand}.png") as source:
        image = source.convert("RGBA")
    image = image.crop(image.getchannel("A").getbbox())
    for name, size, mode in [("cabecera.bmp", (300, 114), "RGB"), ("marca.ico", (256, 256), "RGBA")]:
        background = "white" if mode == "RGB" else (0, 0, 0, 0)
        canvas = Image.new(mode, size, background)
        bounds = (size[0] - 40, size[1] - 28) if name == "cabecera.bmp" else size
        logo = ImageOps.contain(image, bounds, Image.Resampling.LANCZOS)
        pos = tuple((a-b)//2 for a,b in zip(size, logo.size))
        if mode == "RGB":
            canvas.paste(logo, pos, logo)
        else:
            canvas.alpha_composite(logo, pos)
        canvas.save(work / name)

def extract_assistant(package, dest):
    subprocess.run(["7z", "e", "-y", f"-o{dest}", str(package), "Asistente.exe"], check=True, stdout=subprocess.DEVNULL)

def download_verified(url, digest, target):
    if not target.exists():
        with urlopen(Request(url, headers={"User-Agent": "Mozilla/5.0 SoporteWindows-Build"}), timeout=60) as response:
            content = response.read(8_000_001)
        if hashlib.sha256(content).hexdigest() != digest:
            raise ValueError("Descarga inesperada: " + target.name)
        target.write_bytes(content)
    check_file(target, digest)


def prepare_assistant(brand):
    work = ROOT / "build" / brand
    work.mkdir(parents=True, exist_ok=True)
    # Use the same line endings on Windows and Linux for the standalone MSH.
    lines = (ROOT / "profiles" / (brand + ".msh")).read_bytes().splitlines()
    canonical = b"\n".join(lines) + b"\n"
    if hashlib.sha256(canonical).hexdigest() != PROFILE_SHA256[brand]:
        raise ValueError(f"El perfil de soporte de {brand} cambió")
    profile = b"\r\n".join(lines) + b"\r\n"
    fields = dict(line.split(b"=", 1) for line in profile.splitlines() if line)
    if fields.get(b"MeshName") != brand.encode("ascii"):
        raise ValueError(f"El perfil no corresponde al grupo {brand}")
    if fields[b"MeshServer"] != b"wss://asistencia.yvotyhub.com:443/agent.ashx" or fields[b"AutoConnect"] != b"3":
        raise ValueError("Servidor o modo de inicio inesperado")
    with Image.open(ROOT / "assets" / (brand + ".png")) as source:
        logo = source.convert("RGBA")
        logo = logo.crop(logo.getchannel("A").getbbox())
        # This artwork sits over the official red/amber/green status graphic.
        # Match the form background, showing the status color through a small dot.
        # Only the black lettering needs its light variant on the dark surface.
        pixels = logo.load()
        for y in range(logo.height):
            for x in range(logo.width):
                r, g, b, alpha = pixels[x, y]
                if max(r, g, b) <= 65 and max(r, g, b) - min(r, g, b) <= 6:
                    pixels[x, y] = (248, 251, 255, alpha)
        logo.thumbnail((116, 84), Image.Resampling.LANCZOS)
        tile = Image.new("RGBA", (128, 128), (28, 79, 130, 255))
        tile.alpha_composite(logo, ((128-logo.width)//2, (128-logo.height)//2))
        draw = ImageDraw.Draw(tile)
        draw.ellipse((85, 10, 96, 21), fill=(220, 234, 247, 255))
        draw.ellipse((87, 12, 94, 19), fill=(0, 0, 0, 0))
        stream = io.BytesIO()
        tile.save(stream, format="PNG")
    branding = b"Title=Soporte " + brand.encode("ascii") + b"\r\nImage=" + base64.b64encode(stream.getvalue()) + b"\r\n"
    (work / "Asistente.msh").write_bytes(profile.rstrip(b"\r\n") + b"\r\n" + branding)
    # Official separate-profile mode: ship the original executable byte for byte.
    assistant = work / "Asistente.exe"
    upstream = work / "MeshCentralAssistant-original.exe"
    download_verified(UPSTREAM_URL, UPSTREAM_SHA256, upstream)
    shutil.copyfile(upstream, assistant)
    return assistant

def build(brand):
    import pefile
    assistant = prepare_assistant(brand)
    work = assistant.parent
    make_images(brand, work)
    subprocess.run(["mcs", "-sdk:4.8", "-target:winexe", "-r:System.Windows.Forms",
                    "-r:System.Core", "-r:System.Security", "-out:" + str(work / "Soporte.exe"),
                    str(ROOT / "tools" / "AssistantIdentity.cs")], check=True)
    subprocess.run(["makensis", "-V2", f"-DBRAND={brand}", f"-DPRODUCT_VERSION={VERSION}",
                    f"-DASSISTANT_EXE={assistant}", "assistant.nsi"], cwd=ROOT, check=True)
    installer = ROOT / "dist" / f"Soporte-{brand}-Windows.exe"
    with TemporaryDirectory() as tmp:
        extract_assistant(installer, tmp)
        check_file(Path(tmp) / "Asistente.exe", UPSTREAM_SHA256)
        subprocess.run(["7z", "e", "-y", f"-o{tmp}", str(installer), "Asistente.msh", "Soporte.exe", "marca.ico", "Desinstalar.exe"],
                       check=True, stdout=subprocess.DEVNULL)
        assert (Path(tmp) / "Asistente.msh").read_bytes() == assistant.with_suffix(".msh").read_bytes()
        assert (Path(tmp) / "Soporte.exe").read_bytes() == (work / "Soporte.exe").read_bytes()
        assert (Path(tmp) / "marca.ico").read_bytes() == (work / "marca.ico").read_bytes()
        assert (Path(tmp) / "Desinstalar.exe").is_file()
    with pefile.PE(str(installer)) as pe:
        info = next(x.StringTable[0].entries for group in pe.FileInfo for x in group if x.Key == b"StringFileInfo")
        assert info[b"ProductName"] == b"Soporte Windows"
        assert info[b"ProductVersion"].decode() == VERSION
        assert info[b"OriginalFilename"].decode() == installer.name
    print(f"{installer.name} verificado")

if __name__ == "__main__":
    (ROOT / "dist").mkdir(exist_ok=True)
    for brand in PROFILE_SHA256:
        build(brand)
