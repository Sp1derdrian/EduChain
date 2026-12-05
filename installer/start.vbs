Set shell = CreateObject("WScript.Shell")
Set fileSystem = CreateObject("Scripting.FileSystemObject")
toolsDirectory = fileSystem.GetParentFolderName(WScript.ScriptFullName)
appDirectory = fileSystem.GetParentFolderName(toolsDirectory)
nodeExecutable = appDirectory & "\runtime\node.exe"
launcher = toolsDirectory & "\launcher.js"
shell.Run """" & nodeExecutable & """ """ & launcher & """ start", 0, False
