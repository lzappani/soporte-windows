using System;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Text;
using System.Windows.Forms;
using Microsoft.Win32;

namespace BiblioTech.Store {
    internal static class Launcher {
        internal const string SettingsKey = @"Software\BiblioTech\SoporteStore";
        internal const string LegacyKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\Soporte-BiblioTech";

        internal static string NormalizeName(string input) {
            if (String.IsNullOrWhiteSpace(input)) return null;
            string name;
            try { name = input.Trim().Normalize(NormalizationForm.FormC); }
            catch (ArgumentException) { return null; }
            if (name.Length > 80 || name.IndexOfAny(new char[] {'"', '\\', '<', '>'}) >= 0) return null;
            foreach (char c in name) {
                var category = CharUnicodeInfo.GetUnicodeCategory(c);
                if (Char.IsControl(c) || category == UnicodeCategory.Format ||
                    category == UnicodeCategory.LineSeparator || category == UnicodeCategory.ParagraphSeparator) return null;
            }
            return name;
        }

        internal static string ReadName(string subkey) {
            using (RegistryKey key = Registry.CurrentUser.OpenSubKey(subkey)) {
                return key == null ? null : NormalizeName(key.GetValue("Organization") as string);
            }
        }

        internal static void Open(string settings, string legacy, bool edit, Func<string,string> prompt, Action<string> launch) {
            string name = ReadName(settings);
            if (name == null || edit) {
                name = NormalizeName(prompt(name ?? ReadName(legacy) ?? ""));
                if (name == null) return;
                using (RegistryKey key = Registry.CurrentUser.CreateSubKey(settings)) {
                    key.SetValue("Organization", name);
                }
            }
            launch(name);
        }

        internal static ProcessStartInfo StartInfo(string name) {
            string folder = AppDomain.CurrentDomain.BaseDirectory;
            return new ProcessStartInfo {
                FileName = Path.Combine(folder, "Asistente.exe"),
                WorkingDirectory = folder,
                UseShellExecute = false,
                Arguments = "-visible -connect -noupdate -l:es-AR -help:\"BiblioTech - " + name + "\""
            };
        }

        [STAThread]
        static void Main() {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            try {
                System.Threading.Mutex assistant;
                if (System.Threading.Mutex.TryOpenExisting("MeshCentralAssistantSingletonMutex", out assistant)) {
                    assistant.Dispose();
                    MessageBox.Show("Ya hay un asistente de soporte abierto. Podés usarlo o elegir Salir en su menú antes de abrir Soporte BiblioTech.", "Soporte BiblioTech");
                    return;
                }
                Open(SettingsKey, LegacyKey, (Control.ModifierKeys & Keys.Shift) != 0, initial => {
                    using (var form = new OrganizationForm(initial)) {
                        return form.ShowDialog() == DialogResult.OK ? form.Organization : null;
                    }
                }, name => Process.Start(StartInfo(name)));
            } catch (Exception ex) {
                MessageBox.Show("No se pudo abrir el asistente. " + ex.Message, "Soporte BiblioTech", MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
        }
    }

    internal sealed class OrganizationForm : Form {
        readonly TextBox field = new TextBox();
        readonly Button start = new Button();
        readonly Label error = new Label();
        internal string Organization { get { return Launcher.NormalizeName(field.Text); } }
        internal OrganizationForm(string initial) {
            Text = "Soporte BiblioTech";
            AutoScaleMode = AutoScaleMode.Dpi;
            StartPosition = FormStartPosition.CenterScreen;
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MinimizeBox = false; MaximizeBox = false;
            Font = SystemFonts.MessageBoxFont;
            ClientSize = new Size(480, 308);
            var logo = new PictureBox { Left=24, Top=16, Width=176, Height=50, SizeMode=PictureBoxSizeMode.Zoom };
            logo.ImageLocation = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Assets", "Marca.png");
            Controls.Add(logo);
            Controls.Add(new Label { Text="Nombre de la empresa o institución", Left=24, Top=82, Width=432, Height=22 });
            field.SetBounds(24, 107, 432, 26);
            field.AccessibleName = "Nombre de la empresa o institución";
            field.MaxLength = 80; field.Text = initial; Controls.Add(field);
            error.SetBounds(24, 139, 432, 32); Controls.Add(error);
            Controls.Add(new Label { Left=24, Top=175, Width=432, Height=65,
                Text="Al abrir el asistente, BiblioTech recibe este nombre, los de tu PC y tu usuario de Windows, y datos técnicos del equipo. Cuando el técnico solicite ver tu escritorio, podés aceptar o rechazar." });
            var cancel = new Button { Text="Cancelar", DialogResult=DialogResult.Cancel };
            cancel.SetBounds(202, 253, 94, 32); Controls.Add(cancel);
            start.Text = "Abrir asistente"; start.DialogResult = DialogResult.OK;
            start.SetBounds(304, 253, 152, 32); Controls.Add(start);
            AcceptButton = start; CancelButton = cancel;
            field.TextChanged += delegate { UpdateInput(); };
            Shown += delegate { field.Focus(); };
            UpdateInput();
        }
        void UpdateInput() {
            start.Enabled = Organization != null;
            error.Text = start.Enabled || field.Text.Length == 0 ? "" : "Ingresá un nombre válido, sin comillas dobles, barras invertidas ni signos < o >.";
        }
    }
}
