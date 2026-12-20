@echo off
chcp 65001 >nul
setlocal EnableDelayedExpansion
set "VERSAO=v1.1.1"
title Sistema de Backup Pre-Formatacao - GSTI %VERSAO%

:: ============================================================================
:: 1. VERIFICAR PRIVILEGIOS DE ADMINISTRADOR
:: ============================================================================
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [!] Este script precisa ser executado como Administrador.
    echo     Solicitando elevacao...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

:: ============================================================================
:: 2. CONFIGURACAO INICIAL E DATA/HORA
:: ============================================================================
for /f "delims=" %%I in ('powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd_HH-mm'"') do set "DATA_HORA=%%I"
set "NOME_PC=%COMPUTERNAME%"

:MENU_INICIAL
cls
echo ============================================================================
echo   SISTEMA DE BACKUP E RESTAURACAO (ROBOCOPY) - GSTI %VERSAO%
echo ============================================================================
echo   Computador: %NOME_PC%
echo   Data/Hora : %DATA_HORA%
echo   Executando de: %~dp0
echo ============================================================================
echo.
echo   [1] Fazer Backup (Pre-Formatacao)
echo   [2] Restaurar Backup (Pos-Formatacao)
echo   [3] Executar PowerShell (irm https://get.activated.win | iex)
echo   [4] Sair
echo.
set /p "MODO=Escolha uma opcao (1-4): "
if "%MODO%"=="2" goto RESTAURAR_BACKUP
if "%MODO%"=="3" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://get.activated.win | iex"
    pause
    goto MENU_INICIAL
)
if "%MODO%"=="4" exit /b
if not "%MODO%"=="1" goto MENU_INICIAL
cls

:: ============================================================================
:: 3. ESCOLHER O DESTINO DO BACKUP
:: ============================================================================
:ESCOLHER_DESTINO
echo Onde deseja salvar o backup?
echo.
echo   [1] Selecionar pasta na janela do Windows (HD externo, pendrive, rede)
echo   [2] Digitar caminho manualmente (Ex: \\Servidor\Backups)
echo   [3] Salvar na mesma unidade deste pendrive/script (%~d0\Backups)
echo   [4] Sair
echo.
set /p "OPCAO=Escolha uma opcao (1-4): "

if "%OPCAO%"=="1" (
    echo.
    echo Abrindo janela para selecao de pasta...
    set "DESTINO_BASE="
    for /f "usebackq delims=" %%F in (`powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.FolderBrowserDialog; $f.Description = 'Selecione a pasta onde o backup sera salvo'; $f.ShowNewFolderButton = $true; if ($f.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost=$true})) -eq 'OK') { $f.SelectedPath }"`) do set "DESTINO_BASE=%%F"
    if "!DESTINO_BASE!"=="" (
        echo [!] Nenhuma pasta selecionada.
        echo.
        goto ESCOLHER_DESTINO
    )
) else if "%OPCAO%"=="2" (
    echo.
    set /p "DESTINO_BASE=Digite o caminho de destino (sem aspas): "
) else if "%OPCAO%"=="3" (
    set "DESTINO_BASE=%~d0\Backups"
) else if "%OPCAO%"=="4" (
    exit /b
) else (
    echo Opcao invalida!
    echo.
    goto ESCOLHER_DESTINO
)

:: Remove barra invertida no final, se houver
if "%DESTINO_BASE:~-1%"=="\" set "DESTINO_BASE=%DESTINO_BASE:~0,-1%"

set "PASTA_DESTINO=%DESTINO_BASE%\GSTI_%NOME_PC%_%DATA_HORA%"

echo.
echo O backup sera salvo em:
echo   "%PASTA_DESTINO%"
echo.
set /p "CONFIRMA=Confirma? (S/N): "
if /i not "%CONFIRMA%"=="S" goto ESCOLHER_DESTINO

if not exist "%PASTA_DESTINO%" (
    mkdir "%PASTA_DESTINO%" 2>nul
    if %errorlevel% neq 0 (
        echo [ERRO] Nao foi possivel criar a pasta de destino. Verifique o caminho ou permissao de rede.
        pause
        goto ESCOLHER_DESTINO
    )
)

set "LOG_FILE=%PASTA_DESTINO%\Backup_Log_%NOME_PC%.txt"

:: ============================================================================
:: 4. PARAMETROS DO ROBOCOPY
:: ============================================================================
:: /E       = Copia subpastas, incluindo vazias
:: /COPY:DAT= Copia Dados, Atributos e Carimbos de data/hora (NAO copia permissoes NTFS/SIDs antigos!)
:: /DCOPY:DAT= Copia atributos e datas das pastas
:: /XJ      = Exclui Junction Points (evita loops infinitos em C:\Users)
:: /R:2     = Tenta apenas 2 vezes em arquivos em uso
:: /W:2     = Espera 2 segundos entre tentativas
:: /MT:8    = Copia multithread (8 threads simultaneas - muito mais rapido)
:: /NP      = Nao mostra porcentagem no log (deixa o log limpo)
:: /TEE     = Mostra na tela e grava no arquivo de log
set "ROBO_OPTS=/E /COPY:DAT /DCOPY:DAT /XJ /R:2 /W:2 /MT:8 /NP /TEE /LOG+:"%LOG_FILE%""

:: Pastas e arquivos temporarios/bloqueados para ignorar dentro de C:\Users (inclui AppData para ser rapido)
set "EXCLUIR_USERS=/XD "AppData" "Temp" "Temporary Internet Files" "INetCache" "History" "Cache" "CrashDumps" "OneDriveTemp" "Packages" "WindowsApps" /XF "ntuser.dat*" "usrclass.dat*" "*.tmp" "hiberfil.sys" "pagefile.sys" "swapfile.sys""

echo.
echo ============================================================================
echo   INICIANDO BACKUP... (Nao feche esta janela)
echo ============================================================================
echo.

:: ============================================================================
:: 4.5. RELATORIO DO SISTEMA (VERSAO WINDOWS, CHAVE E SOFTWARES INSTALADOS)
:: ============================================================================
set "RELATORIO_FILE=%PASTA_DESTINO%\Relatorio_Sistema_%NOME_PC%.txt"
echo [0/3] Gerando relatorio do sistema (Windows, Chave e Softwares)...
powershell -NoProfile -Command ^
  "$out = @();" ^
  "$out += '============================================================================';" ^
  "$out += 'RELATORIO DO SISTEMA - ' + $env:COMPUTERNAME;" ^
  "$out += 'Data: ' + (Get-Date -Format 'dd/MM/yyyy HH:mm:ss');" ^
  "$out += '============================================================================';" ^
  "$os = Get-CimInstance Win32_OperatingSystem;" ^
  "$out += 'Sistema Operacional : ' + $os.Caption;" ^
  "$out += 'Versao / Build      : ' + $os.Version + ' (Build ' + $os.BuildNumber + ')';" ^
  "$out += 'Arquitetura         : ' + $os.OSArchitecture;" ^
  "$sls = Get-CimInstance SoftwareLicensingService;" ^
  "$chaveOEM = if ($sls.OA3xOriginalProductKey) { $sls.OA3xOriginalProductKey } else { 'Nao encontrada na BIOS/UEFI' };" ^
  "$out += 'Chave OEM (BIOS)    : ' + $chaveOEM;" ^
  "$out += '';" ^
  "$out += '--- Status de Licenca (slmgr /dli) ---';" ^
  "$out += (cscript //nologo \"$env:windir\system32\slmgr.vbs\" /dli | Out-String).Trim();" ^
  "$out += '';" ^
  "$out += '============================================================================';" ^
  "$out += 'SOFTWARES INSTALADOS';" ^
  "$out += '============================================================================';" ^
  "$paths = @('HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*');" ^
  "$apps = Get-ItemProperty $paths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Sort-Object DisplayName -Unique | ForEach-Object { '{0} (v{1})' -f $_.DisplayName, $_.DisplayVersion };" ^
  "$out += $apps;" ^
  "$out | Out-File -FilePath '%RELATORIO_FILE%' -Encoding UTF8"

:: ============================================================================
:: 5. EXECUCAO DOS BACKUPS
:: ============================================================================

:: --- 1. C:\Users ---
if exist "C:\Users" (
    echo [1/3] Copiando C:\Users - sem AppData...
    robocopy "C:\Users" "%PASTA_DESTINO%\Users" %ROBO_OPTS% %EXCLUIR_USERS%

    echo     Salvando favoritos dos navegadores - Chrome, Edge, Brave...
    for /d %%U in ("C:\Users\*") do (
        set "UNAME=%%~nxU"
        if exist "%%U\AppData\Local\Google\Chrome\User Data\Default\Bookmarks" (
            mkdir "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!" 2>nul
            copy /y "%%U\AppData\Local\Google\Chrome\User Data\Default\Bookmarks" "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!\Chrome_Bookmarks" >nul
        )
        if exist "%%U\AppData\Local\Microsoft\Edge\User Data\Default\Bookmarks" (
            mkdir "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!" 2>nul
            copy /y "%%U\AppData\Local\Microsoft\Edge\User Data\Default\Bookmarks" "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!\Edge_Bookmarks" >nul
        )
        if exist "%%U\AppData\Local\BraveSoftware\Brave-Browser\User Data\Default\Bookmarks" (
            mkdir "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!" 2>nul
            copy /y "%%U\AppData\Local\BraveSoftware\Brave-Browser\User Data\Default\Bookmarks" "%PASTA_DESTINO%\Favoritos_Navegadores\!UNAME!\Brave_Bookmarks" >nul
        )
    )
) else (
    echo [!] C:\Users nao encontrado.
)

:: --- 2. C:\Arquivos de Programas RFB ---
if exist "C:\Arquivos de Programas RFB" (
    echo [2/3] Copiando C:\Arquivos de Programas RFB ...
    robocopy "C:\Arquivos de Programas RFB" "%PASTA_DESTINO%\Arquivos de Programas RFB" %ROBO_OPTS%
) else (
    echo [2/3] Pasta C:\Arquivos de Programas RFB nao existe neste PC. Pulando...
)

:: --- 3. Pastas Extras Comuns (Descomente ou adicione conforme necessidade) ---
set "EXTRAS=C:\Sped C:\Dados C:\Backup C:\Certificados"
echo [3/3] Verificando pastas extras (%EXTRAS%)...
for %%P in (%EXTRAS%) do (
    if exist "%%P" (
        echo     Copiando %%P ...
        for %%F in ("%%P") do set "NOME_PASTA=%%~nxF"
        robocopy "%%P" "%PASTA_DESTINO%\!NOME_PASTA!" %ROBO_OPTS%
    )
)

:: ============================================================================
:: 6. FINALIZACAO E VERIFICACAO DE LOG
:: ============================================================================
echo.
echo ============================================================================
echo   BACKUP CONCLUIDO!
echo ============================================================================
echo   Destino : %PASTA_DESTINO%
echo   Log     : %LOG_FILE%
echo.
echo   DICA: Arquivos copiados com /COPY:DAT nao carregam permissoes antigas
echo   de usuario, podendo ser movidos livremente para qualquer HDD ou PC.
echo ============================================================================
pause
exit /b

:: ============================================================================
:: 7. RESTAURACAO DE BACKUP (POS-FORMATACAO)
:: ============================================================================
:RESTAURAR_BACKUP
cls
echo ============================================================================
echo   RESTAURAR BACKUP - GSTI
echo ============================================================================
echo.
echo Abrindo janela para selecionar a pasta do backup (Ex: GSTI_PC_...)...
set "PASTA_ORIGEM="
for /f "usebackq delims=" %%F in (`powershell -NoProfile -Command "Add-Type -AssemblyName System.Windows.Forms; $f = New-Object System.Windows.Forms.FolderBrowserDialog; $f.Description = 'Selecione a pasta do backup (GSTI_...)'; $f.ShowNewFolderButton = $false; if ($f.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost=$true})) -eq 'OK') { $f.SelectedPath }"`) do set "PASTA_ORIGEM=%%F"

if "!PASTA_ORIGEM!"=="" (
    echo [!] Nenhuma pasta selecionada.
    pause
    exit /b
)

set "LOG_RESTORE=%PASTA_ORIGEM%\Restore_Log_%NOME_PC%.txt"
set "ROBO_RESTORE=/E /COPY:DAT /DCOPY:DAT /XJ /R:2 /W:2 /MT:8 /NP /TEE /LOG+:"%LOG_RESTORE%""

echo.
echo Pasta selecionada: "!PASTA_ORIGEM!"
echo.

:: --- 1. Restaurar Usuario ---
if exist "!PASTA_ORIGEM!\Users" (
    echo Usuarios encontrados no backup:
    echo ------------------------------------------------------------------------
    for /d %%U in ("!PASTA_ORIGEM!\Users\*") do (
        set "UNAME=%%~nxU"
        if /i not "!UNAME!"=="Public" if /i not "!UNAME!"=="Default" if /i not "!UNAME!"=="Default User" if /i not "!UNAME!"=="All Users" (
            echo   - !UNAME!
        )
    )
    echo ------------------------------------------------------------------------
    set /p "USER_ANTIGO=Digite o nome da pasta do usuario ANTIGO no backup (ou Enter para pular): "
    if not "!USER_ANTIGO!"=="" (
        if exist "!PASTA_ORIGEM!\Users\!USER_ANTIGO!" (
            echo.
            echo Usuario atual logado: "%USERPROFILE%"
            set "USER_DESTINO=%USERPROFILE%"
            set /p "USER_NOVO=Restaurar para qual pasta? (Enter para "%USERPROFILE%" ou digite C:\Users\Nome): "
            if not "!USER_NOVO!"=="" set "USER_DESTINO=!USER_NOVO!"

            echo.
            echo Restaurando pastas pessoais de "!USER_ANTIGO!" para "!USER_DESTINO!"...
            for %%D in (Desktop Documents Downloads Pictures Videos Music Favorites Contacts Links) do (
                if exist "!PASTA_ORIGEM!\Users\!USER_ANTIGO!\%%D" (
                    echo   - Restaurando %%D ...
                    robocopy "!PASTA_ORIGEM!\Users\!USER_ANTIGO!\%%D" "!USER_DESTINO!\%%D" %ROBO_RESTORE%
                )
            )
            if exist "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Chrome_Bookmarks" (
                echo   - Restaurando favoritos do Google Chrome ...
                mkdir "!USER_DESTINO!\AppData\Local\Google\Chrome\User Data\Default" 2>nul
                copy /y "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Chrome_Bookmarks" "!USER_DESTINO!\AppData\Local\Google\Chrome\User Data\Default\Bookmarks" >nul
            )
            if exist "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Edge_Bookmarks" (
                echo   - Restaurando favoritos do Microsoft Edge ...
                mkdir "!USER_DESTINO!\AppData\Local\Microsoft\Edge\User Data\Default" 2>nul
                copy /y "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Edge_Bookmarks" "!USER_DESTINO!\AppData\Local\Microsoft\Edge\User Data\Default\Bookmarks" >nul
            )
            if exist "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Brave_Bookmarks" (
                echo   - Restaurando favoritos do Brave ...
                mkdir "!USER_DESTINO!\AppData\Local\BraveSoftware\Brave-Browser\User Data\Default" 2>nul
                copy /y "!PASTA_ORIGEM!\Favoritos_Navegadores\!USER_ANTIGO!\Brave_Bookmarks" "!USER_DESTINO!\AppData\Local\BraveSoftware\Brave-Browser\User Data\Default\Bookmarks" >nul
            )
        ) else (
            echo [!] Usuario "!USER_ANTIGO!" nao encontrado no backup.
        )
    )
)

:: --- 2. Restaurar C:\Arquivos de Programas RFB ---
if exist "!PASTA_ORIGEM!\Arquivos de Programas RFB" (
    echo.
    echo Restaurando C:\Arquivos de Programas RFB ...
    robocopy "!PASTA_ORIGEM!\Arquivos de Programas RFB" "C:\Arquivos de Programas RFB" %ROBO_RESTORE%
)

:: --- 3. Restaurar Pastas Extras ---
for %%P in (Sped Dados Backup Certificados) do (
    if exist "!PASTA_ORIGEM!\%%P" (
        echo Restaurando C:\%%P ...
        robocopy "!PASTA_ORIGEM!\%%P" "C:\%%P" %ROBO_RESTORE%
    )
)

echo.
echo ============================================================================
echo   RESTAURACAO CONCLUIDA!
echo ============================================================================
echo   Log salvo em: %LOG_RESTORE%
echo ============================================================================
pause
exit /b
