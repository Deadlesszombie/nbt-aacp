# Build the Windows installer: installer\dist\NBT-AndroidAuto-Installer\, the installer's scripts and payload as plain files,
# python.org's own Python (signed by the Python Software Foundation) with paramiko beside them, and a .cmd that starts it.
# No PyInstaller: an unsigned .exe made with it is taken for malware (Defender, Bitdefender; discussion 391).
# Needs: python installer\make_payload.py run first (installer\payload\manifest.json); -Python: one installed from python.org.
param([string]$Python = 'python')
$ErrorActionPreference = 'Stop'
if (-not (Test-Path "$PSScriptRoot\payload\manifest.json")) { throw 'payload missing: run python installer\make_payload.py' }
$from = & $Python -c "import sys; print(sys.base_prefix)"
$out = "$PSScriptRoot\dist\NBT-AndroidAuto-Installer"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory "$out\python" | Out-Null

Copy-Item "$from\pythonw.exe", "$from\python.exe", "$from\python3*.dll", "$from\vcruntime*.dll", "$from\LICENSE.txt" "$out\python"
if (Test-Path "$from\abi3t-compat") { Copy-Item "$from\abi3t-compat\python3t.dll" "$out\python" }   # 3.15: cryptography's
robocopy "$from\DLLs" "$out\python\DLLs" /E /XF _test*.pyd *.ico /NFL /NDL /NJH /NJS | Out-Null
robocopy "$from\Lib" "$out\python\Lib" /E /XD __pycache__ site-packages test idlelib turtledemo ensurepip pydoc_data lib2to3 venv /NFL /NDL /NJH /NJS | Out-Null
robocopy "$from\tcl" "$out\python\tcl" /E /XD tzdata demos nmake tix* /XF *.lib *.sh /NFL /NDL /NJH /NJS | Out-Null
$global:LASTEXITCODE = 0   # robocopy's 1 is "copied"
$bad = Get-ChildItem "$out\python" -Recurse -Include *.exe, *.dll, *.pyd | Get-AuthenticodeSignature | Where-Object Status -ne 'Valid'
if ($bad) { throw "not python.org's signed Python: $($bad.Path -join ', ')" }

& $Python -m pip install --quiet --disable-pip-version-check --no-compile --only-binary :all: --target "$out\python\Lib\site-packages" -r "$PSScriptRoot\requirements.txt"
if ($LASTEXITCODE -ne 0) { throw 'pip failed' }
Remove-Item "$out\python\Lib\site-packages\bin" -Recurse -ErrorAction SilentlyContinue   # cffi's command line tool, an unsigned .exe
Copy-Item "$PSScriptRoot\nbt_aa_installer.py", "$PSScriptRoot\nbt_ssh_unlock.py", "$PSScriptRoot\README.md", "$PSScriptRoot\NOTICE.md" $out
Copy-Item "$PSScriptRoot\payload" "$out\payload" -Recurse
Set-Content "$out\NBT-AndroidAuto-Installer.cmd" -Encoding ascii -Value '@echo off',
    'if not exist "%~dp0python\pythonw.exe" (echo Unpack the whole zip first, then start this file in the unpacked folder.& pause & exit /b 1)',
    'start "" "%~dp0python\pythonw.exe" -I "%~dp0nbt_aa_installer.py"'
& "$out\python\python.exe" -I -B -c "import tkinter, paramiko; tkinter.Tcl()"
if ($LASTEXITCODE -ne 0) { throw 'the packed Python does not start' }
Get-ChildItem $out -Recurse -File | Measure-Object Length -Sum | Select-Object Count, Sum
