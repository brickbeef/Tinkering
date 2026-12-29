' Silent launcher: opens the Space Hulk WinForms GUI with no console window.
Option Explicit
Dim sh, fso, scriptDir, cmd
Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & scriptDir & "\spacehulk-launcher.ps1"""
sh.Run cmd, 0, False
