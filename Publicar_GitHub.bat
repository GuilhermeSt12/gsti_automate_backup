@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Publicar Alteracoes no GitHub - GSTI

echo ============================================================================
echo   PUBLICAR ALTERACOES NO GITHUB - GSTI
echo ============================================================================
echo.
git status -s
echo.

set /p "MSG=Digite a mensagem do commit (ou Enter para 'Atualizacao'): "
if "%MSG%"=="" set "MSG=Atualizacao"

echo.
echo [1/3] Adicionando arquivos...
git add .

echo [2/3] Criando commit...
git commit -m "%MSG%"

echo [3/3] Enviando para o GitHub (origin main)...
git push origin main

echo.
echo ============================================================================
echo   CONCLUIDO!
echo ============================================================================
pause
