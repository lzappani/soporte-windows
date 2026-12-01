"""Build the two branded, per-user Windows installers on Linux."""
import hashlib
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from urllib.request import Request, urlopen

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent
VERSION = "0.2.0.0"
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

def prepare_assistant(brand):
    url, package_hash, assistant_hash = PROFILES[brand]
    work = ROOT / "build" / brand
    work.mkdir(parents=True, exist_ok=True)
    pilot = work / "piloto.exe"
    if not pilot.exists():
        with urlopen(Request(url, headers={"User-Agent": "Mozilla/5.0 SoporteWindows-Build/0.1"}), timeout=60) as response:
            content = response.read(8_000_001)
        if hashlib.sha256(content).hexdigest() != package_hash:
            raise ValueError(f"Descarga inesperada: {brand}")
        pilot.write_bytes(content)
    check_file(pilot, package_hash)
    extract_assistant(pilot, work)
    assistant = work / "Asistente.exe"
    check_file(assistant, assistant_hash)
    return assistant

def build(brand):
    import pefile
    assistant = prepare_assistant(brand)
    work = assistant.parent
    assistant_hash = PROFILES[brand][2]
    make_images(brand, work)
    subprocess.run(["makensis", "-V2", f"-DBRAND={brand}", f"-DPRODUCT_VERSION={VERSION}",
                    f"-DASSISTANT_EXE={assistant}", "assistant.nsi"], cwd=ROOT, check=True)
    installer = ROOT / "dist" / f"Soporte-{brand}-Windows.exe"
    with TemporaryDirectory() as tmp:
        extract_assistant(installer, tmp)
        check_file(Path(tmp) / "Asistente.exe", assistant_hash)
        subprocess.run(["7z", "e", "-y", f"-o{tmp}", str(installer), "marca.ico", "Desinstalar.exe"],
                       check=True, stdout=subprocess.DEVNULL)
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
