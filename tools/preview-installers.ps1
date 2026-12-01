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
foreach ($brand in 'BiblioTech','Yvotyhub') {
    $file = Join-Path $Directory "Soporte-$brand-Windows.exe"
    $proc = Start-Process -FilePath $file -PassThru
    try {
        $limit = [DateTime]::UtcNow.AddSeconds(20)
        do {
            Start-Sleep -Milliseconds 250
            $proc.Refresh()
            $hwnd = $proc.MainWindowHandle
            $ready = [InstallerWindow]::HasField($hwnd)
        } until ($ready -or [DateTime]::UtcNow -gt $limit)
        if (!$ready) { throw "No apareció el formulario de $brand" }
        $rect = New-Object InstallerWindow+Bounds
        if (!([InstallerWindow]::GetWindowRect($hwnd, [ref]$rect))) { throw 'Falta la ventana' }
        $image = [Drawing.Bitmap]::new(($rect.Right-$rect.Left), ($rect.Bottom-$rect.Top))
        $graphics = [Drawing.Graphics]::FromImage($image)
        $dc = $graphics.GetHdc()
        try {
            if (!([InstallerWindow]::PrintWindow($hwnd, $dc, 2))) { throw 'No se pudo capturar la ventana' }
        } finally { $graphics.ReleaseHdc($dc); $graphics.Dispose() }
        try { $image.Save((Join-Path $Directory "$brand.png"), [Drawing.Imaging.ImageFormat]::Png) }
        finally { $image.Dispose() }
    } finally {
        if (!$proc.HasExited) { $proc.Kill(); $proc.WaitForExit() }
        $proc.Dispose()
    }
}
