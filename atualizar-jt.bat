@echo off
rem JT-ATUALIZADOR-v1 (marca: sem ela o atualizador nao aceita a versao baixada)
setlocal
chcp 65001 >nul
title Atualizar JT Express

rem ===== De onde baixa (seu GitHub) =====
set "REPO=https://raw.githubusercontent.com/edxsnz/Chrome/main"
rem ======================================

rem O Windows 10/11 ja traz curl e tar; num PC muito antigo eles faltam
where curl >nul 2>&1 || (echo. & echo Este Windows nao tem o "curl". Atualize o Windows e rode de novo. & goto erro)
where tar >nul 2>&1 || (echo. & echo Este Windows nao tem o "tar". Atualize o Windows e rode de novo. & goto erro)

rem ===== 0) O proprio atualizador se atualiza =====
rem Baixa o atualizar-jt.bat do GitHub; se for diferente deste, se troca e abre
rem de novo (com /novo, para nao entrar em laco). Sem internet, GitHub fora ou
rem arquivo estranho (sem a marca do topo): segue com este mesmo.
if /i "%~1"=="/novo" goto comecar
set "BATNOVO=%TEMP%\jt-atualizar-%RANDOM%%RANDOM%.bat"
echo Conferindo se o atualizador tem versao nova...
curl -fsSL --connect-timeout 15 --max-time 60 -o "%BATNOVO%" "%REPO%/atualizar-jt.bat?t=%RANDOM%%RANDOM%" >nul 2>&1
if errorlevel 1 goto sem_bat_novo
findstr /b /c:"rem JT-ATUALIZADOR-v1" "%BATNOVO%" >nul 2>&1 || goto sem_bat_novo
fc /b "%BATNOVO%" "%~f0" >nul 2>&1 && goto sem_bat_novo
echo Atualizador novo encontrado: trocando e abrindo de novo...
rem Tudo numa linha so: o cmd ja leu a linha inteira antes de o arquivo ser
rem trocado, e chamar o .bat sem "call" passa a vez para o novo (este nao volta).
copy /y "%BATNOVO%" "%~f0" >nul 2>&1 && (del /q "%BATNOVO%" >nul 2>&1 & "%~f0" /novo)
rem Nao deu para trocar (pasta protegida?): roda a versao nova direto do TEMP desta vez
"%BATNOVO%" /novo
:sem_bat_novo
if defined BATNOVO if exist "%BATNOVO%" del /q "%BATNOVO%" >nul 2>&1
:comecar

rem Pasta Documentos de quem estiver usando (funciona em qualquer PC,
rem inclusive quando os Documentos ficam no OneDrive)
for /f "usebackq delims=" %%D in (`powershell -NoProfile -Command "[Console]::OutputEncoding=[Text.Encoding]::UTF8; [Environment]::GetFolderPath('MyDocuments')"`) do set "DOCS=%%D"
if not defined DOCS set "DOCS=%USERPROFILE%\Documents"
if not exist "%DOCS%" goto erro

set "ZIP=%DOCS%\jt-express-extensao.zip"
set "PASTA=%DOCS%\jt-express-extensao"
set "NOVA=%DOCS%\jt-express-extensao.novo"
set "LISTA=%TEMP%\jt-lista-%RANDOM%%RANDOM%.txt"

rem Versao instalada agora (se houver)
set "VANT="
if exist "%PASTA%\manifest.json" for /f "tokens=2 delims=:, " %%V in ('findstr /c:"\"version\"" "%PASTA%\manifest.json"') do set "VANT=%%~V"

echo.
echo Documentos: "%DOCS%"
if defined VANT echo Versao instalada: %VANT%
echo.
echo [1/5] Baixando a extensao...
if exist "%ZIP%" del /q "%ZIP%"
curl -fSL --retry 2 --connect-timeout 20 -# -o "%ZIP%" "%REPO%/jt-express-extensao.zip?t=%RANDOM%%RANDOM%"
if errorlevel 1 (
  echo.
  echo O download falhou. A mensagem do curl esta logo acima.
  goto erro
)
rem o antivirus pode apagar o arquivo logo depois de baixar
timeout /t 2 /nobreak >nul
if not exist "%ZIP%" (
  echo.
  echo O arquivo baixado sumiu: o antivirus provavelmente apagou ou bloqueou.
  echo Veja em Seguranca do Windows ^> Protecao contra virus ^> Historico de protecao.
  goto erro
)
rem confere se o .zip veio inteiro antes de mexer na extensao antiga
tar -tf "%ZIP%" > "%LISTA%" 2>&1
if errorlevel 1 (
  echo.
  echo O .zip baixado nao abre ^(veio cortado ou foi bloqueado^):
  type "%LISTA%"
  del /q "%LISTA%" >nul 2>&1
  goto erro
)
findstr /i /c:"jt-express-extensao/manifest.json" "%LISTA%" >nul || (del /q "%LISTA%" >nul 2>&1 & echo. & echo O .zip nao tem a extensao dentro. & goto erro)
del /q "%LISTA%" >nul 2>&1

echo [2/5] Trocando a extensao...
rem Extrai primeiro numa pasta ao lado e confere; so depois apaga a antiga.
rem Se algo falhar no meio, a extensao antiga continua funcionando.
if exist "%NOVA%" rmdir /s /q "%NOVA%"
mkdir "%NOVA%" || goto erro
tar -xf "%ZIP%" -C "%NOVA%" || (rmdir /s /q "%NOVA%" & goto erro)
if not exist "%NOVA%\jt-express-extensao\manifest.json" (rmdir /s /q "%NOVA%" & goto erro)
set "VNOVA="
for /f "tokens=2 delims=:, " %%V in ('findstr /c:"\"version\"" "%NOVA%\jt-express-extensao\manifest.json"') do set "VNOVA=%%~V"
if exist "%PASTA%" rmdir /s /q "%PASTA%"
if exist "%PASTA%" (rmdir /s /q "%NOVA%" & goto erro_pasta)
move "%NOVA%\jt-express-extensao" "%PASTA%" >nul || tar -xf "%ZIP%" -C "%DOCS%"
rmdir /s /q "%NOVA%" >nul 2>&1
if not exist "%PASTA%\manifest.json" goto erro
del /q "%ZIP%"

echo [3/5] Removendo o JT Bipe (Autobipe descontinuado), se ainda estiver neste PC...
rem Fecha o programa e o adb que vinham com ele
taskkill /im JT-Bipe.exe /f >nul 2>&1
if exist "%LOCALAPPDATA%\JTBipe\adb\adb.exe" "%LOCALAPPDATA%\JTBipe\adb\adb.exe" kill-server >nul 2>&1
rem Tira o registro do JT Bipe de todos os navegadores (o que nao existir e ignorado)
for %%K in ("Google\Chrome" "Microsoft\Edge" "BraveSoftware\Brave-Browser" "Chromium" "Vivaldi" "Opera Software" "Opera Software\Opera GX Stable" "Yandex\YandexBrowser" "Thorium" "CentBrowser" "The Browser Company\Arc") do (
  reg delete "HKCU\Software\%%~K\NativeMessagingHosts\com.jtexpress.bipe" /f >nul 2>&1
)
rem Apaga a pasta do JT Bipe (adb, registro e arquivos dele)
if exist "%LOCALAPPDATA%\JTBipe" (
  timeout /t 1 /nobreak >nul
  rmdir /s /q "%LOCALAPPDATA%\JTBipe" >nul 2>&1
)
rem O JT-Bipe.exe antigo, de quando ficava solto nos Documentos
if exist "%DOCS%\JT-Bipe.exe" del /q "%DOCS%\JT-Bipe.exe" >nul 2>&1

echo [4/5] Registrando o "Pelo cabo" (mandar os codigos para o celular pelo USB)...
rem O host fica em %LOCALAPPDATA%\JTRespostas (fora dos Documentos/OneDrive).
rem O adb (Android Platform Tools, do Google) e baixado pelo proprio host no 1o uso.
set "JTR=%LOCALAPPDATA%\JTRespostas"
rem Fecha o host antigo, se estiver aberto, para poder trocar os arquivos
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='powershell.exe'\" | Where-Object { $_.CommandLine -like '*jt-usb.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }" >nul 2>&1
if not exist "%JTR%\usb" mkdir "%JTR%\usb" >nul 2>&1
copy /y "%PASTA%\usb\jt-usb.ps1" "%JTR%\usb\jt-usb.ps1" >nul 2>&1
copy /y "%PASTA%\usb\jt-usb.bat" "%JTR%\usb\jt-usb.bat" >nul 2>&1
powershell -NoProfile -Command "$b=Join-Path $env:LOCALAPPDATA 'JTRespostas'; $m=[ordered]@{name='com.jtexpress.respostas.usb'; description='JT Respostas Rapidas - Pelo cabo'; path=(Join-Path $b 'usb\jt-usb.bat'); type='stdio'; allowed_origins=@('chrome-extension://caolkdhekpnghlfcihnmcpclkplajffi/')}; [IO.File]::WriteAllText((Join-Path $b 'com.jtexpress.respostas.usb.json'), ($m | ConvertTo-Json), (New-Object Text.UTF8Encoding $false))" >nul 2>&1
for %%K in ("Google\Chrome" "Microsoft\Edge" "BraveSoftware\Brave-Browser" "Chromium" "Vivaldi" "Opera Software" "Opera Software\Opera GX Stable" "Yandex\YandexBrowser" "Thorium" "CentBrowser" "The Browser Company\Arc") do (
  reg add "HKCU\Software\%%~K\NativeMessagingHosts\com.jtexpress.respostas.usb" /ve /t REG_SZ /d "%JTR%\com.jtexpress.respostas.usb.json" /f >nul 2>&1
)
if not exist "%JTR%\usb\jt-usb.ps1" echo   Aviso: nao consegui copiar o programa do cabo. O resto da extensao funciona normal.

rem Caminho da pasta na area de transferencia: e so colar (Ctrl+V) no "Carregar sem compactacao"
<nul set /p "=%PASTA%" | clip >nul 2>&1

echo [5/5] Pronto!
echo.
if defined VANT if defined VNOVA echo   Versao: %VANT% -^> %VNOVA%
if not defined VANT if defined VNOVA echo   Versao: %VNOVA%
echo   Extensao: "%PASTA%"
echo   (o caminho da pasta ja esta copiado: Ctrl+V para colar)
echo.
echo No navegador (Chrome, Brave, Edge, Opera...), abra a pagina de extensoes e clique em recarregar (seta em circulo)
echo na extensao JT Express.
echo.
echo 1a vez neste PC (ou vindo de uma versao antiga, que tinha outro ID):
echo   1. Remova a extensao JT Express antiga.
echo   2. Ligue o "Modo do desenvolvedor" e clique em "Carregar sem compactacao".
echo   3. Cole o caminho (Ctrl+V) ou escolha a pasta "%PASTA%"
echo   4. Digite seu nome de novo na extensao.
echo.
pause
exit /b 0

:erro_pasta
echo.
echo ERRO: nao consegui apagar a pasta antiga ^(algum arquivo dela esta aberto?^).
echo A extensao antiga continua no lugar.
echo Feche o que estiver usando a pasta e rode de novo.
pause
exit /b 1

:erro
echo.
echo ERRO: nao consegui terminar. Confira a internet e se o arquivo esta no GitHub:
echo   %REPO%/jt-express-extensao.zip
pause
exit /b 1
