Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
d = fso.GetParentFolderName(WScript.ScriptFullName)
If WScript.Arguments.Count > 0 Then
  If WScript.Arguments(0) = "/atalho" Then
    Set l = sh.CreateShortcut(sh.SpecialFolders("Desktop") & "\GSTX Cleaner.lnk")
    l.TargetPath = "wscript.exe"
    l.Arguments = """" & d & "\GSTX-Cleaner.vbs"""
    l.IconLocation = d & "\GSTX.ico"
    l.WorkingDirectory = d
    l.Description = "GSTX Cleaner pc"
    l.Save
    WScript.Quit
  End If
End If
sh.Run "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & d & "\GSTX-Cleaner.ps1""", 0, False
