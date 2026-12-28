$ErrorActionPreference='Stop'
Push-Location (Split-Path $PSScriptRoot)
try {
    $version = ([regex]::Match((Get-Content game/project.godot -Raw),'config/version="([^"]+)"')).Groups[1].Value
    if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Missing game version' }
    $share='dist/share'
    $win="$share/Tidebud-$version-Windows-x64.zip"
    $mac="$share/Tidebud-$version-macOS.zip"
    New-Item -Type Directory -Force -Path $share,dist/screenshots,dist/art-kits | Out-Null
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
    & $compiler /nologo /codepage:65001 /target:winexe /win32icon:.build\icon.ico /out:dist\Tidebud-Setup.exe /resource:dist\Tidebud.exe,Tidebud.exe /resource:game\GODOT_LICENSE.txt,GODOT_LICENSE.txt /resource:game\GODOT_COPYRIGHT.txt,GODOT_COPYRIGHT.txt /resource:tools\Play.txt,README.md tools\Setup.cs
    if ($LASTEXITCODE -ne 0) { throw 'Setup compilation failed' }
    Copy-Item game/GODOT*.txt -Destination dist
    Copy-Item tools/Play.txt dist/README.md
    foreach ($shot in 'actions','automation','bag','book','build','combined','en','farm','growing','layout','orchard','pets','plant','produce','quantity','rain','shop','slots','title','water','zoom'){
        if(Test-Path ".build/$shot.png"){ Move-Item -LiteralPath ".build/$shot.png" -Destination "dist/screenshots/$shot.png" -Force }
    }
    $result = Start-Process -FilePath .\dist\Tidebud-Setup.exe -ArgumentList '--verify' -PassThru -Wait -WindowStyle Hidden
    if ($result.ExitCode -ne 0) { throw 'Extraction failed' }
    foreach ($name in 'Tidebud.exe','GODOT_LICENSE.txt','GODOT_COPYRIGHT.txt','README.md'){
        if ((Get-FileHash "dist/$name").Hash -ne (Get-FileHash "dist/verify/$name").Hash) { throw "Payload mismatch $name" }
    }
    Compress-Archive -LiteralPath dist/Tidebud.exe,tools/Play.txt,game/GODOT_LICENSE.txt,game/GODOT_COPYRIGHT.txt -DestinationPath $win -Force
    if(Test-Path dist/Tidebud-macOS.zip){
        # Append outside the signed .app. Preserve Unix permissions on the original executable.
        Copy-Item dist/Tidebud-macOS.zip $mac -Force
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip=[IO.Compression.ZipFile]::OpenRead((Resolve-Path $mac).Path)
        try {
            if (-not $zip.GetEntry('Tidebud.app/Contents/MacOS/Tidebud')) { throw 'Mac executable missing' }
        } finally { $zip.Dispose() }
        & python -c "import sys,zipfile,pathlib; z=zipfile.ZipFile(sys.argv[1],'a',zipfile.ZIP_DEFLATED); [z.write(p,pathlib.Path(p).name) for p in sys.argv[2:]]; z.close()" $mac tools/Play.txt game/GODOT_LICENSE.txt game/GODOT_COPYRIGHT.txt
        if ($LASTEXITCODE -ne 0) { throw 'Mac ZIP failed' }
    }
    if (!(Test-Path $mac)) { throw 'Export macOS before packaging' }
    Get-FileHash $win,$mac,dist/Tidebud.exe,dist/Tidebud-Setup.exe | ForEach-Object { $_.Hash+'  '+$_.Path.Substring((Resolve-Path dist).Path.Length+1) } | Set-Content dist/SHA256SUMS.txt
    foreach ($name in 'Tidebud.exe','GODOT_LICENSE.txt','GODOT_COPYRIGHT.txt','README.md'){
        Remove-Item -LiteralPath "dist/verify/$name"
    }
    [IO.Directory]::Delete((Resolve-Path dist/verify).Path)
} finally {
    Pop-Location
}
