# Run only on the disposable Windows runner. No connection to MeshCentral is opened.
param([Parameter(Mandatory)][string] $Directory)
$ErrorActionPreference = 'Stop'
if ($env:UPGRADE_RUNNER -ne 'github-hosted') { throw 'Esta prueba requiere un runner descartable de GitHub.' }

$hive = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Registry32')
$shell = New-Object -ComObject WScript.Shell
# Exercise the pinned Assistant's own certificate loader without starting its UI or network.
$probeDir = Join-Path $env:RUNNER_TEMP 'identity-probe'
New-Item -ItemType Directory -Path $probeDir | Out-Null
$probe = Join-Path $probeDir 'Verify.exe'
$source = Join-Path $probeDir 'Verify.cs'
@'
using System;
using System.Reflection;
using System.Runtime.Serialization;
using System.Security.Cryptography.X509Certificates;
class Verify {
    static int Main(string[] args) {
        var type = Assembly.LoadFrom(args[0]).GetType("MeshAssistant.MeshCentralAgent", true);
        var agent = FormatterServices.GetUninitializedObject(type);
        var load = type.GetMethod("LoadAgentCertificate", BindingFlags.Instance | BindingFlags.NonPublic);
        using (var cert = (X509Certificate2)load.Invoke(agent, null)) {
            return cert.HasPrivateKey && cert.Thumbprint == args[1] ? 0 : 1;
        }
    }
}
'@ | Set-Content $source
& "$env:WINDIR/Microsoft.NET/Framework/v4.0.30319/csc.exe" /nologo "/out:$probe" $source
if ($LASTEXITCODE -ne 0) { throw 'Falló la compilación de la prueba del asistente oficial.' }
$identities = @()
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
    7z e -y "-o$extracted" $file Asistente.exe Asistente.msh Soporte.exe | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "No se pudo leer el paquete de $brand." }
    foreach ($name in 'Asistente.exe', 'Asistente.msh', 'Soporte.exe') {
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
    if ($shortcut.TargetPath -ne (Join-Path $folder 'Soporte.exe') -or
        $shortcut.Arguments -cne ('"{0} - {1}"' -f $brand, $organization)) {
        throw "El acceso de Inicio no conserva la marca y el nombre de $brand."
    }
    $identity = Join-Path $folder 'Asistente.p12'
    $acl = Get-Acl $identity
    if (!$acl.AreAccessRulesProtected -or $acl.Access.Count -ne 1) { throw "ACL inesperada en $brand." }
    $cert = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
        $identity, 'dummy', [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet)
    if (!$cert.HasPrivateKey) { throw "Falta identidad en $brand." }
    $identities += $cert.Thumbprint
    $installedProbe = Join-Path $folder 'Verify.exe'
    Copy-Item -LiteralPath $probe -Destination $installedProbe
    $probeCert = Join-Path $folder 'Verify.p12'
    New-Item -ItemType HardLink -Path $probeCert -Target $identity | Out-Null
    try {
        & $installedProbe $assistant $cert.Thumbprint
        if ($LASTEXITCODE -ne 0) { throw "El asistente oficial leyó otra identidad para $brand." }
    } finally { Remove-Item -LiteralPath $probeCert, $installedProbe; $cert.Dispose() }
    $before = (Get-FileHash $identity).Hash
    $update = Start-Process -FilePath $file -ArgumentList '/S' -Wait -PassThru
    if ($update.ExitCode -ne 0 -or (Get-FileHash $identity).Hash -ne $before) {
        throw "La reinstalación cambió la identidad de $brand."
    }
    Write-Output "$brand verificado: reemplazo del ejecutable y del perfil, nombre, versión y acceso en Inicio."
}
if (($identities | Select-Object -Unique).Count -ne 2) { throw 'Las marcas comparten una identidad.' }
$hive.Close()
