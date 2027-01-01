@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
set "VK_ICD_FILENAMES="
for /d %%D in ("%ProgramFiles(x86)%\Microsoft\Edge\Application\*") do (
  if exist "%%D\vk_swiftshader_icd.json" set "VK_ICD_FILENAMES=%%D\vk_swiftshader_icd.json"
)
if not defined VK_ICD_FILENAMES (
  echo No se encontro SwiftShader. Abre project.godot en Godot 4.7 con una GPU compatible.
  pause
  exit /b 1
)
if not exist ".godot\imported\valle.png-*.ctex" (
  "%ENGINE%" --headless --path . --import
  if errorlevel 1 exit /b 1
)
"%ENGINE%" --path . --rendering-method forward_plus --rendering-driver vulkan %*
endlocal
