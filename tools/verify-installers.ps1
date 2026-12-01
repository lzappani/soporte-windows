[CmdletBinding()]
param(
    [Parameter(Mandatory)][string] $Directory,
    [switch] $Candidate
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
[xml]$policy = Get-Content -Raw (Join-Path $root 'signpath/artifact.xml')
$entries = $policy.DocumentElement.'zip-file'.'pe-file'
$results = foreach ($entry in $entries) {
    $file = Get-Item -LiteralPath (Join-Path $Directory $entry.path)
    $meta = $file.VersionInfo
    if ($meta.OriginalFilename -cne $entry.'original-filename' -or
        $meta.ProductName -cne $entry.'product-name' -or $meta.ProductVersion -cne $entry.'product-version') {
        throw "El producto o la versión de $($file.Name) difieren de la política de firma."
    }
    $sig = Get-AuthenticodeSignature -LiteralPath $file.FullName
    if ($Candidate) {
        if ($sig.Status -ne 'NotSigned') { throw "Estado inesperado del candidato: $($sig.Status)" }
    } elseif ($sig.Status -ne 'Valid' -or !$sig.TimeStamperCertificate) {
        throw "Falta una firma válida con sello de tiempo en $($file.Name)."
    }
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $($file.Name)"
}
$results | Set-Content -LiteralPath (Join-Path $Directory 'SHA256SUMS') -Encoding ascii
