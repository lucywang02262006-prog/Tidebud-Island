using System;
using System.IO;
using System.Windows.Forms;
using System.Reflection;
using System.Diagnostics;
using System.Globalization;
using System.Runtime.InteropServices;
[assembly: AssemblyTitle("Tidebud Setup")]
[assembly: AssemblyVersion("0.5.5.0")]

class Setup {
    static string Tr(string zh,string en) {
        return CultureInfo.CurrentUICulture.TwoLetterISOLanguageName=="zh"?zh:en;
    }

    [STAThread]
    static int Main(string[] args) {
        bool test=args.Length==1 && args[0]=="--verify";
        try {
            string dir=test?Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"verify"):
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","Tidebud");
            string target=Path.Combine(dir,"Tidebud.exe");
            if(!test && MessageBox.Show(Tr("安装或更新《潮芽岛》并创建开始菜单快捷方式？","Install or update Tidebud and create a Start menu shortcut?")+"\n\n"+dir,
                 "Tidebud",MessageBoxButtons.OKCancel)!=DialogResult.OK)return 0;
            Directory.CreateDirectory(dir);
            foreach(string file in new[]{"Tidebud.exe","GODOT_LICENSE.txt","GODOT_COPYRIGHT.txt","README.md"}) {
                string path=Path.Combine(dir,file);
                string temp=path+"."+Guid.NewGuid().ToString("N");
                using(Stream src=Assembly.GetExecutingAssembly().GetManifestResourceStream(file))
                using(Stream dst=new FileStream(temp,FileMode.CreateNew,FileAccess.Write))src.CopyTo(dst);
                if(File.Exists(path)) File.Replace(temp,path,null);
                else File.Move(temp,path);
            }
            if(test)return 0;
            dynamic shell=Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
            dynamic shortcut=shell.CreateShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs),"Tidebud.lnk"));
            shortcut.TargetPath=target;
            shortcut.WorkingDirectory=dir;
            shortcut.Save();
            if(MessageBox.Show(Tr("安装完成。现在开始游戏？","Installed. Play now?"),"Tidebud",MessageBoxButtons.YesNo)==DialogResult.Yes)
                Process.Start(new ProcessStartInfo(target){WorkingDirectory=dir});
            return 0;
        } catch(Exception e) {
            if(!test)MessageBox.Show(e.Message,"Tidebud",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return 1;
        }
    }
}

