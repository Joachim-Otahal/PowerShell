<# :
@echo this is a powershell script with a .cmd header. Therefore the first characters cause an error message in CMD.exe
@echo off
@Set "ScriptName=%~n0"
@Set "ScriptLocation=%~f0"
:start
@Set "input=%~1"
@title %ScriptName% %input%
@powershell -Command "Invoke-Expression ([String]::Join([char]10,(Get-Content \"%ScriptLocation%\")))"
@shift
@if not "%~1" == "" goto start
@title DONE! %ScriptName% %input%
@pause
@goto :eof
#>

# Alle "Zone-Identifier" entfernen, rekursiv
# Joachim Otahal, year 2025

$TargetDirectory=$env:input
if ($TargetDirectory.Length -lt 3) {
    Clear
    Write-Host ''
    Write-Host ' This tool removes the "Zone.Identifier" Stream, also known as "Marked from web" or'
    Write-Host ' "Why do I have to untick UBLOCK for every download?"'
    Write-Host ''
    Write-Host ' Two ways to use:'
    Write-Host '   1. Drag and Drop the directorie(s) you want tho be treated, recursively'
    Write-Host '   2. Install in "SendTo", so you can right-click ever directory or file to clear'
    Write-Host ''
    Write-Host ' I can help you with the latter...'
    Write-Host ' Install this nice convinient too to your "SendTo" option?'
    $ReadHost = Read-Host ' Yes or Ja, everything else no'
    if ($ReadHost -like "y*" -or $ReadHost -like "j*") {
        $SendTo = [environment]::getfolderpath('SendTo')
        Copy-Item "$($env:ScriptLocation)" -Destination $SendTo -Force -Verbose
    }
} else {
    Write-Verbose "Checking $TargetDirectory" -Verbose
    $Counter1 = 0
    $Counter2 = 0
    $Error.Clear()
    Get-ChildItem -Path $TargetDirectory -File -Force -Recurse |
    foreach {
        $Counter1++
    	# Write-Verbose "File $($_.FullName)" -Verbose
    	# Debug "The tag present in the reparse point buffer is invalid" aka "Analysepunktpuffer blah"
        # Solution was: run chkdsk.exe /f...
        $Item = Get-Item -Stream "Zone.Identifier" -LiteralPath $_.FullName -Erroraction Ignore
        if ($Error.Count -gt 0) {
            $Error.RemoveAt(0)
            Write-Verbose "Error Get-Item at $($_.FullName)" -Verbose
        }
    	if ($item) {
            Remove-Item -Force -LiteralPath $Item.FileName -Stream $Item.Stream -Verbose
            $Counter2++
            if ($Error.Count -gt 0) {
                $Error.RemoveAt(0)
                Write-Verbose "Error Remove-Item at $($Item.FileName)" -Verbose
            }
        }
    }
    Write-Verbose "Checked $Counter1 Files, Removed Zone.Identifier Stream from $Counter2 Files." -Verbose
}
