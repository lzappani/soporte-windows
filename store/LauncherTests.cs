using System;
using System.Linq;
using System.Drawing;
using System.Drawing.Imaging;
using System.Windows.Forms;
using Microsoft.Win32;

namespace BiblioTech.Store {
    internal static class LauncherTests {
        static void Check(bool condition, string message) {
            if (!condition) throw new Exception(message);
        }

        static string UnexpectedPrompt(string value) { throw new Exception("Solicitud inesperada de nombre"); }

        [STAThread]
        static void Main(string[] args) {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string root = @"Software\BiblioTech.Tests\" + Guid.NewGuid();
            string settings = root + @"\Store";
            string legacy = root + @"\Web";
            int launches = 0;
            string lastName = null;
            Action<string> record = name => { lastName = name; launches++; };
            try {
                Launcher.Open(settings, legacy, false, initial => null, record);
                Check(launches == 0 && Launcher.ReadName(settings) == null, "Cancelar primer uso");
                using (var key = Registry.CurrentUser.CreateSubKey(legacy)) key.SetValue("Organization", "Nombre anterior");
                Launcher.Open(settings, legacy, false, initial => {
                    Check(initial == "Nombre anterior", "Nombre sugerido");
                    return " Biblioteca de Prueba ";
                }, record);
                Check(lastName == "Biblioteca de Prueba" && launches == 1, "Primer inicio");
                Launcher.Open(settings, legacy, false, UnexpectedPrompt, record);
                Check(lastName == "Biblioteca de Prueba" && launches == 2, "Segundo inicio");
                Launcher.Open(settings, legacy, true, initial => null, record);
                Check(launches == 2 && Launcher.ReadName(settings) == lastName, "Edición cancelada");
                Launcher.Open(settings, legacy, true, initial => "Institución Córdoba", record);
                Check(launches == 3 && Launcher.ReadName(settings) == "Institución Córdoba", "Edición confirmada");
                Check(Launcher.NormalizeName("A\"B") == null && Launcher.NormalizeName(new string('a',81)) == null, "Validación");
                var info = Launcher.StartInfo(lastName);
                Check(!info.UseShellExecute && info.Arguments == "-visible -connect -noupdate -l:es-AR -help:\"BiblioTech - Institución Córdoba\"", "Solicitud atendida");
                using (var form = new OrganizationForm("")) {
                    bool ok = false;
                    form.Shown += delegate {
                        var field = form.Controls.OfType<TextBox>().Single();
                        var button = (Button)form.AcceptButton;
                        bool blankDisabled = !button.Enabled;
                        field.Text = "Biblioteca de Prueba";
                        ok = blankDisabled && button.Enabled && field.AccessibleName == "Nombre de la empresa o institución";
                        form.BeginInvoke((MethodInvoker)delegate {
                            using (var image = new Bitmap(form.Width, form.Height)) {
                                form.DrawToBitmap(image, new Rectangle(Point.Empty, form.Size));
                                image.Save(args[0], ImageFormat.Png);
                            }
                            button.PerformClick();
                        });
                    };
                    Check(form.ShowDialog() == DialogResult.OK && ok && form.Organization == "Biblioteca de Prueba", "Formulario");
                }
            } finally { Registry.CurrentUser.DeleteSubKeyTree(root, false); }
            Console.WriteLine("OK: formulario, cancelación, migración, persistencia, edición y argumentos");
        }
    }
}
