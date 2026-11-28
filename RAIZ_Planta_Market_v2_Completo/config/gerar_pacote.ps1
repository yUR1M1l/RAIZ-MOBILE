param(
    [string]$Mode = "rapido" # "rapido" ou "completo"
)

$ErrorActionPreference = 'Stop'
$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
$desktop = [Environment]::GetFolderPath('Desktop')

# Exclusoes padrao de desenvolvimento (caches temporarios de build)
$commonExcludes = @(
    '--exclude=.idea',
    '--exclude=.dart_tool',
    '--exclude=build',
    '--exclude=.gradle',
    '--exclude=*.zip',
    '--exclude=*.tmp'
)

if ($Mode -eq "completo") {
    $zipName = "RAIZ_Planta_Market_v2_Completo.zip"
    $dest = Join-Path $desktop $zipName
    Write-Host "  [1/3] Preparando Pacote Completo (com APKs para celular)..." -ForegroundColor Cyan
    if (Test-Path $dest) { Remove-Item $dest -Force }

    Write-Host "  [2/3] Compactando ecossistema completo em alta velocidade..." -ForegroundColor Cyan
    
    if (Get-Command tar.exe -ErrorAction SilentlyContinue) {
        Push-Location $projectRoot
        tar.exe -a -c -f $dest @commonExcludes cliente vendedor entregador apps_mobile config database documentacao instaladores index.html login.html README.md LEIAME_BANCO_DE_DADOS.md INICIAR_PROJETO.bat INSTALADOR_E_CONFIGURADOR.bat GERAR_PACOTE_COLEGAS.bat LEIA_ME_PRIMEIROS_PASSOS.txt
        Pop-Location
    } else {
        $items = Get-ChildItem -Path $projectRoot | Where-Object { 
            $_.Name -ne '.idea' -and 
            $_.Name -ne 'RAIZ_Planta_Market_v2_Rapido.zip' -and 
            $_.Name -ne 'RAIZ_Planta_Market_v2_Completo.zip'
        } | ForEach-Object { $_.FullName }
        Compress-Archive -Path $items -DestinationPath $dest -CompressionLevel Optimal
    }

    $sizeMb = [math]::Round((Get-Item $dest).Length / 1MB, 2)
    Write-Host "  [3/3] Sucesso! Pacote completo gerado em: $dest ($sizeMb MB)" -ForegroundColor Green
} else {
    $zipName = "RAIZ_Planta_Market_v2_Rapido.zip"
    $dest = Join-Path $desktop $zipName
    Write-Host "  [1/3] Preparando Pacote Rapido (Web, Flutter, Banco - sem APKs pesados)..." -ForegroundColor Cyan
    if (Test-Path $dest) { Remove-Item $dest -Force }

    Write-Host "  [2/3] Compactando arquivos essenciais para envio agil..." -ForegroundColor Cyan

    if (Get-Command tar.exe -ErrorAction SilentlyContinue) {
        Push-Location $projectRoot
        tar.exe -a -c -f $dest @commonExcludes --exclude=instaladores cliente vendedor entregador apps_mobile config database documentacao index.html login.html README.md LEIAME_BANCO_DE_DADOS.md INICIAR_PROJETO.bat INSTALADOR_E_CONFIGURADOR.bat GERAR_PACOTE_COLEGAS.bat LEIA_ME_PRIMEIROS_PASSOS.txt
        Pop-Location
    } else {
        $items = Get-ChildItem -Path $projectRoot | Where-Object { 
            $_.Name -ne '.idea' -and 
            $_.Name -ne 'instaladores' -and 
            $_.Name -ne 'RAIZ_Planta_Market_v2_Rapido.zip' -and 
            $_.Name -ne 'RAIZ_Planta_Market_v2_Completo.zip'
        } | ForEach-Object { $_.FullName }
        Compress-Archive -Path $items -DestinationPath $dest -CompressionLevel Optimal
    }

    $sizeMb = [math]::Round((Get-Item $dest).Length / 1MB, 2)
    Write-Host "  [3/3] Sucesso! Pacote rapido gerado em: $dest ($sizeMb MB)" -ForegroundColor Green
}
