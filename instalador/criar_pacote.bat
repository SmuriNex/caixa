@echo off
setlocal
cd /d "%~dp0.."
echo Preparando o aplicativo NIL LAV Caixa...
.venv\Scripts\python.exe -m pip install "pyinstaller>=6.15,<7.0"
if errorlevel 1 goto erro

.venv\Scripts\python.exe -m PyInstaller --noconfirm --clean --windowed --name "NIL LAV Caixa" ^
  --add-data "app\templates;app\templates" ^
  --add-data "app\static;app\static" ^
  --add-data "logo;logo" ^
  --collect-all webview ^
  desktop.py
if errorlevel 1 goto erro

if exist "instalador\NIL LAV Caixa" rmdir /s /q "instalador\NIL LAV Caixa"
xcopy "dist\NIL LAV Caixa" "instalador\NIL LAV Caixa\" /e /i /y >nul
if exist "data\nil_lav_caixa.db" (
  if not exist "instalador\NIL LAV Caixa\data" mkdir "instalador\NIL LAV Caixa\data"
  copy /y "data\nil_lav_caixa.db" "instalador\NIL LAV Caixa\data\nil_lav_caixa.db" >nul
)
if exist "instalador\NIL-LAV-Caixa-Windows.zip" del /q "instalador\NIL-LAV-Caixa-Windows.zip"
powershell -NoProfile -Command "Start-Sleep -Seconds 3"
powershell -NoProfile -Command "$ErrorActionPreference='Stop'; Compress-Archive -Path 'instalador\NIL LAV Caixa' -DestinationPath 'instalador\NIL-LAV-Caixa-Windows.zip' -Force"
if errorlevel 1 goto erro
echo.
echo Pacote criado em instalador\NIL-LAV-Caixa-Windows.zip
exit /b 0

:erro
echo Nao foi possivel gerar o pacote.
exit /b 1
