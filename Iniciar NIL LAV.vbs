Option Explicit
Dim shell, fso, baseDir, pythonw
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
baseDir = fso.GetParentFolderName(WScript.ScriptFullName)
pythonw = baseDir & "\.venv\Scripts\pythonw.exe"
If Not fso.FileExists(pythonw) Then
  MsgBox "Execute primeiro a instalacao descrita no README.", vbExclamation, "NIL LAV Caixa"
  WScript.Quit 1
End If
shell.CurrentDirectory = baseDir
shell.Run Chr(34) & pythonw & Chr(34) & " desktop.py", 0, False
