@echo off
rem JT-ATUALIZADOR-v1 (marca: sem ela o atualizador nao aceita a versao baixada)
setlocal
chcp 65001 >nul
title Atualizar JT Express

rem ===== De onde baixa (seu GitHub) =====
set "REPO=https://raw.githubusercontent.com/edxsnz/Chrome/main"
rem ======================================

rem Cores (sequencias ANSI, aceitas pelo cmd do Windows 10/11)
for /f %%e in ('echo prompt $E^| cmd') do set "ESC=%%e"
set "VERM=%ESC%[38;2;227;25;27m"
set "VERDE=%ESC%[92m"
set "AMAR=%ESC%[93m"
set "CINZA=%ESC%[90m"
set "NEGR=%ESC%[1m"
set "FIM=%ESC%[0m"

cls
echo.
echo   %VERM%%NEGR%╔════════════════════════════════════════════╗%FIM%
echo   %VERM%%NEGR%║   J^&T Express · Respostas Rápidas          ║%FIM%
echo   %VERM%%NEGR%║   Atualizador da extensão                  ║%FIM%
echo   %VERM%%NEGR%╚════════════════════════════════════════════╝%FIM%
echo.

rem O Windows 10/11 ja traz curl e tar; num PC muito antigo eles faltam
where curl >nul 2>&1 || (echo   %AMAR%Este Windows não tem o "curl". Atualize o Windows e rode de novo.%FIM% & goto erro)
where tar >nul 2>&1 || (echo   %AMAR%Este Windows não tem o "tar". Atualize o Windows e rode de novo.%FIM% & goto erro)

rem ===== 0) O proprio atualizador se atualiza =====
rem Baixa o atualizar-jt.bat do GitHub; se for diferente deste, se troca e abre
rem de novo (com /novo, para nao entrar em laco). Sem internet, GitHub fora ou
rem arquivo estranho (sem a marca do topo): segue com este mesmo.
if /i "%~1"=="/novo" goto comecar
set "BATNOVO=%TEMP%\jt-atualizar-%RANDOM%%RANDOM%.bat"
echo   %CINZA%Conferindo se o atualizador tem versão nova...%FIM%
curl -fsSL --connect-timeout 15 --max-time 60 -o "%BATNOVO%" "%REPO%/atualizar-jt.bat?t=%RANDOM%%RANDOM%" >nul 2>&1
if errorlevel 1 goto sem_bat_novo
findstr /b /c:"rem JT-ATUALIZADOR-v1" "%BATNOVO%" >nul 2>&1 || goto sem_bat_novo
fc /b "%BATNOVO%" "%~f0" >nul 2>&1 && goto sem_bat_novo
echo   %CINZA%Atualizador novo encontrado: trocando e abrindo de novo...%FIM%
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

echo   %CINZA%Documentos: %DOCS%%FIM%
if defined VANT echo   %CINZA%Versão instalada: %VANT%%FIM%

call :passo 1 "Baixando a extensão"
if exist "%ZIP%" del /q "%ZIP%"
curl -fSL --retry 2 --connect-timeout 20 -# -o "%ZIP%" "%REPO%/jt-express-extensao.zip?t=%RANDOM%%RANDOM%"
if errorlevel 1 (
  echo   %AMAR%O download falhou. A mensagem do curl está logo acima.%FIM%
  goto erro
)
rem o antivirus pode apagar o arquivo logo depois de baixar
timeout /t 2 /nobreak >nul
if not exist "%ZIP%" (
  echo   %AMAR%O arquivo baixado sumiu: o antivírus provavelmente apagou ou bloqueou.%FIM%
  echo   %AMAR%Veja em Segurança do Windows ^> Proteção contra vírus ^> Histórico de proteção.%FIM%
  goto erro
)
rem confere se o .zip veio inteiro antes de mexer na extensao antiga
tar -tf "%ZIP%" > "%LISTA%" 2>&1
if errorlevel 1 (
  echo   %AMAR%O .zip baixado não abre ^(veio cortado ou foi bloqueado^):%FIM%
  type "%LISTA%"
  del /q "%LISTA%" >nul 2>&1
  goto erro
)
findstr /i /c:"jt-express-extensao/manifest.json" "%LISTA%" >nul || (del /q "%LISTA%" >nul 2>&1 & echo   %AMAR%O .zip não tem a extensão dentro.%FIM% & goto erro)
del /q "%LISTA%" >nul 2>&1
call :ok "Baixada e conferida"

call :passo 2 "Trocando a extensão"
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
call :ok "Extensão nova no lugar"

call :passo 3 "Ligando o envio pelo cabo (celular no USB)"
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
if exist "%JTR%\usb\jt-usb.ps1" (call :ok "Pronto nos navegadores") else (echo         %AMAR%! Não consegui copiar o programa do cabo. O resto da extensão funciona normal.%FIM%)

rem Caminho da pasta na area de transferencia: e so colar (Ctrl+V) no "Carregar sem compactacao"
<nul set /p "=%PASTA%" | clip >nul 2>&1

title Atualizar JT Express – pronto
echo.
echo   %VERDE%%NEGR%════════════════════════════════════════════%FIM%
if defined VANT if defined VNOVA echo   %VERDE%%NEGR%✓ Atualizada: %VANT% → %VNOVA%%FIM%
if not defined VANT if defined VNOVA echo   %VERDE%%NEGR%✓ Instalada: versão %VNOVA%%FIM%
echo   %VERDE%%NEGR%════════════════════════════════════════════%FIM%
echo.
echo   %CINZA%Pasta: %PASTA%%FIM%
echo   %CINZA%(o caminho já está copiado: é só colar com Ctrl+V)%FIM%
echo.
echo   %NEGR%Já usava a extensão neste navegador?%FIM%
echo     Abra a página de extensões e clique em recarregar
echo     (a seta em círculo) na JT Express.
echo.
echo   %NEGR%Primeira vez neste PC?%FIM%
echo     1. Remova a JT Express antiga, se tiver.
echo     2. Ligue o "Modo do desenvolvedor" e clique em "Carregar sem compactação".
echo     3. Cole o caminho (Ctrl+V) ou escolha a pasta acima.
echo     4. Digite seu nome de novo na extensão.
echo.
echo   %CINZA%Aperte qualquer tecla para fechar.%FIM%
pause >nul
exit /b 0

:passo
title Atualizar JT Express – %~1/3
echo.
echo   %VERM%%NEGR%[%~1/3]%FIM% %NEGR%%~2%FIM%
exit /b

:ok
echo         %VERDE%✓%FIM% %~1
exit /b

:erro_pasta
echo.
echo   %VERM%%NEGR%✗ Não consegui apagar a pasta antiga (algum arquivo dela está aberto?).%FIM%
echo     A extensão antiga continua no lugar.
echo     Feche o que estiver usando a pasta e rode de novo.
echo.
echo   %CINZA%Aperte qualquer tecla para fechar.%FIM%
pause >nul
exit /b 1

:erro
title Atualizar JT Express – erro
echo.
echo   %VERM%%NEGR%✗ Não consegui terminar.%FIM%
echo     Confira a internet e se o arquivo está no GitHub:
echo     %CINZA%%REPO%/jt-express-extensao.zip%FIM%
echo.
echo   %CINZA%Aperte qualquer tecla para fechar.%FIM%
pause >nul
exit /b 1
