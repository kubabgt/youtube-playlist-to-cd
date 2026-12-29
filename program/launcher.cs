// launcher.cs - maly launcher uruchamiajacy okno GUI (program\gui.ps1)
// Kompilacja (robi to build-exe.ps1):
//   csc /target:winexe /out:"Pobieranie muzyki.exe" launcher.cs
using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

static class Launcher
{
    [STAThread]
    static void Main()
    {
        try
        {
            string dir = AppDomain.CurrentDomain.BaseDirectory;
            // launcher.exe lezy w korzeniu; skrypt w podfolderze program\
            string script = Path.Combine(dir, "program", "gui.ps1");
            if (!File.Exists(script))
            {
                // zapasowo: moze exe lezy obok gui.ps1
                string alt = Path.Combine(dir, "gui.ps1");
                if (File.Exists(alt)) { script = alt; }
                else
                {
                    MessageBox.Show("Nie znaleziono pliku:\n" + script,
                        "Pobieranie muzyki", MessageBoxButtons.OK, MessageBoxIcon.Error);
                    return;
                }
            }

            var psi = new ProcessStartInfo();
            psi.FileName = "powershell.exe";
            psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \""
                            + script + "\"";
            psi.UseShellExecute = false;
            psi.CreateNoWindow = true;
            psi.WorkingDirectory = dir;
            Process.Start(psi);
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Pobieranie muzyki - blad",
                MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }
}
