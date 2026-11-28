# Script de criacao de atalhos para o ecossistema RAIZ
$ErrorActionPreference = 'SilentlyContinue'

$desktop = [Environment]::GetFolderPath('Desktop')
$wsh = New-Object -ComObject WScript.Shell
$root = (Get-Item $PSScriptRoot).Parent.FullName

try {
    # 1. Atalho para iniciar o servidor e abrir o sistema
    $sc1 = $wsh.CreateShortcut("$desktop\RAIZ - Iniciar Ecossistema.lnk")
    $sc1.TargetPath = "$root\INICIAR_PROJETO.bat"
    $sc1.WorkingDirectory = $root
    $sc1.Description = "Inicia o servidor e abre o marketplace RAIZ"
    $sc1.Save()

    # 2. Atalhos diretos para os Web Apps / PWAs
    $sc2 = $wsh.CreateShortcut("$desktop\RAIZ - App do Cliente.url")
    $sc2.TargetPath = "http://localhost:3000/cliente/index.html"
    $sc2.Save()

    $sc3 = $wsh.CreateShortcut("$desktop\RAIZ - App do Vendedor.url")
    $sc3.TargetPath = "http://localhost:3000/vendedor/index.html"
    $sc3.Save()

    $sc4 = $wsh.CreateShortcut("$desktop\RAIZ - App do Entregador.url")
    $sc4.TargetPath = "http://localhost:3000/entregador/index.html"
    $sc4.Save()

    $sc5 = $wsh.CreateShortcut("$desktop\RAIZ - Login e Cadastro.url")
    $sc5.TargetPath = "http://localhost:3000/login.html"
    $sc5.Save()

    Write-Host "  [OK] 5 atalhos criados com sucesso na sua Area de Trabalho!" -ForegroundColor Green
} catch {
    Write-Host "  [AVISO] Ocorreu uma falha ao criar atalhos: $_" -ForegroundColor Yellow
}
