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
            AutoScaleDimensions = new SizeF(96, 96);
            Font = new Font("Segoe UI", 10);
            BackColor = SystemColors.Window;
            ForeColor = SystemColors.WindowText;
            ClientSize = new Size(568, 414);
            var logo = new PictureBox { Left=28, Top=20, Width=178, Height=48, SizeMode=PictureBoxSizeMode.Zoom };
            logo.Load(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Assets", "Marca.png"));
            Controls.Add(logo);
            Controls.Add(new Label { Text="Solicitar asistencia", Left=28, Top=84, Width=512, Height=40, Font=new Font(Font.FontFamily, 19, FontStyle.Bold) });
            Controls.Add(new Label { Text="Nombre de la empresa o institución", Left=28, Top=140, Width=512, Height=25 });
            field.SetBounds(28, 169, 512, 32);
            field.Font = new Font(Font.FontFamily, 12);
            field.AccessibleName = "Nombre de la empresa o institución";
            field.MaxLength = 80; field.Text = initial; field.TabIndex = 0; Controls.Add(field);
            error.SetBounds(28, 203, 512, 35); Controls.Add(error);
            Controls.Add(new Label { Left=28, Top=242, Width=512, Height=65,
                Text="Compartís con BiblioTech este nombre, tu usuario de Windows y datos de tu equipo. Cuando el técnico pida acceso al escritorio, podés aceptar o rechazar." });
            var privacy = new LinkLabel { Text="Privacidad del asistente", Left=28, Top=303, Width=220, Height=26, TabIndex=3 };
            privacy.LinkClicked += delegate {
                Process.Start(new ProcessStartInfo("https://github.com/lzappani/soporte-windows/blob/main/store/PRIVACIDAD.md") { UseShellExecute = true });
            };
            Controls.Add(privacy);
            var cancel = new Button { Text="Cancelar", DialogResult=DialogResult.Cancel, TabIndex=2 };
            cancel.SetBounds(272, 348, 104, 40); Controls.Add(cancel);
            start.Text = "Abrir asistente"; start.DialogResult = DialogResult.OK; start.TabIndex = 1;
            if (!SystemInformation.HighContrast) {
                cancel.FlatStyle = FlatStyle.Flat;
                cancel.FlatAppearance.BorderColor = Color.FromArgb(152, 163, 157);
                start.FlatStyle = FlatStyle.Flat;
                start.FlatAppearance.BorderSize = 0;
                start.BackColor = Color.FromArgb(17, 107, 54);
                start.ForeColor = Color.White;
            }
            start.SetBounds(388, 348, 152, 40); Controls.Add(start);
            AcceptButton = start; CancelButton = cancel;
            field.TextChanged += delegate { UpdateInput(); };
            Shown += delegate { field.Focus(); };
            UpdateInput();
        }
        void UpdateInput() {
            start.Enabled = Organization != null;
            error.Text = start.Enabled || field.Text.Length == 0 ? "El técnico verá este nombre en tu solicitud." : "Revisá el nombre. Evitá comillas dobles, barras invertidas y signos < o >.";
        }
    }
}
