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
VERSION = "0.2.0.0"
UPSTREAM_URL = "https://raw.githubusercontent.com/Ylianst/MeshCentral/01f2d97fd818bbc7c7bb61a0d93c580e8eb10ba4/agents/MeshCentralAssistant.exe"
UPSTREAM_SHA256 = "b4a974f75435a50b2ebdcdc862eeb5ac310a4b68b44a8b3bce8e46b9e60dcb99"
# These immutable pilot downloads are the source of the group-specific *upstream*
# assistants. No code from the bootstrap installer is executed or repackaged.
PROFILES = {
    "BiblioTech": (
        "https://bibliotech.com.ar/soporte/windows/6e12f7121a442c48/Soporte-BiblioTech-Windows.exe",
        "6e12f7121a442c48153b54ab68abbf7aaf37744fa174878a6052f89ee13b67a0",
        "dbbed61fbbf0d2b5b80dd539921ec07750b992233b7a78c3e6fc4bb13e8b24ba",
    ),
    "Yvotyhub": (
        "https://yvotyhub.com/soporte/windows/e0f4e26dc327604b/Soporte-Yvotyhub-Windows.exe",
        "e0f4e26dc327604b2990ca493ce16635bf83de7d623699439cddd157f08c7b9d",
        "4e12f9c403c4aa12cd6d11ec3ad390ece7dfffaac1f7d576352a3ff517ec88e6",
    ),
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
    url, package_hash, assistant_hash = PROFILES[brand]
    work = ROOT / "build" / brand
    work.mkdir(parents=True, exist_ok=True)
    pilot = work / "piloto.exe"
    download_verified(url, package_hash, pilot)
    donor = work / "perfil-original"
    donor.mkdir(exist_ok=True)
    extract_assistant(pilot, donor)
    original = donor / "Asistente.exe"
    check_file(original, assistant_hash)
    # Read the profile exported by MeshCentral. Keep its group, server pin, and flags.
    data = original.read_bytes()
    size = int.from_bytes(data[-20:-16], "big")
    if data[-16:].hex() != "b996015880544a19b7f7e9be44914c19" or not 0 < size < len(data) - 20:
        raise ValueError("El piloto no contiene el perfil MSH esperado")
    profile = data[-20-size:-20]
    fields = dict(line.split(b"=", 1) for line in profile.splitlines() if line)
    if not {b"MeshID", b"ServerID", b"MeshServer", b"AutoConnect"} <= fields.keys() or b"Title" in fields or b"Image" in fields:
        raise ValueError("El perfil exportado cambió")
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
    subprocess.run(["makensis", "-V2", f"-DBRAND={brand}", f"-DPRODUCT_VERSION={VERSION}",
                    f"-DASSISTANT_EXE={assistant}", "assistant.nsi"], cwd=ROOT, check=True)
    installer = ROOT / "dist" / f"Soporte-{brand}-Windows.exe"
    with TemporaryDirectory() as tmp:
        extract_assistant(installer, tmp)
        check_file(Path(tmp) / "Asistente.exe", UPSTREAM_SHA256)
        subprocess.run(["7z", "e", "-y", f"-o{tmp}", str(installer), "Asistente.msh", "marca.ico", "Desinstalar.exe"],
                       check=True, stdout=subprocess.DEVNULL)
        assert (Path(tmp) / "Asistente.msh").read_bytes() == assistant.with_suffix(".msh").read_bytes()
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
    for brand in PROFILES:
        build(brand)
