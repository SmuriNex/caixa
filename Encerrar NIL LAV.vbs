Option Explicit
Dim fso, baseDir, wmi, processes, process, stopped
Set fso = CreateObject("Scripting.FileSystemObject")
baseDir = fso.GetParentFolderName(WScript.ScriptFullName)
Set wmi = GetObject("winmgmts:\\.\root\cimv2")
Set processes = wmi.ExecQuery("SELECT ProcessId, CommandLine FROM Win32_Process WHERE Name = 'pythonw.exe'")
stopped = False
For Each process In processes
  If Not IsNull(process.CommandLine) Then
    If InStr(1,LCase(process.CommandLine),LCase(baseDir),1)>0 And (InStr(1,LCase(process.CommandLine),"desktop.py",1)>0 Or InStr(1,LCase(process.CommandLine),"scripts.server_hidden",1)>0) Then
      process.Terminate
      stopped = True
    End If
  End If
Next
If stopped Then
  MsgBox "NIL LAV Caixa foi encerrado.", vbInformation, "NIL LAV Caixa"
Else
  MsgBox "O sistema ja estava encerrado.", vbInformation, "NIL LAV Caixa"
End If
