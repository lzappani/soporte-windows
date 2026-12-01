using System;
using System.Diagnostics;
using System.IO;
using System.Security.AccessControl;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Security.Principal;
using System.Windows.Forms;

internal static class AssistantIdentity {
    // MeshCentral Assistant's portable PKCS#12 format. Its confidentiality relies on the Windows ACL.
    private const string PortablePassword = "dummy";

    private static void Validate(string path) {
        using (var cert = new X509Certificate2(path, PortablePassword, X509KeyStorageFlags.EphemeralKeySet))
        using (RSA key = cert.GetRSAPrivateKey()) {
            if (key == null || key.KeySize < 2048) throw new CryptographicException("Identidad inválida.");
        }
    }

    private static void Prepare(string path) {
        if (File.Exists(path)) { Validate(path); return; }
        string temp = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
        try {
            var acl = new FileSecurity();
            acl.SetAccessRuleProtection(true, false);
            acl.AddAccessRule(new FileSystemAccessRule(WindowsIdentity.GetCurrent().User,
                FileSystemRights.FullControl, AccessControlType.Allow));
            using (RSA rsa = new RSACng(3072)) {
                var req = new CertificateRequest("CN=MeshAgent", rsa, HashAlgorithmName.SHA384, RSASignaturePadding.Pkcs1);
                using (var cert = req.CreateSelfSigned(DateTimeOffset.UtcNow.AddDays(-1), DateTimeOffset.UtcNow.AddYears(20)))
                using (var file = new FileStream(temp, FileMode.CreateNew, FileSystemRights.Write,
                    FileShare.None, 4096, FileOptions.None, acl)) {
                    byte[] bytes = cert.Export(X509ContentType.Pkcs12, PortablePassword);
                    try { file.Write(bytes, 0, bytes.Length); file.Flush(true); }
                    finally { Array.Clear(bytes, 0, bytes.Length); }
                }
            }
            Validate(temp);
            try { File.Move(temp, path); }
            catch (IOException) { if (!File.Exists(path)) throw; } // Another installer may have finished first.
            Validate(path);
        } finally { File.Delete(temp); }
    }

    [STAThread]
    private static int Main(string[] args) {
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        string path = Path.Combine(folder, "Asistente.p12");
        bool prepare = args.Length == 1 && args[0] == "--prepare";
        try {
            if (prepare) { Prepare(path); return 0; }
            Validate(path);
            if (args.Length != 1 || args[0].Length == 0 || args[0].IndexOfAny(new[] {'"', '\\', '\r', '\n'}) >= 0)
                throw new ArgumentException("El acceso de Inicio no contiene una solicitud válida.");
            System.Threading.Mutex assistant;
            if (System.Threading.Mutex.TryOpenExisting("MeshCentralAssistantSingletonMutex", out assistant)) {
                assistant.Dispose();
                MessageBox.Show("Elegí Salir en el asistente abierto antes de abrir el de la otra marca.", "Soporte");
                return 0;
            }
        } catch (Exception) {
            if (!prepare) MessageBox.Show("No se pudo validar la identidad de este asistente. Volvé a ejecutar el instalador de la marca.", "Soporte");
            return 1;
        }
        try {
            Process.Start(new ProcessStartInfo {
                FileName = Path.Combine(folder, "Asistente.exe"), WorkingDirectory = folder, UseShellExecute = false,
                Arguments = "-visible -connect -noupdate -l:es-AR -help:\"" + args[0] + "\""
            });
            return 0;
        } catch (Exception) {
            MessageBox.Show("No se pudo abrir el asistente de soporte.", "Soporte");
            return 1;
        }
    }
}
