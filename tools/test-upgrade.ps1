# Run only on the disposable Windows runner. No connection to MeshCentral is opened.
param([Parameter(Mandatory)][string] $Directory)
$ErrorActionPreference = 'Stop'
if ($env:UPGRADE_RUNNER -ne 'github-hosted') { throw 'Esta prueba requiere un runner descartable de GitHub.' }

$hive = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Registry32')
$shell = New-Object -ComObject WScript.Shell
foreach ($brand in 'BiblioTech', 'Yvotyhub') {
    $file = (Get-Item (Join-Path $Directory "Soporte-$brand-Windows.exe")).FullName
    $folder = Join-Path $env:LOCALAPPDATA "Soporte-$brand"
    $entry = "Software\Microsoft\Windows\CurrentVersion\Uninstall\Soporte-$brand"
    $link = Join-Path ([Environment]::GetFolderPath('Programs')) "Soporte $brand.lnk"
    if ((Test-Path $folder) -or (Test-Path $link) -or $hive.OpenSubKey($entry)) {
        throw "Ya hay una instalación de $brand en este perfil."
    }
    $organization = "Institución de prueba $brand"
    $key = $hive.CreateSubKey($entry)
    $key.SetValue('Organization', $organization)
    $key.Close()
    New-Item -ItemType Directory -Path $folder | Out-Null
    $assistant = Join-Path $folder 'Asistente.exe'
    Set-Content -LiteralPath $assistant -Value 'Archivo de la instalación simulada'
    $process = Start-Process -FilePath $file -ArgumentList '/S' -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Falló la actualización de $brand." }

    $extracted = Join-Path $env:RUNNER_TEMP "contenido-$brand"
    7z e -y "-o$extracted" $file Asistente.exe Asistente.msh | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "No se pudo leer el paquete de $brand." }
    foreach ($name in 'Asistente.exe', 'Asistente.msh') {
        if ((Get-FileHash (Join-Path $folder $name)).Hash -ne (Get-FileHash (Join-Path $extracted $name)).Hash) {
            throw "El archivo instalado no corresponde al candidato: $brand / $name"
        }
    }
    $key = $hive.OpenSubKey($entry)
    if ($key.GetValue('Organization') -cne $organization -or
        $key.GetValue('DisplayVersion') -ne (Get-Item $file).VersionInfo.ProductVersion) {
        throw "Se perdió el nombre o la versión de $brand."
    }
    $key.Close()
    $shortcut = $shell.CreateShortcut($link)
    if ($shortcut.TargetPath -ne $assistant -or
        $shortcut.Arguments -cne ('-visible -connect -l:es-AR -help:"{0} - {1}"' -f $brand, $organization)) {
        throw "El acceso de Inicio no conserva la marca y el nombre de $brand."
    }
    Write-Output "$brand verificado: reemplazo del ejecutable y del perfil, nombre, versión y acceso en Inicio."
}
$hive.Close()
