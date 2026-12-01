# Render each installer window on the Windows build machine before installation.
param([Parameter(Mandatory)][string] $Directory)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class InstallerWindow {
    [StructLayout(LayoutKind.Sequential)]
    public struct Bounds { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out Bounds rect);
    [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hwnd, IntPtr dc, uint flags);
    private delegate bool Visit(IntPtr window, IntPtr unused);
    [DllImport("user32.dll")] private static extern bool EnumChildWindows(IntPtr parent, Visit visit, IntPtr unused);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] private static extern int GetClassName(IntPtr window, System.Text.StringBuilder cls, int length);
    public static bool HasField(IntPtr parent) {
        if (parent == IntPtr.Zero) return false;
        bool found = false;
        EnumChildWindows(parent, delegate(IntPtr child, IntPtr unused) {
            var name = new System.Text.StringBuilder(64);
            GetClassName(child, name, name.Capacity);
            found = name.ToString() == "Edit";
            return !found;
        }, IntPtr.Zero);
        return found;
    }
}
'@
function Save-ProductWindow($proc, $output, $expectedTitle) {
    try {
        $limit = [DateTime]::UtcNow.AddSeconds(20)
        do {
            Start-Sleep -Milliseconds 250
            $proc.Refresh()
            $hwnd = $proc.MainWindowHandle
            $ready = if ($expectedTitle) { $hwnd -ne [IntPtr]::Zero -and $proc.MainWindowTitle -ceq $expectedTitle } else { [InstallerWindow]::HasField($hwnd) }
        } until ($ready -or [DateTime]::UtcNow -gt $limit)
        if (!$ready) { throw "No apareció la ventana esperada para $output. Título visible: $($proc.MainWindowTitle)" }
        $rect = New-Object InstallerWindow+Bounds
        if (!([InstallerWindow]::GetWindowRect($hwnd, [ref]$rect))) { throw 'Falta la ventana' }
        $image = [Drawing.Bitmap]::new(($rect.Right-$rect.Left), ($rect.Bottom-$rect.Top))
        $graphics = [Drawing.Graphics]::FromImage($image)
        $dc = $graphics.GetHdc()
        try {
            if (!([InstallerWindow]::PrintWindow($hwnd, $dc, 2))) { throw 'No se pudo capturar la ventana' }
        } finally { $graphics.ReleaseHdc($dc); $graphics.Dispose() }
        try { $image.Save($output, [Drawing.Imaging.ImageFormat]::Png) }
        finally { $image.Dispose() }
    } finally {
        if (!$proc.HasExited) { $proc.Kill(); $proc.WaitForExit() }
        $proc.Dispose()
    }
}

foreach ($brand in 'BiblioTech','Yvotyhub') {
    $file = Join-Path $Directory "Soporte-$brand-Windows.exe"
    Save-ProductWindow (Start-Process -FilePath $file -PassThru) (Join-Path $Directory "$brand.png") $null

    $preview = Join-Path $env:RUNNER_TEMP ("vista-" + [guid]::NewGuid())
    New-Item -ItemType Directory -Path $preview | Out-Null
    7z e -y "-o$preview" $file Asistente.exe Asistente.msh | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Falló la extracción del candidato' }
    $msh = Join-Path $preview 'Asistente.msh'
    $lines = Get-Content -LiteralPath $msh
    $title = "Soporte $brand"
    if ($lines -cnotcontains "Title=$title") { throw "Falta el título de $brand" }
    $image = @($lines | Where-Object { $_.StartsWith('Image=') })
    if ($image.Count -ne 1) { throw "Falta el logo de $brand" }
    # Exercise the real UI offline. Use a separate copy of the profile with a
    # loopback destination, an inert group and pin, and automatic connection off.
    $dummy = '00' * 48
    @("MeshID=0x$dummy", "ServerID=$dummy", 'MeshServer=wss://127.0.0.1:1/agent.ashx',
      'AutoConnect=0', "Title=$title", $image[0]) | Set-Content -LiteralPath $msh -Encoding ascii
    $exe = Join-Path $preview 'Asistente.exe'
    $client = Start-Process -FilePath $exe -WorkingDirectory $preview -ArgumentList '-visible','-noupdate','-l:es-AR' -PassThru
    Save-ProductWindow $client (Join-Path $Directory "Asistente-$brand.png") $title
}
