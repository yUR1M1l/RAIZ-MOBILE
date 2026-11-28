@echo off
setlocal
cd /d "%~dp0"
title RAIZ Marketplace - Backend

echo ============================================
echo     RAIZ Marketplace - Backend FastAPI
echo ============================================
echo.
where python >nul 2>nul
if errorlevel 1 (
    echo [ERRO] Python nao encontrado. Instale o Python e marque Add Python to PATH.
    pause
    exit /b 1
)

if not exist ".venv\Scripts\python.exe" (
    echo [1/3] Criando ambiente virtual...
    python -m venv .venv
    if errorlevel 1 goto erro
)

set "PYTHON=.venv\Scripts\python.exe"
echo [2/3] Instalando/verificando dependencias...
"%PYTHON%" -m pip install -r "requirements.txt"
if errorlevel 1 goto erro

echo.
echo [3/3] Iniciando servidor em http://127.0.0.1:8000
echo Swagger: http://127.0.0.1:8000/docs
echo Pressione CTRL+C para encerrar.
echo.
"%PYTHON%" -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload
if errorlevel 1 goto erro
exit /b 0

:erro
echo.
echo [ERRO] Ocorreu um problema na inicializacao. Veja a mensagem acima.
pause
exit /b 1
