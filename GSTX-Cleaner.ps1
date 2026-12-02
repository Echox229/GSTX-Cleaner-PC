# ====================================================================
#  GSTX CLEANER PC  (by: GSTX)
#  Limpeza, seguranca e atualizacao do Windows em uma janela so.
#  Roda neste PC, com a janela mostrando o andamento em tempo real.
# ====================================================================
#
#  INDICE (use Ctrl+F e procure por "BLOCO 4", por exemplo):
#    BLOCO  1 - Pedir permissao de administrador
#    BLOCO  2 - Configuracoes (versao, etapas, categorias de limpeza)
#    BLOCO  3 - Visual da janela (XAML)
#    BLOCO  4 - Motor da varredura: as 8 etapas
#    BLOCO  5 - Estado compartilhado (ponte entre motor e janela)
#    BLOCO  6 - Carregar a janela e os controles
#    BLOCO  7 - Caixas de selecao das etapas
#    BLOCO  8 - Janelas auxiliares (arquivos, desinstalador, previa, inicializacao,
#               historico, suspeitos, ferramentas: espaco, performance, check-up,
#               disco, bateria, internet, reparos, atalhos). O logo embutido
#               (imagem em texto) fica logo antes do BLOCO 3.
#    BLOCO  9 - Funcoes de apoio (nota de saude, ponto de restauracao, relatorio HTML)
#    BLOCO 10 - Atualizacao da tela a cada 0,5 s (timer)
#    BLOCO 11 - Botoes (o que cada clique faz)
#    BLOCO 12 - Abrir a janela
#
#  DICA: no Bloco de Notas, ative Formatar > Quebra automatica de linha.
# ====================================================================

Add-Type -AssemblyName PresentationFramework
# ====================================================================
#  BLOCO 1 - PEDIR PERMISSAO DE ADMINISTRADOR
#   Se nao for administrador, o app reabre sozinho como administrador.
# ====================================================================
$adm = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $adm) {
    try { Start-Process powershell -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" }
    catch { [Windows.MessageBox]::Show("A permissão de administrador é necessária.", "GSTX Cleaner") | Out-Null }
    exit
}

# ====================================================================
#  BLOCO 2 - CONFIGURACOES
#   Nomes das 8 etapas e o "peso" de cada uma na porcentagem total.
#   Para mudar a duracao relativa de uma etapa, altere os numeros de $Pesos.
# ====================================================================
$Nomes = "Segurança (Defender)", "Limpeza", "Atualização de apps", "Windows Update", "Integridade (DISM + SFC)", "Inventário de instalados", "Arquivos desnecessários", "Programas suspeitos"
$Pesos = 35, 5, 15, 20, 20, 3, 2, 5
$Versao = '3.0'
# Categorias da limpeza (K = tipo, N = nome mostrado na previa, P = pastas)
$Cats = @(
    @{ K = 'tmp'; N = 'Temporários do Windows e do usuário'; P = @($env:TEMP, 'C:\Windows\Temp') }
    @{ K = 'upd'; N = 'Cache do Windows Update'; P = @('C:\Windows\SoftwareDistribution\Download') }
    @{ K = 'err'; N = 'Relatórios de erro e dumps'; P = @("$env:LOCALAPPDATA\CrashDumps", "$env:LOCALAPPDATA\Microsoft\Windows\WER") }
    @{ K = 'gpu'; N = 'Cache de vídeo (shaders)'; P = @("$env:LOCALAPPDATA\D3DSCache", "$env:LOCALAPPDATA\NVIDIA\DXCache", "$env:LOCALAPPDATA\NVIDIA\GLCache", "$env:LOCALAPPDATA\AMD\DxCache") }
    @{ K = 'nav'; N = 'Cache dos navegadores (feche-os antes)'; P = @("$env:LOCALAPPDATA\Google\Chrome\User Data\*\Cache\Cache_Data", "$env:LOCALAPPDATA\Google\Chrome\User Data\*\Code Cache", "$env:LOCALAPPDATA\Microsoft\Edge\User Data\*\Cache\Cache_Data", "$env:LOCALAPPDATA\Microsoft\Edge\User Data\*\Code Cache", "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles\*\cache2") }
    @{ K = 'app'; N = 'Cache de apps (Discord, Spotify, Steam, OBS, Teams, Adobe)'; P = @("$env:APPDATA\discord\Cache", "$env:APPDATA\discord\Code Cache", "$env:APPDATA\discord\GPUCache", "$env:LOCALAPPDATA\Spotify\Data", "$env:LOCALAPPDATA\Steam\htmlcache", "${env:ProgramFiles(x86)}\Steam\steamapps\shadercache", "$env:APPDATA\obs-studio\logs", "$env:APPDATA\Microsoft\Teams\Cache", "$env:LOCALAPPDATA\Packages\MSTeams_8wekyb3d8bbwe\LocalCache", "$env:APPDATA\Adobe\Common\Media Cache Files", "$env:APPDATA\Adobe\Common\Media Cache") }
    @{ K = 'log'; N = 'Logs antigos do sistema (mais de 30 dias)' }
    @{ K = 'thumb'; N = 'Miniaturas do Explorer' }
    @{ K = 'npm'; N = 'Cache do npm' }
    @{ K = 'lix'; N = 'Lixeira' }
)
$CatOld = @{ K = 'old'; N = 'Windows.old (impede voltar à versão anterior)' }
$desktop = [Environment]::GetFolderPath('Desktop')
# Fmt: formata um tempo como hh:mm:ss
function Fmt([timespan]$t) { "{0:00}:{1:00}:{2:00}" -f [int][math]::Floor($t.TotalHours), $t.Minutes, $t.Seconds }

# ====================================================================
#  LOGO EMBUTIDO (imagem em texto - nao mexer)
#  Sao as linhas abaixo: o desenho do logo GSTX codificado em base64.
# ====================================================================
$LogoB64 = @'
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
'@ -replace '\s', ''

# ====================================================================
#  BLOCO 3 - VISUAL DA JANELA (XAML)
#   Cores, botoes, telas (inicio e andamento) e graficos.
#   TelaInicio = escolhas | TelaRodando = progresso | Grafico = antes/depois
# ====================================================================
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="GSTX Cleaner" Width="480" Height="900" WindowStartupLocation="CenterScreen" WindowStyle="None"
        AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Grid Background="Transparent"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <ContentPresenter VerticalAlignment="Center"/>
          <Grid Grid.Column="1" Width="46" Height="24" Margin="12,0,0,0">
            <Border CornerRadius="12" Background="#2B1F52" BorderBrush="#40307A" BorderThickness="1"/>
            <Border x:Name="On" CornerRadius="12" Opacity="0"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#7C3AED" Offset="0"/><GradientStop Color="#C084FC" Offset="1"/></LinearGradientBrush></Border.Background></Border>
            <Ellipse x:Name="Knob" Width="18" Height="18" Fill="White" HorizontalAlignment="Left" Margin="3,0,0,0"/></Grid></Grid>
        <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True">
          <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.2"/><ThicknessAnimation Storyboard.TargetName="Knob" Storyboard.TargetProperty="Margin" To="25,0,0,0" Duration="0:0:0.22"><ThicknessAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></ThicknessAnimation.EasingFunction></ThicknessAnimation></Storyboard></BeginStoryboard></Trigger.EnterActions>
          <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="On" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.2"/><ThicknessAnimation Storyboard.TargetName="Knob" Storyboard.TargetProperty="Margin" To="3,0,0,0" Duration="0:0:0.22"><ThicknessAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></ThicknessAnimation.EasingFunction></ThicknessAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Principal" TargetType="Button">
      <Setter Property="Foreground" Value="White"/><Setter Property="FontSize" Value="17"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="14" Height="54"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#7C3AED" Offset="0"/><GradientStop Color="#A855F7" Offset="1"/></LinearGradientBrush></Border.Background>
        <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Secundario" TargetType="Button">
      <Setter Property="Foreground" Value="#C9C0E6"/><Setter Property="FontSize" Value="13"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="10" Height="38" Background="#1D1433" BorderBrush="#40307A" BorderThickness="1"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#2B1F52"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Passo" TargetType="TextBlock"><Setter Property="Foreground" Value="#E6E0FA"/><Setter Property="FontSize" Value="14"/><Setter Property="Margin" Value="0,5,0,5"/></Style>
  </Window.Resources>
  <Border CornerRadius="22" Background="#0C0817" BorderBrush="#3B2A66" BorderThickness="1" Margin="12">
    <Border.Effect><DropShadowEffect Color="#7C3AED" BlurRadius="28" ShadowDepth="0" Opacity="0.55"/></Border.Effect>
    <Border.Triggers><EventTrigger RoutedEvent="FrameworkElement.Loaded"><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetProperty="Opacity" From="0" To="1" Duration="0:0:0.6"/></Storyboard></BeginStoryboard></EventTrigger></Border.Triggers>
    <Grid Margin="28,20,28,24">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <Button x:Name="Fechar" Content="&#x2715;" HorizontalAlignment="Right" Width="30" Height="30" Foreground="#9A8FC0" Background="Transparent" BorderThickness="0" FontSize="14" Cursor="Hand"/>
      <StackPanel Grid.Row="1" HorizontalAlignment="Center" Margin="0,-8,0,10">
        <Image x:Name="Logo" Height="150" Stretch="Uniform" HorizontalAlignment="Center">
          <Image.RenderTransform><TranslateTransform x:Name="Flut"/></Image.RenderTransform>
          <Image.Triggers><EventTrigger RoutedEvent="FrameworkElement.Loaded"><BeginStoryboard><Storyboard RepeatBehavior="Forever" AutoReverse="True">
            <DoubleAnimation Storyboard.TargetName="Flut" Storyboard.TargetProperty="Y" From="0" To="-5" Duration="0:0:1.8"><DoubleAnimation.EasingFunction><SineEase EasingMode="EaseInOut"/></DoubleAnimation.EasingFunction></DoubleAnimation>
          </Storyboard></BeginStoryboard></EventTrigger></Image.Triggers></Image>
        <TextBlock Text="Mais desempenho, menos poeira." FontSize="14" Foreground="#C9C0E6" HorizontalAlignment="Center" Margin="0,2,0,0"/>
        <TextBlock Text="Seu PC sempre no melhor estado." FontSize="12" Foreground="#9A8FC0" HorizontalAlignment="Center"/>
        <TextBlock Text="by: GSTX  -  v3.0" FontSize="11" FontWeight="SemiBold" Foreground="#A855F7" HorizontalAlignment="Center" Margin="0,3,0,0"/>
      </StackPanel>

      <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto"><StackPanel x:Name="TelaInicio">
        <Border CornerRadius="16" Background="#150E26" Padding="20,10"><StackPanel x:Name="Etapas">
          <TextBlock Text="ETAPAS (marque o que deseja)" FontSize="11" FontWeight="Bold" Foreground="#8D7FBF" Margin="0,0,0,4"/></StackPanel></Border>
        <Grid Margin="0,10,0,0"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="8"/><ColumnDefinition/><ColumnDefinition Width="8"/><ColumnDefinition/></Grid.ColumnDefinitions>
          <Button x:Name="PfRapida" Style="{StaticResource Secundario}" Content="&#x26A1;  Rápida"/>
          <Button Grid.Column="2" x:Name="PfCompleta" Style="{StaticResource Secundario}" Content="&#x1F6E1;  Completa"/>
          <Button Grid.Column="4" x:Name="PfLimpeza" Style="{StaticResource Secundario}" Content="&#x1F9F9;  Só limpeza"/></Grid>
        <CheckBox x:Name="Rapida" HorizontalAlignment="Stretch" Foreground="#C9C0E6" FontSize="13" Margin="4,12,0,4" Content="Defender: verificação rápida (~8 min em vez de ~45)"/>
        <CheckBox x:Name="WinOld" HorizontalAlignment="Stretch" Foreground="#C9C0E6" FontSize="13" Margin="4,4,0,4" Content="Remover Windows.old (impede voltar à versão anterior do Windows)"/>
        <StackPanel Orientation="Horizontal" Margin="4,6,0,12"><TextBlock Text="Ao terminar:" Foreground="#C9C0E6" FontSize="13" VerticalAlignment="Center" Margin="0,0,8,0"/>
          <ComboBox x:Name="Fim" Width="160" SelectedIndex="0"><ComboBoxItem Content="Não fazer nada"/><ComboBoxItem Content="Desligar o PC"/><ComboBoxItem Content="Reiniciar o PC"/></ComboBox></StackPanel>
        <Button x:Name="Iniciar" Style="{StaticResource Principal}" Content="&#x25B6;   Iniciar varredura"/>
        <UniformGrid Columns="4" Margin="0,12,0,0">
          <Button x:Name="Desin" Style="{StaticResource Secundario}" Margin="0,0,4,0" Content="&#x1F5D1;  Apps"/>
          <Button x:Name="Ferr" Style="{StaticResource Secundario}" Margin="2,0,2,0" Content="&#x1F9F0;  Ferram."/>
          <Button x:Name="Hist" Style="{StaticResource Secundario}" Margin="2,0,2,0" Content="&#x1F4C8;  Histórico"/>
          <Button x:Name="RelIni" Style="{StaticResource Secundario}" Margin="4,0,0,0" Content="&#x1F4C4;  Relatório"/></UniformGrid>
      </StackPanel>

      </ScrollViewer>
      <StackPanel x:Name="TelaRodando" Grid.Row="2" Visibility="Collapsed">
        <TextBlock x:Name="Pct" Text="0%" FontSize="52" FontWeight="Bold" Foreground="White" HorizontalAlignment="Center"/>
        <ProgressBar x:Name="Barra" Height="14" Minimum="0" Maximum="100" Margin="0,6,0,10" Background="#1D1433" BorderThickness="0">
          <ProgressBar.Foreground><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#7C3AED" Offset="0"/><GradientStop Color="#A855F7" Offset="1"/></LinearGradientBrush></ProgressBar.Foreground></ProgressBar>
        <TextBlock x:Name="Tempo" Foreground="#9A8FC0" FontSize="13" HorizontalAlignment="Center"/>
        <TextBlock x:Name="Etapa" Foreground="White" FontSize="16" FontWeight="SemiBold" Margin="0,16,0,2"/>
        <TextBlock x:Name="Detalhe" Foreground="#C9C0E6" FontSize="12" TextWrapping="Wrap" Height="100"/>
        <TextBox x:Name="Log" Height="150" IsReadOnly="True" Background="#08050F" Foreground="#9FE8B8" BorderBrush="#3B2A66" FontFamily="Consolas" FontSize="11" Padding="8" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Margin="0,6,0,12"/>
        <StackPanel x:Name="Grafico" Visibility="Collapsed" Margin="0,8,0,16">
          <TextBlock Text="ESPAÇO LIVRE NO DISCO C:" FontSize="11" FontWeight="Bold" Foreground="#8D7FBF" Margin="0,0,0,10"/>
          <Grid Margin="0,0,0,8"><Grid.ColumnDefinitions><ColumnDefinition Width="60"/><ColumnDefinition/><ColumnDefinition Width="90"/></Grid.ColumnDefinitions>
          <TextBlock Text="Antes" Foreground="#C9C0E6" VerticalAlignment="Center"/>
          <ProgressBar Grid.Column="1" x:Name="BarAntes" Height="20" Background="#1D1433" BorderThickness="0" Foreground="#8D7FBF"/>
          <TextBlock Grid.Column="2" x:Name="TxtAntes" Foreground="White" FontWeight="SemiBold" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid>
          <Grid Margin="0,0,0,8"><Grid.ColumnDefinitions><ColumnDefinition Width="60"/><ColumnDefinition/><ColumnDefinition Width="90"/></Grid.ColumnDefinitions>
          <TextBlock Text="Depois" Foreground="#C9C0E6" VerticalAlignment="Center"/>
          <ProgressBar Grid.Column="1" x:Name="BarDepois" Height="20" Background="#1D1433" BorderThickness="0" Foreground="#A855F7"/>
          <TextBlock Grid.Column="2" x:Name="TxtDepois" Foreground="White" FontWeight="SemiBold" HorizontalAlignment="Right" VerticalAlignment="Center"/></Grid>
          <TextBlock x:Name="TxtGanho" Foreground="#9FE8B8" FontSize="14" FontWeight="SemiBold" HorizontalAlignment="Center" Margin="0,4,0,0"/>
        </StackPanel>
        <Button x:Name="Cancelar" Style="{StaticResource Secundario}" Content="&#x26D4;  Cancelar varredura"/>
        <Button x:Name="RevFim" Style="{StaticResource Secundario}" Content="&#x1F5C2;  Revisar arquivos desnecessários" Margin="0,0,0,8" Visibility="Collapsed"/>
        <Button x:Name="RevSusp" Style="{StaticResource Secundario}" Content="&#x1F575;  Marcar suspeitos como OK" Margin="0,0,0,8" Visibility="Collapsed"/>
        <Grid x:Name="Botoes" Visibility="Collapsed"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="10"/><ColumnDefinition/></Grid.ColumnDefinitions>
          <Button x:Name="Rel" Style="{StaticResource Secundario}" Content="&#x1F4C4;  Ver relatório"/>
          <Button Grid.Column="2" x:Name="Sair" Style="{StaticResource Secundario}" Content="Fechar"/></Grid>
      </StackPanel>
    </Grid>
  </Border>
</Window>
'@

# ====================================================================
#  BLOCO 4 - MOTOR DA VARREDURA (8 ETAPAS)
#   Este texto inteiro roda em segundo plano, para a janela nao travar.
#   Ele so conversa com a tela pelo $sync (veja BLOCO 5).
#   Cada etapa abaixo comeca com "ETAPA n" e so roda se estiver marcada.
# ====================================================================
$worker = @'
# ---------- Funcoes auxiliares do motor ----------
$ErrorActionPreference = 'SilentlyContinue'
$NomesW = "Segurança", "Limpeza", "Apps", "Windows Update", "DISM + SFC", "Inventário", "Arquivos", "Suspeitos"
# L: grava texto no relatorio (.txt da Area de Trabalho)
function L($t) { $t | Out-File $sync.Rel -Append -Encoding utf8 }
# Say: grava no relatorio E mostra no log da janela
function Say($t) { L $t; $sync.Lines.Enqueue([string]$t) }
# Step: marca o inicio de uma etapa
function Step($i) { $sync.Step = $i; $sync.Frac = 0; $sync.EstSec = 0; $sync.StepStart = Get-Date; Say ("`n[{0}/8] {1}" -f ($i + 1), $NomesW[$i]) }
# S: informa progresso da etapa (0 a 1) e o texto de detalhe
function S($f, $d) { $sync.Frac = $f; $sync.Detail = $d }
# MB: tamanho de uma pasta em megabytes
function MB($p) { $s = (Get-ChildItem $p -Recurse -Force -File | Measure-Object Length -Sum).Sum; if ($s) { [math]::Round($s / 1MB, 1) } else { 0 } }
# Live: le um arquivo enquanto outro programa ainda escreve nele
function Live($f, $enc) { try { $fs = [IO.File]::Open($f, 'Open', 'Read', 'ReadWrite'); $r = New-Object IO.StreamReader($fs, $enc); $t = $r.ReadToEnd(); $r.Close(); $t } catch { '' } }
# Run: roda um programa (DISM/SFC) e le a porcentagem da saida dele
function Run($exe, $a, $rx, $enc, $f0, $f1, $lbl) {
    $f = Join-Path $env:TEMP ("o" + [guid]::NewGuid().ToString('N') + ".txt")
    $p = Start-Process $exe -ArgumentList $a -RedirectStandardOutput $f -WindowStyle Hidden -PassThru
    $v = 0
    while (-not $p.HasExited) {
        $m = [regex]::Matches((Live $f $enc), $rx)
        if ($m.Count) { $v = [double]($m[$m.Count - 1].Groups[1].Value -replace ',', '.') / 100 }
        S ($f0 + ($f1 - $f0) * $v) ("{0}: {1:N0}%" -f $lbl, ($v * 100)); Start-Sleep 2
    }
    L ((Live $f $enc) -replace "`0", ''); Remove-Item $f -Force
}

# ====================================================================
#  ETAPA 1 - SEGURANCA (DEFENDER)
# ====================================================================
if ($sync.Sel[0]) { try {
Step 0; S 0 "atualizando definições de vírus..."; Update-MpSignature
$key = if ($sync.Rapida) { 'Q' } else { 'F' }; $dir = "$env:LOCALAPPDATA\VarreduraPC"; New-Item $dir -ItemType Directory -Force | Out-Null; $arq = "$dir\defender_$key.txt"
$est = $(if ($sync.Rapida) { 480 } else { 2700 }); if (Test-Path $arq) { $est = [int](Get-Content $arq) }
$sync.StepStart = Get-Date; $sync.EstSec = $est; $t0 = Get-Date
S 0 "verificando arquivos (porcentagem estimada: o Windows não informa o valor real)"
Start-MpScan -ScanType $(if ($sync.Rapida) { 'QuickScan' } else { 'FullScan' })
([int]((Get-Date) - $t0).TotalSeconds) | Out-File $arq
$th = Get-MpThreat
if ($th) { $sync.Threats = @($th).Count; Say ("AMEAÇAS ENCONTRADAS: " + (($th.ThreatName) -join ', ')); L ($th | Select-Object ThreatName, IsActive, Resources | Format-List | Out-String) } else { Say "Nenhuma ameaça encontrada." }

} catch { Say ("FALHOU - etapa 1: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 1 (" + $NomesW[0] + "): " + $_.Exception.Message) } } # fim da etapa 1

# ====================================================================
#  ETAPA 2 - LIMPEZA (TEMPORARIOS, CACHE, LIXEIRA)
# ====================================================================
if ($sync.Sel[1]) { try {
Step 1
$tot = 0; $i = 0; $cats = @($sync.Cats)
foreach ($ct in $cats) {
    $i++; S ($i / ($cats.Count + 1)) ("limpando: " + $ct.N)
    switch ($ct.K) {
        'log' { Get-ChildItem C:\Windows\Logs -Recurse -File -Include *.log, *.etl | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | Remove-Item -Force; Say "Logs antigos removidos." }
        'thumb' { Remove-Item "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -Force; Say "Miniaturas limpas." }
        'npm' { if (Get-Command npm) { npm cache clean --force 2>$null; Say "Cache do npm limpo." } }
        'lix' { Clear-RecycleBin -Force; Say "Lixeira esvaziada." }
        'old' {
            if (Test-Path C:\Windows.old) {
                try { Checkpoint-Computer -Description "GSTX Cleaner: antes de remover Windows.old" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; Say "Ponto de restauração criado." } catch { Say "Sem ponto de restauração: $($_.Exception.Message)" }
                $m = MB C:\Windows.old; takeown /F C:\Windows.old /R /A /D Y | Out-Null; icacls C:\Windows.old /grant Administrators:F /T /C /Q | Out-Null
                Remove-Item C:\Windows.old -Recurse -Force; Say "Windows.old removido (~$m MB)."; $tot += $m
            }
        }
        default { foreach ($a in $ct.P) { $m = MB $a; if ($m -gt 0) { Get-ChildItem $a -Force | Remove-Item -Recurse -Force; Say "Limpo: $a ($m MB)"; $tot += $m } } }
    }
}
Say "Limpeza concluída. Temporários e caches removidos: ~$tot MB."; $sync.Temp = $tot

} catch { Say ("FALHOU - etapa 2: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 2 (" + $NomesW[1] + "): " + $_.Exception.Message) } } # fim da etapa 2

# ====================================================================
#  ETAPA 3 - ATUALIZAR APPS (WINGET)
# ====================================================================
if ($sync.Sel[2]) { try {
Step 2
if (Get-Command winget) {
    $f = Join-Path $env:TEMP "wg.txt"
    $p = Start-Process winget -ArgumentList 'upgrade', '--all', '--include-unknown', '--silent', '--accept-package-agreements', '--accept-source-agreements' -RedirectStandardOutput $f -RedirectStandardError "$f.e" -WindowStyle Hidden -PassThru
    while (-not $p.HasExited) {
        $x = Live $f ([Text.Encoding]::UTF8); $m = [regex]::Matches($x, '\((\d+)/(\d+)\)'); $fr = 0; $d = "procurando atualizações..."
        if ($m.Count) { $c = [int]$m[$m.Count - 1].Groups[1].Value; $n = [int]$m[$m.Count - 1].Groups[2].Value; $fr = ($c - 1) / $n; $d = "app $c de $n" }
        $l = ($x -split "[\r\n]+" | Where-Object { $_.Trim().Length -gt 3 } | Select-Object -Last 1)
        S $fr "$d | $l"; Start-Sleep 2
    }
    L (Live $f ([Text.Encoding]::UTF8)); Remove-Item $f, "$f.e" -Force
    L "Pendentes:"; L (winget upgrade --include-unknown | Out-String)
} else { Say "winget não encontrado." }

} catch { Say ("FALHOU - etapa 3: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 3 (" + $NomesW[2] + "): " + $_.Exception.Message) } } # fim da etapa 3

# ====================================================================
#  ETAPA 4 - WINDOWS UPDATE
# ====================================================================
if ($sync.Sel[3]) { try {
Step 3; S 0.02 "preparando módulo..."
try {
    if (-not (Get-Module -ListAvailable PSWindowsUpdate)) { Install-PackageProvider NuGet -MinimumVersion 2.8.5.201 -Force | Out-Null; Install-Module PSWindowsUpdate -Force -Scope AllUsers | Out-Null }
    Import-Module PSWindowsUpdate; S 0.1 "procurando atualizações do Windows..."
    $u = @(Get-WindowsUpdate -MicrosoftUpdate); $sync.WU = $u.Count
    if ($u.Count) {
        $i = 0
        foreach ($x in $u) {
            $i++; S (0.1 + 0.9 * ($i - 1) / $u.Count) "instalando $i de $($u.Count): $($x.Title)"; Say "Instalando: $($x.Title)"
            if ($x.KB) { Install-WindowsUpdate -MicrosoftUpdate -KBArticleID $x.KB -AcceptAll -IgnoreReboot | Out-Null } else { Install-WindowsUpdate -MicrosoftUpdate -Title $x.Title -AcceptAll -IgnoreReboot | Out-Null }
        }
    } else { Say "Windows já está atualizado." }
    if (Get-WURebootStatus -Silent) { $sync.Reboot = $true; Say "Reinício necessário." }
} catch { Say "Falha no Windows Update: $_"; $sync.Falhas.Enqueue("Windows Update: $_") }

} catch { Say ("FALHOU - etapa 4: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 4 (" + $NomesW[3] + "): " + $_.Exception.Message) } } # fim da etapa 4

# ====================================================================
#  ETAPA 5 - INTEGRIDADE (DISM + SFC)
# ====================================================================
if ($sync.Sel[4]) { try {
Step 4
Run dism.exe @('/Online', '/Cleanup-Image', '/RestoreHealth') '(\d+(?:[.,]\d+)?)%' ([Text.Encoding]::Default) 0 0.5 "DISM"
Run sfc.exe @('/scannow') '(\d+)%' ([Text.Encoding]::Unicode) 0.5 1 "SFC"

} catch { Say ("FALHOU - etapa 5: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 5 (" + $NomesW[4] + "): " + $_.Exception.Message) } } # fim da etapa 5

# ====================================================================
#  ETAPA 6 - INVENTARIO DO QUE ESTA INSTALADO
# ====================================================================
if ($sync.Sel[5]) { try {
Step 5; $k = 0
$inv = [ordered]@{
    "Apps (winget)"                    = { winget list --accept-source-agreements | Out-String }
    "Apps (registro)"                  = { Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' | Where-Object { $_.DisplayName } | Sort-Object DisplayName | Select-Object DisplayName, DisplayVersion, Publisher | Format-Table -AutoSize | Out-String -Width 250 }
    "Apps da Microsoft Store"          = { Get-AppxPackage | Select-Object Name, Version | Sort-Object Name | Format-Table -AutoSize | Out-String }
    "npm, pip e claude"                = { (npm list -g --depth=0 2>&1 | Out-String); (pip list 2>&1 | Out-String); "claude: " + (where.exe claude 2>&1) }
    "Pastas de instalação"             = { foreach ($p in "$env:LOCALAPPDATA\Programs", "C:\Program Files", "C:\Program Files (x86)", "C:\ProgramData") { "[$p]"; Get-ChildItem $p -Directory | Sort-Object CreationTime -Descending | Select-Object Name, CreationTime | Format-Table -AutoSize | Out-String } }
    "Pastas com ponto no perfil"       = { Get-ChildItem $env:USERPROFILE -Directory -Force -Filter ".*" | Select-Object Name, CreationTime | Format-Table -AutoSize | Out-String }
    "Inicialização automática"         = { Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location | Format-List | Out-String }
    "Tarefas agendadas (não Microsoft)" = { Get-ScheduledTask | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' } | Select-Object TaskName, TaskPath | Format-Table -AutoSize | Out-String }
}
foreach ($n in $inv.Keys) { S ($k / $inv.Count) $n; L "`n-- $n --"; L (& $inv[$n]); $k++ }

} catch { Say ("FALHOU - etapa 6: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 6 (" + $NomesW[5] + "): " + $_.Exception.Message) } } # fim da etapa 6

# ====================================================================
#  ETAPA 7 - ARQUIVOS DESNECESSARIOS (SO LISTA)
# ====================================================================
if ($sync.Sel[6]) { try {
$cand = New-Object System.Collections.ArrayList
Step 6; S 0.1 "procurando os maiores arquivos (pode demorar)..."
L "`n-- 25 maiores arquivos --"; L (Get-ChildItem $env:USERPROFILE -Recurse -File -Force | Sort-Object Length -Descending | Select-Object -First 25 | Select-Object @{n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }, FullName | Format-Table -AutoSize | Out-String -Width 250)
S 0.5 "instaladores em Downloads"
L "`n-- Instaladores e compactados em Downloads --"; L (Get-ChildItem "$env:USERPROFILE\Downloads" -Recurse -File -Include *.exe, *.msi, *.iso, *.zip, *.rar, *.7z | Sort-Object Length -Descending | Select-Object @{n = 'MB'; e = { [math]::Round($_.Length / 1MB, 1) } }, LastWriteTime, FullName | Format-Table -AutoSize | Out-String -Width 250)
S 0.75 "procurando duplicados"
L "`n-- Duplicados (>5 MB) --"
Get-ChildItem "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Documents", "$env:USERPROFILE\Desktop", "$env:USERPROFILE\Videos" -Recurse -File | Where-Object { $_.Length -gt 5MB } | Group-Object Length | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Group | Get-FileHash -Algorithm MD5 } | Group-Object Hash | Where-Object { $_.Count -gt 1 } | ForEach-Object { L ($_.Group.Path -join "`n"); L "---"; $_.Group | Select-Object -Skip 1 | ForEach-Object { [void]$cand.Add(@{ T = "duplicado · " + $_.Path; V = $_.Path }) } }

Get-ChildItem "$env:USERPROFILE\Downloads" -Recurse -File -Include *.exe, *.msi, *.iso, *.zip, *.rar, *.7z | ForEach-Object { [void]$cand.Add(@{ T = ("{0:N0} MB · instalador/compactado · {1}" -f ($_.Length / 1MB), $_.FullName); V = $_.FullName }) }
Get-ChildItem $env:USERPROFILE -Recurse -File -Force | Where-Object { $_.Length -gt 500MB -and $_.FullName -notlike "*\AppData\*" } | ForEach-Object { [void]$cand.Add(@{ T = ("{0:N0} MB · arquivo grande · {1}" -f ($_.Length / 1MB), $_.FullName); V = $_.FullName }) }
$sync.Cand = $cand
} catch { Say ("FALHOU - etapa 7: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 7 (" + $NomesW[6] + "): " + $_.Exception.Message) } } # fim da etapa 7

# ====================================================================
#  ETAPA 8 - PROGRAMAS SUSPEITOS
# ====================================================================
if ($sync.Sel[7]) { try {
Step 7; S 0.1 "analisando inicialização, tarefas e serviços..."
$sus = New-Object System.Collections.ArrayList
$exc = @(Get-Content "$env:LOCALAPPDATA\VarreduraPC\excecoes.txt" -ErrorAction SilentlyContinue)
function Chk($origem, $cmd) {
    if ($cmd -match '([A-Za-z]:\\[^"]+?\.(exe|dll|bat|cmd|ps1|vbs))') {
        $f = $Matches[1]
        if ((Test-Path $f) -and $f -notlike "$env:windir\*" -and ($exc -notcontains $f) -and (Get-AuthenticodeSignature $f).Status -ne 'Valid') { [void]$sus.Add(@{ T = "[$origem] sem assinatura válida: $f"; V = $f }) }
    }
}
Get-CimInstance Win32_StartupCommand | ForEach-Object { Chk "Inicialização" $_.Command }
S 0.3 "tarefas agendadas"
Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } | ForEach-Object { foreach ($a in $_.Actions) { Chk "Tarefa $($_.TaskName)" ("$($a.Execute) $($a.Arguments)") } }
S 0.5 "serviços em execução"
Get-CimInstance Win32_Service | Where-Object { $_.State -eq 'Running' } | ForEach-Object { Chk "Serviço $($_.Name)" $_.PathName }
S 0.7 "executáveis recentes em Downloads, Temp e AppData"
Get-ChildItem "$env:USERPROFILE\Downloads", $env:TEMP, $env:APPDATA -Recurse -File -Include *.exe, *.scr | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-30) } | Select-Object -First 200 | ForEach-Object { Chk "Recente" $_.FullName }
$sync.Susp = $sus.Count; L "`n-- Programas sem assinatura digital válida (para conferir) --"; L ($sus | ForEach-Object { $_.T }); $sync.SuspLista = $sus
Say "Programas sem assinatura válida para conferir: $($sus.Count) (veja o relatório)."
} catch { Say ("FALHOU - etapa 8: " + $_.Exception.Message); $sync.Falhas.Enqueue("Etapa 8 (" + $NomesW[7] + "): " + $_.Exception.Message) } } # fim da etapa 8

# ---------- Fim: guarda o espaco livre e avisa a tela que terminou ----------
$sync.Free = [math]::Round((Get-PSDrive C).Free / 1GB, 2); $sync.Done = $true
'@

# ====================================================================
#  BLOCO 5 - ESTADO COMPARTILHADO ($sync)
#   Quadro de avisos onde o motor escreve (etapa, %, texto, resultados)
#   e a janela le. Step = etapa atual | Frac = progresso da etapa | Done = acabou.
# ====================================================================
$sync = [hashtable]::Synchronized(@{ Step = 0; Frac = 0; Detail = ''; EstSec = 0; StepStart = (Get-Date); Done = $false; Reboot = $false; Rapida = $false; Rel = ''; Free = 0; Temp = 0; Threats = 0; WU = 0; Susp = 0; WinOld = $false; Cand = $null; Sel = $null; Cats = $null; SuspLista = $null; Falhas = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]')
        Lines = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]') })

# ====================================================================
#  BLOCO 6 - CARREGAR A JANELA E OS CONTROLES
#   Transforma o XAML em janela e guarda os controles em $c (ex.: $c.Iniciar).
# ====================================================================
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$c = @{}; foreach ($n in 'Logo', 'Fechar', 'Rapida', 'Iniciar', 'RelIni', 'TelaInicio', 'TelaRodando', 'Pct', 'Barra', 'Tempo', 'Etapa', 'Detalhe', 'Log', 'Botoes', 'Rel', 'Sair', 'Etapas', 'WinOld', 'Fim', 'Desin', 'Cancelar', 'RevFim', 'Grafico', 'BarAntes', 'BarDepois', 'TxtAntes', 'TxtDepois', 'TxtGanho', 'PfRapida', 'PfCompleta', 'PfLimpeza', 'Ferr', 'Hist', 'RevSusp') { $c[$n] = $win.FindName($n) }

# ====================================================================
#  BLOCO 7 - CAIXAS DE SELECAO DAS ETAPAS
#   Cria as 8 caixas marcaveis da tela inicial. Os textos estao em $Rot.
# ====================================================================
$bi = New-Object Windows.Media.Imaging.BitmapImage; $bi.BeginInit(); $bi.StreamSource = New-Object IO.MemoryStream(, [Convert]::FromBase64String($LogoB64)); $bi.CacheOption = 'OnLoad'; $bi.EndInit(); $c.Logo.Source = $bi; $win.Icon = $bi
$Rot = "🔍  Verificação de segurança (Defender)", "🧹  Limpeza (temporários, cache, lixeira)", "📦  Atualizar todos os apps", "🪟  Windows Update", "🔧  Integridade do Windows (DISM + SFC)", "📋  Lista do que está instalado", "🗂  Arquivos desnecessários (lista)", "🕵  Programas suspeitos"
$Chk = @(); foreach ($r in $Rot) { $cb = New-Object Windows.Controls.CheckBox -Property @{ Content = $r; IsChecked = $true; Foreground = [Windows.Media.Brushes]::Gainsboro; FontSize = 14; Margin = '0,5,0,5'; HorizontalAlignment = 'Stretch' }; [void]$c.Etapas.Children.Add($cb); $Chk += $cb }
Add-Type -AssemblyName Microsoft.VisualBasic

# ====================================================================
#  BLOCO 8 - JANELAS AUXILIARES
# ====================================================================
# ---------- Dialogo: janela generica com busca e caixas (usada nas 2 telas abaixo) ----------
function Dialogo($titulo, $btn, $itens, $acao) {
    $bc = New-Object Windows.Media.BrushConverter
    $w = New-Object Windows.Window -Property @{ Title = $titulo; Width = 700; Height = 600; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $dp = New-Object Windows.Controls.DockPanel -Property @{ Margin = 14 }
    $bx = New-Object Windows.Controls.TextBox -Property @{ Height = 30; FontSize = 14; Margin = '0,0,0,8'; Padding = 4 }
    $b = New-Object Windows.Controls.Button -Property @{ Content = $btn; Height = 40; Margin = '0,10,0,0'; FontSize = 14 }
    $sp = New-Object Windows.Controls.StackPanel
    $sv = New-Object Windows.Controls.ScrollViewer -Property @{ Content = $sp }
    [Windows.Controls.DockPanel]::SetDock($bx, 'Top'); [Windows.Controls.DockPanel]::SetDock($b, 'Bottom')
    foreach ($x in $itens) { [void]$sp.Children.Add((New-Object Windows.Controls.CheckBox -Property @{ Content = $x.Texto; Tag = $x.Valor; Foreground = $bc.ConvertFrom('#E6E0FA'); Margin = '0,3,0,3' })) }
    $bx.Add_TextChanged({ foreach ($cb in $sp.Children) { $cb.Visibility = if ($cb.Content -like "*$($bx.Text)*") { 'Visible' } else { 'Collapsed' } } }.GetNewClosure())
    $b.Add_Click({
        $marc = @($sp.Children | Where-Object { $_.IsChecked })
        if ($marc.Count -and ([Windows.MessageBox]::Show("Confirmar ação em $($marc.Count) item(ns)?", $titulo, 'YesNo', 'Warning') -eq 'Yes')) {
            & $acao @($marc | ForEach-Object { $_.Tag })
            foreach ($cb in $marc) { $sp.Children.Remove($cb) }
        }
    }.GetNewClosure())
    [void]$dp.Children.Add($bx); [void]$dp.Children.Add($b); [void]$dp.Children.Add($sv)
    $w.Content = $dp; $w.ShowDialog() | Out-Null
}
# ---------- Revisar arquivos desnecessarios - move para a Lixeira ----------
function AbrirArquivos {
    $itens = @(@($sync.Cand | Where-Object { $_ }) | ForEach-Object { @{ Texto = $_.T; Valor = $_.V } })
    Dialogo "Arquivos possivelmente desnecessários" "Mover selecionados para a Lixeira" $itens {
        param($sel) foreach ($p in $sel) { try { [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($p, 'OnlyErrorDialogs', 'SendToRecycleBin') } catch {} }
    }
}

# ---------- Desinstalador de programas ----------
function AbrirDesinstalador {
    $apps = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -and ($_.UninstallString -or $_.QuietUninstallString) -and -not $_.SystemComponent } | Sort-Object DisplayName -Unique
    $itens = $apps | ForEach-Object { @{ Texto = "$($_.DisplayName)   $($_.DisplayVersion)"; Valor = $(if ($_.QuietUninstallString) { $_.QuietUninstallString } else { $_.UninstallString }) } }
    Dialogo "Desinstalar aplicativos" "Desinstalar selecionados" $itens {
        param($sel) if (-not (CriarPonto)) { return }; foreach ($cmd in $sel) { $cmd = $cmd -replace '(?i)msiexec(\.exe)?\s+/I', 'msiexec.exe /X'; Start-Process cmd.exe -ArgumentList "/c $cmd" -Wait }
    }
}

# ---------- Previa da limpeza: tamanhos por categoria, voce marca o que limpar ----------
function PreviaLimpeza($lista) {
    $bc = New-Object Windows.Media.BrushConverter
    $script:prevOk = $false; $script:prevSel = @()
    $script:wPrev = New-Object Windows.Window -Property @{ Title = "GSTX Cleaner - Prévia da limpeza"; Width = 560; Height = 560; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $script:spPrev = New-Object Windows.Controls.StackPanel -Property @{ Margin = 18 }
    [void]$script:spPrev.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "Marque o que deseja limpar (tamanhos aproximados):"; Foreground = $bc.ConvertFrom('#C9C0E6'); FontSize = 14; Margin = '0,0,0,10' }))
    $tot = 0
    foreach ($ct in $lista) { $mb = TamCat $ct; $tot += $mb; [void]$script:spPrev.Children.Add((New-Object Windows.Controls.CheckBox -Property @{ Content = "$($ct.N)   —   $mb MB"; Tag = $ct; IsChecked = $true; Foreground = $bc.ConvertFrom('#E6E0FA'); FontSize = 13; Margin = '0,4,0,4' })) }
    [void]$script:spPrev.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "Total aproximado: $([math]::Round($tot, 1)) MB"; Foreground = $bc.ConvertFrom('#C084FC'); FontWeight = 'SemiBold'; Margin = '0,10,0,10' }))
    $ok = New-Object Windows.Controls.Button -Property @{ Content = "Continuar com a varredura"; Height = 40; FontSize = 14 }
    $ok.Add_Click({ $script:prevSel = @($script:spPrev.Children | Where-Object { $_ -is [Windows.Controls.CheckBox] -and $_.IsChecked } | ForEach-Object { $_.Tag }); $script:prevOk = $true; $script:wPrev.Close() })
    [void]$script:spPrev.Children.Add($ok); $script:wPrev.Content = $script:spPrev; $script:wPrev.ShowDialog() | Out-Null
}

# ---------- Suspeitos: marcar "conheco, esta ok" (nao avisa mais) ----------
function AbrirSuspeitos {
    $itens = @($sync.SuspLista | ForEach-Object { @{ Texto = $_.T; Valor = $_.V } })
    Dialogo "Programas sem assinatura digital" "Conheço, está ok (não avisar mais)" $itens {
        param($sel)
        $dir = "$env:LOCALAPPDATA\VarreduraPC"; New-Item $dir -ItemType Directory -Force | Out-Null
        $sel | Out-File "$dir\excecoes.txt" -Append -Encoding utf8
    }
}

# ---------- Inicializacao: desativar programas que iniciam com o Windows ----------
function AbrirInicializacao {
    $itens = @()
    foreach ($r in @(@('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'), @('HKLM:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'))) {
        $vals = Get-ItemProperty $r[0] -ErrorAction SilentlyContinue
        if (-not $vals) { continue }
        foreach ($p in @($vals.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' })) {
            $ap = (Get-ItemProperty $r[1] -Name $p.Name -ErrorAction SilentlyContinue).($p.Name)
            if ($ap -and $ap[0] -eq 3) { continue }
            $itens += @{ Texto = "$($p.Name)   —   $($p.Value)"; Valor = @{ N = $p.Name; K = $r[1] } }
        }
    }
    Dialogo "Programas que iniciam com o Windows" "Desativar selecionados (dá para reativar no Gerenciador de Tarefas)" $itens {
        param($sel)
        foreach ($x in $sel) { if (-not (Test-Path $x.K)) { New-Item $x.K -Force | Out-Null }; Set-ItemProperty $x.K -Name $x.N -Value ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) -Type Binary }
    }
}

# ---------- Historico: GB liberados em cada varredura ----------
function AbrirHistorico {
    $arq = "$env:LOCALAPPDATA\VarreduraPC\historico.csv"
    if (-not (Test-Path $arq)) { [Windows.MessageBox]::Show("Ainda não há varreduras salvas. Rode uma primeiro.", "GSTX Cleaner") | Out-Null; return }
    $h = @(Import-Csv $arq | Select-Object -Last 12); $bc = New-Object Windows.Media.BrushConverter
    $w = New-Object Windows.Window -Property @{ Title = "GSTX Cleaner - Histórico"; Width = 640; Height = 130 + 34 * $h.Count; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $sp = New-Object Windows.Controls.StackPanel -Property @{ Margin = 18 }
    [void]$sp.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "GB liberados em cada varredura (últimas 12)"; Foreground = $bc.ConvertFrom('#C9C0E6'); FontSize = 14; Margin = '0,0,0,10' }))
    $max = [math]::Max(1, ($h | ForEach-Object { [math]::Max(0, [double]$_.Liberado) } | Measure-Object -Maximum).Maximum)
    foreach ($x in $h) {
        $l = New-Object Windows.Controls.StackPanel -Property @{ Orientation = 'Horizontal'; Margin = '0,3,0,3' }
        [void]$l.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = $x.Data; Width = 120; Foreground = $bc.ConvertFrom('#9A8FC0'); FontSize = 12 }))
        [void]$l.Children.Add((New-Object Windows.Controls.ProgressBar -Property @{ Width = 300; Height = 14; Maximum = $max; Value = [math]::Max(0, [double]$x.Liberado); Foreground = $bc.ConvertFrom('#7C3AED'); Background = $bc.ConvertFrom('#1D1433'); BorderThickness = 0 }))
        [void]$l.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "  $($x.Liberado) GB  ·  saúde $($x.Nota)"; Foreground = [Windows.Media.Brushes]::White; FontSize = 12 }))
        [void]$sp.Children.Add($l)
    }
    $w.Content = $sp; $w.ShowDialog() | Out-Null
}

# ---------- Ferramentas: janela com cartoes (animados) ----------
function JanelaTexto($titulo, $linhas) {
    $bc = New-Object Windows.Media.BrushConverter
    $w = New-Object Windows.Window -Property @{ Title = $titulo; Width = 580; Height = 120 + 34 * @($linhas).Count; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $sp = New-Object Windows.Controls.StackPanel -Property @{ Margin = 20 }
    foreach ($l in $linhas) {
        $ic = if ($l[0] -eq $true) { '✔' } elseif ($l[0] -eq $false) { '⚠' } else { 'ℹ' }
        $cor = if ($l[0] -eq $true) { '#9FE8B8' } elseif ($l[0] -eq $false) { '#FFB86B' } else { '#C9C0E6' }
        [void]$sp.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "$ic  $($l[1])"; Foreground = $bc.ConvertFrom($cor); FontSize = 14; Margin = '0,4,0,4'; TextWrapping = 'Wrap' }))
    }
    $w.Content = $sp; $w.ShowDialog() | Out-Null
}
function CheckupSeguranca {
    $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue; $fw = @(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { -not $_.Enabled })
    $uac = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction SilentlyContinue).EnableLUA
    $bl = (Get-BitLockerVolume -MountPoint 'C:' -ErrorAction SilentlyContinue).ProtectionStatus
    $hf = Get-HotFix -ErrorAction SilentlyContinue | Sort-Object InstalledOn -Descending | Select-Object -First 1
    $sb = try { Confirm-SecureBootUEFI } catch { $null }
    JanelaTexto "Check-up de segurança" @(
        @(($mp.RealTimeProtectionEnabled -eq $true), "Defender com proteção em tempo real"),
        @(($mp.AntivirusSignatureAge -lt 7), "Definições de vírus atualizadas (idade: $($mp.AntivirusSignatureAge) dia(s))"),
        @(($fw.Count -eq 0), "Firewall ligado em todos os perfis"),
        @(($uac -eq 1), "Controle de Conta de Usuário (UAC) ligado"),
        @(($bl -eq 'On' -or $bl -eq 1), "BitLocker protegendo o disco C: (opcional)"),
        @([bool]($hf -and $hf.InstalledOn -gt (Get-Date).AddDays(-60)), "Atualização de segurança instalada nos últimos 60 dias"),
        @($sb, "Inicialização segura (Secure Boot) ativa"))
}
function SaudeDisco {
    $l = @()
    foreach ($d in Get-PhysicalDisk) {
        $rc = $d | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
        $t = if ($rc.Temperature) { "  ·  $($rc.Temperature) °C" } else { '' }; $w = if ($null -ne $rc.Wear) { "  ·  desgaste $($rc.Wear)%" } else { '' }
        $l += , @(($d.HealthStatus -eq 'Healthy'), "$($d.FriendlyName) ($($d.MediaType), $([math]::Round($d.Size / 1GB)) GB): $($d.HealthStatus)$t$w")
    }
    if (-not $l) { $l = @(, @($null, "Não consegui ler os discos.")) }
    JanelaTexto "Saúde do disco" $l
}
function RelatorioBateria {
    if (-not (Get-CimInstance Win32_Battery)) { [Windows.MessageBox]::Show("Não encontrei bateria (este PC parece ser um desktop).", "GSTX Cleaner") | Out-Null; return }
    $arq = Join-Path $desktop "Bateria-GSTX.html"; powercfg /batteryreport /output $arq | Out-Null; Start-Process $arq
}
function CorrigirInternet {
    if ([Windows.MessageBox]::Show("Vou limpar o DNS, redefinir a rede e renovar o IP. A internet pode cair por alguns segundos.`n`nContinuar?", "GSTX Cleaner", 'YesNo', 'Question') -ne 'Yes') { return }
    $win.Cursor = 'Wait'; ipconfig /flushdns | Out-Null; netsh winsock reset | Out-Null; netsh int ip reset | Out-Null; ipconfig /release | Out-Null; ipconfig /renew | Out-Null; $win.Cursor = $null
    [Windows.MessageBox]::Show("Pronto! Se a internet ainda estiver instável, reinicie o PC para concluir o reset.", "GSTX Cleaner") | Out-Null
}
function ReparosRapidos {
    $itens = @(@{ Texto = 'Reiniciar o Explorer (barra de tarefas e janelas travadas)'; Valor = 'exp' }, @{ Texto = 'Reconstruir o cache de ícones'; Valor = 'ico' }, @{ Texto = 'Destravar o Windows Update (limpa a pasta de download)'; Valor = 'wu' })
    Dialogo "Reparos rápidos" "Executar selecionados" $itens {
        param($sel)
        foreach ($k in $sel) {
            switch ($k) {
                'exp' { Stop-Process -Name explorer -Force; Start-Sleep 1; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer } }
                'ico' { Stop-Process -Name explorer -Force; Remove-Item "$env:LOCALAPPDATA\IconCache.db", "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db" -Force -ErrorAction SilentlyContinue; Start-Sleep 1; if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer } }
                'wu' { Stop-Service wuauserv, bits -Force -ErrorAction SilentlyContinue; Get-ChildItem C:\Windows\SoftwareDistribution -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue; Start-Service wuauserv, bits -ErrorAction SilentlyContinue }
            }
        }
    }
}
function AnalisarEspaco {
    [Windows.MessageBox]::Show("Vou medir as pastas do seu perfil de usuário. Pode levar alguns minutos e a janela pode ficar parada enquanto isso.", "GSTX Cleaner") | Out-Null
    $win.Cursor = 'Wait'
    $res = foreach ($d in Get-ChildItem $env:USERPROFILE -Directory -Force -ErrorAction SilentlyContinue) { [pscustomobject]@{ P = $d.FullName; GB = [math]::Round(((Get-ChildItem $d.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1GB, 2) } }
    $win.Cursor = $null; $res = @($res | Sort-Object GB -Descending | Select-Object -First 15); if (-not $res) { return }
    $max = [math]::Max(0.01, $res[0].GB); $bc = New-Object Windows.Media.BrushConverter
    $w = New-Object Windows.Window -Property @{ Title = "Espaço em disco - pastas do seu perfil (clique para abrir)"; Width = 620; Height = 120 + 52 * $res.Count; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $sp = New-Object Windows.Controls.StackPanel -Property @{ Margin = 16 }
    foreach ($r in $res) {
        $in = New-Object Windows.Controls.StackPanel
        [void]$in.Children.Add((New-Object Windows.Controls.TextBlock -Property @{ Text = "$(Split-Path $r.P -Leaf)   —   $($r.GB) GB"; Foreground = $bc.ConvertFrom('#E6E0FA'); FontSize = 13 }))
        [void]$in.Children.Add((New-Object Windows.Controls.ProgressBar -Property @{ Height = 10; Maximum = $max; Value = $r.GB; Foreground = $bc.ConvertFrom('#A855F7'); Background = $bc.ConvertFrom('#1D1433'); BorderThickness = 0; Margin = '0,3,0,0' }))
        $b = New-Object Windows.Controls.Button -Property @{ Content = $in; Tag = $r.P; Background = [Windows.Media.Brushes]::Transparent; BorderThickness = 0; HorizontalContentAlignment = 'Stretch'; Cursor = 'Hand'; Margin = '0,2,0,2'; Padding = 4 }
        $b.Add_Click({ Start-Process explorer.exe $this.Tag }); [void]$sp.Children.Add($b)
    }
    $w.Content = $sp; $w.ShowDialog() | Out-Null
}
function PerfLigar {
    $itens = @(Get-Process | Where-Object { $_.MainWindowTitle -and $_.Id -ne $PID } | Sort-Object WorkingSet64 -Descending | ForEach-Object { @{ Texto = "$($_.ProcessName)   —   $([math]::Round($_.WorkingSet64 / 1MB)) MB   —   $($_.MainWindowTitle)"; Valor = $_.Id } })
    Dialogo "Modo Performance: o que fechar?" "Ativar modo Performance e fechar os selecionados" $itens {
        param($sel)
        $dir = "$env:LOCALAPPDATA\VarreduraPC"; New-Item $dir -ItemType Directory -Force | Out-Null
        if ((powercfg /getactivescheme) -match '([0-9a-fA-F-]{36})') { $Matches[1] | Out-File "$dir\plano.txt" -Encoding ascii }
        powercfg /setactive SCHEME_MIN; Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -Name ToastEnabled -Value 0 -ErrorAction SilentlyContinue
        foreach ($id in $sel) { Stop-Process -Id $id -Force -ErrorAction SilentlyContinue }
    }
}
function PerfDesligar {
    $f = "$env:LOCALAPPDATA\VarreduraPC\plano.txt"; if (Test-Path $f) { powercfg /setactive ((Get-Content $f -Raw).Trim()) }
    Set-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications' -Name ToastEnabled -Value 1 -ErrorAction SilentlyContinue
    [Windows.MessageBox]::Show("Modo Performance desligado: plano de energia e notificações voltaram ao normal.", "GSTX Cleaner") | Out-Null
}
function AbrirFerramentas {
    $bc = New-Object Windows.Media.BrushConverter
    $w = New-Object Windows.Window -Property @{ Title = "GSTX Cleaner - Ferramentas"; Width = 580; Height = 580; WindowStartupLocation = 'CenterScreen'; Background = $bc.ConvertFrom('#0C0817') }
    $g = New-Object Windows.Controls.Primitives.UniformGrid -Property @{ Columns = 3; Margin = 14 }
    $cards = @(@('⚡', 'Início', { AbrirInicializacao }), @('📊', 'Espaço em disco', { AnalisarEspaco }), @('🎮', 'Performance: ligar', { PerfLigar }), @('⏹', 'Performance: desligar', { PerfDesligar }),
        @('🛡', 'Check-up de segurança', { CheckupSeguranca }), @('💽', 'Saúde do disco', { SaudeDisco }), @('🔋', 'Bateria', { RelatorioBateria }), @('🌐', 'Corrigir internet', { CorrigirInternet }),
        @('🛠', 'Reparos rápidos', { ReparosRapidos }), @('📋', 'Gerenciador de Tarefas', { Start-Process taskmgr }), @('🧼', 'Limpeza de Disco', { Start-Process cleanmgr }), @('📁', 'Pasta dos relatórios', { Start-Process explorer.exe $desktop }))
    foreach ($k in $cards) {
        $b = New-Object Windows.Controls.Button -Property @{ Content = "$($k[0])`n$($k[1])"; Margin = 6; FontSize = 14; Foreground = $bc.ConvertFrom('#E6E0FA'); Background = $bc.ConvertFrom('#1D1433'); BorderBrush = $bc.ConvertFrom('#40307A'); Cursor = 'Hand'; RenderTransformOrigin = '0.5,0.5'; Tag = $k[2] }
        $b.RenderTransform = New-Object Windows.Media.ScaleTransform(1, 1)
        $b.Add_MouseEnter({ foreach ($p in 'ScaleXProperty', 'ScaleYProperty') { $this.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::$p, (New-Object Windows.Media.Animation.DoubleAnimation(1.07, [TimeSpan]::FromMilliseconds(130)))) } })
        $b.Add_MouseLeave({ foreach ($p in 'ScaleXProperty', 'ScaleYProperty') { $this.RenderTransform.BeginAnimation([Windows.Media.ScaleTransform]::$p, (New-Object Windows.Media.Animation.DoubleAnimation(1, [TimeSpan]::FromMilliseconds(130)))) } })
        $b.Add_Click({ & $this.Tag }); [void]$g.Children.Add($b)
    }
    $w.Content = $g
    $w.Add_Loaded({ $this.BeginAnimation([Windows.Window]::OpacityProperty, (New-Object Windows.Media.Animation.DoubleAnimation(0, 1, [TimeSpan]::FromMilliseconds(350)))) })
    $w.ShowDialog() | Out-Null
}

# ====================================================================
#  BLOCO 9 - FUNCOES DE APOIO
# ====================================================================
# TamCat: tamanho (MB) de uma categoria de limpeza, para a previa
function TamCat($ct) {
    switch ($ct.K) {
        'log' { $b = (Get-ChildItem C:\Windows\Logs -Recurse -File -Include *.log, *.etl -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | Measure-Object Length -Sum).Sum }
        'thumb' { $b = (Get-ChildItem "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" -Filter thumbcache_*.db -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
        'npm' { $b = 0; if (Get-Command npm -ErrorAction SilentlyContinue) { $p = npm config get cache 2>$null; if ($p -and (Test-Path $p)) { $b = (Get-ChildItem $p -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } } }
        'lix' { $b = 0; foreach ($it in (New-Object -ComObject Shell.Application).NameSpace(10).Items()) { $b += $it.Size } }
        'old' { $b = (Get-ChildItem C:\Windows.old -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
        default { $b = 0; foreach ($a in $ct.P) { $b += (Get-ChildItem $a -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } }
    }
    [math]::Round([double]$b / 1MB, 1)
}

# CriarPonto: ponto de restauracao antes de desinstalar (pergunta se falhar)
function CriarPonto {
    try { Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue; Checkpoint-Computer -Description "GSTX Cleaner: antes de desinstalar" -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; return $true }
    catch { return ([Windows.MessageBox]::Show("Não foi possível criar o ponto de restauração ($($_.Exception.Message)).`n`nContinuar mesmo assim?", "GSTX Cleaner", 'YesNo', 'Warning') -eq 'Yes') }
}

# Nota: nota de saude do PC (0 a 100) com espaco livre, ameacas, inicializacao, suspeitos e falhas
function Nota($livre, $total, $ameacas, $susp, $falhas) {
    $n = 100; $p = 100 * $livre / $total
    if ($p -lt 10) { $n -= 25 } elseif ($p -lt 20) { $n -= 10 }
    $n -= [math]::Min(40, 30 * $ameacas); $n -= [math]::Min(15, 5 * $falhas)
    $ini = @(Get-CimInstance Win32_StartupCommand).Count; if ($ini -gt 10) { $n -= [math]::Min(15, 2 * ($ini - 10)) }
    if ($susp -gt 10) { $n -= 5 }
    [math]::Max(0, [int]$n)
}

# GerarHtml: relatorio bonito (cartoes + detalhes) salvo na Area de Trabalho
function GerarHtml($d) {
    $enc = [Net.WebUtility]::HtmlEncode((Get-Content $sync.Rel -Raw -ErrorAction SilentlyContinue))
    $cards = (($d.Cards | ForEach-Object { "<div class='c'><b>$($_[1])</b><span>$($_[0])</span></div>" }) -join '')
    $html = @"
<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>GSTX Cleaner - Relatório</title><style>
body{margin:0;font-family:Segoe UI,Arial,sans-serif;background:#0c0817;color:#e6e0fa}
header{padding:28px 40px;background:linear-gradient(90deg,#7C3AED,#A855F7);color:#fff}
header h1{margin:0;font-size:28px} header p{margin:4px 0 0;opacity:.9}
main{padding:28px 40px;max-width:1000px;margin:auto}
.g{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:14px;margin-bottom:26px}
.c{background:#150e26;border:1px solid #3b2a66;border-radius:14px;padding:16px}
.c b{display:block;font-size:24px;color:#C084FC} .c span{font-size:12px;color:#9a8fc0}
pre{background:#08050f;border:1px solid #3b2a66;border-radius:12px;padding:16px;white-space:pre-wrap;font-size:12px;color:#9FE8B8}
</style></head><body><header><h1>GSTX Cleaner v$Versao</h1><p>$($d.Data) &middot; by: GSTX</p></header>
<main><div class="g">$cards</div><h3>Relatório detalhado</h3><pre>$enc</pre></main></body></html>
"@
    $arq = Join-Path $desktop ("Relatorio-GSTX-" + (Get-Date -Format 'yyyy-MM-dd_HH-mm') + ".html"); $html | Out-File $arq -Encoding utf8; $arq
}

# Perfil: marca as etapas de um perfil pronto (Rapida, Completa, So limpeza)
function Perfil($marcar, $rapida) { for ($k = 0; $k -lt 8; $k++) { $Chk[$k].IsChecked = ($marcar -contains $k) }; $c.Rapida.IsChecked = $rapida }

# AbrirRelatorio: abre o relatorio HTML mais recente (ou o .txt, se nao houver)
function AbrirRelatorio {
    $r = Get-ChildItem $desktop -Filter "Relatorio-GSTX-*.html" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $r) { $r = Get-ChildItem $desktop -Filter "Relatorio-PC-*.txt" | Sort-Object LastWriteTime -Descending | Select-Object -First 1 }
    if ($r) { Start-Process $r.FullName } else { [Windows.MessageBox]::Show("Nenhum relatório encontrado ainda.", "GSTX Cleaner") | Out-Null }
}

# ====================================================================
#  BLOCO 10 - ATUALIZACAO DA TELA (TIMER)
#   A cada 0,5 s: le o $sync, calcula %, tempo restante e atualiza a janela.
#   Quando tudo termina, mostra resumo, grafico, notificacao e desliga (se pedido).
# ====================================================================
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(500)
$timer.Add_Tick({
    # 1) porcentagem da varredura
    $i = $sync.Step; $fr = $sync.Frac
    if ($sync.EstSec -gt 0) { $fr = [math]::Min(((Get-Date) - $sync.StepStart).TotalSeconds / $sync.EstSec, 0.95) }
    $W = 0..7 | ForEach-Object { if ($sync.Sel[$_]) { $Pesos[$_] } else { 0 } }; $tot = ($W | Measure-Object -Sum).Sum
    $done = 0; for ($k = 0; $k -lt $i; $k++) { $done += $W[$k] }
    $pct = 100 * ($done + $W[$i] * $fr) / $tot; if ($sync.Done) { $pct = 100 }
    $dec = (Get-Date) - $script:t0
    $rest = if ($sync.Done) { "00:00:00" } elseif ($pct -ge 2) { "~" + (Fmt ([TimeSpan]::FromSeconds($dec.TotalSeconds * (100 - $pct) / $pct))) } else { "calculando..." }
    $c.Barra.BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, (New-Object Windows.Media.Animation.DoubleAnimation($pct, [TimeSpan]::FromMilliseconds(450)))); $c.Pct.Text = ("{0:N0}%" -f $pct)
    $c.Etapa.Text = ("Etapa {0}/8 · {1}" -f ($i + 1), $Nomes[$i]); $c.Detalhe.Text = $sync.Detail
    $c.Tempo.Text = "Decorrido $(Fmt $dec)   ·   Restante $rest"
    $l = $null; while ($sync.Lines.TryDequeue([ref]$l)) { $c.Log.AppendText($l + "`n") }; $c.Log.ScrollToEnd()
    # 2) tudo terminou: resumo, grafico, notificacao e desligar/reiniciar
    if ($sync.Done) {
        $timer.Stop()
        $c.Etapa.Text = "✅  Varredura concluída"
        $c.Detalhe.Text = "Espaço livre em C: $($script:antes) GB → $($sync.Free) GB. Tempo total: $(Fmt $dec)." + $(if ($sync.Reboot) { "  Reinicie o PC para concluir as atualizações." } else { "" })
        $c.Detalhe.Text += "`nAmeaças: $($sync.Threats) · Windows Update: $($sync.WU) · Suspeitos: $($sync.Susp) · Temporários: $($sync.Temp) MB"
        $d = Get-PSDrive C; $tam = [math]::Round(($d.Used + $d.Free) / 1GB, 1); $ant = $script:antes; $dep = $sync.Free; $dif = [math]::Round($dep - $ant, 2)
        $c.Log.Visibility = 'Collapsed'; $c.Grafico.Visibility = 'Visible'
        foreach ($p in @(@($c.BarAntes, $c.TxtAntes, $ant), @($c.BarDepois, $c.TxtDepois, $dep))) {
            $p[0].Maximum = $tam; $p[1].Text = "$($p[2]) GB"
            $p[0].BeginAnimation([Windows.Controls.Primitives.RangeBase]::ValueProperty, (New-Object Windows.Media.Animation.DoubleAnimation(0, [double]$p[2], [TimeSpan]::FromSeconds(1.2))))
        }
        $c.TxtGanho.Text = if ($dif -ge 0) { "+$dif GB liberados (disco de $tam GB)" } else { "$([math]::Abs($dif)) GB a mais em uso (atualizações instaladas)" }
        $falhas = @($sync.Falhas.ToArray()); $nota = Nota $dep $tam $sync.Threats $sync.Susp $falhas.Count
        $rot = if ($nota -ge 85) { 'ótima' } elseif ($nota -ge 70) { 'boa' } elseif ($nota -ge 50) { 'regular' } else { 'precisa de atenção' }
        $c.Detalhe.Text = "Saúde do PC: $nota/100 ($rot)   ·   Livre em C: $ant → $dep GB   ·   Tempo: $(Fmt $dec)`nAmeaças: $($sync.Threats)   ·   Suspeitos: $($sync.Susp)   ·   Temporários: $($sync.Temp) MB   ·   Windows Update: $($sync.WU)"
        if ($falhas.Count) { $c.Detalhe.Text += "`n⚠ Falhou: " + ($falhas -join ' | ') }
        if ($sync.Reboot) { $c.Detalhe.Text += "`nReinicie o PC para concluir as atualizações." }
        try {
            $ci = [Globalization.CultureInfo]::InvariantCulture; $dirH = "$env:LOCALAPPDATA\VarreduraPC"; New-Item $dirH -ItemType Directory -Force | Out-Null; $arqH = "$dirH\historico.csv"
            if (-not (Test-Path $arqH)) { 'Data,Antes,Depois,Liberado,Nota' | Out-File $arqH -Encoding utf8 }
            ("{0},{1},{2},{3},{4}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm'), $ant.ToString($ci), $dep.ToString($ci), $dif.ToString($ci), $nota) | Out-File $arqH -Append -Encoding utf8
            [void](GerarHtml @{ Data = (Get-Date -Format 'dd/MM/yyyy HH:mm'); Cards = @(@('Saúde do PC', "$nota/100"), @('Ameaças', $sync.Threats), @('Suspeitos', $sync.Susp), @('Livre antes → depois', "$ant → $dep GB"), @('Temporários limpos', "$($sync.Temp) MB"), @('Tempo total', (Fmt $dec)), @('Falhas', $falhas.Count)) })
        } catch {}
        if ($sync.SuspLista.Count) { $c.RevSusp.Visibility = 'Visible' }
        $c.Botoes.Visibility = 'Visible'; $c.Cancelar.Visibility = 'Collapsed'; if ($sync.Cand.Count) { $c.RevFim.Visibility = 'Visible' }
        Add-Type -AssemblyName System.Windows.Forms
        $ni = New-Object Windows.Forms.NotifyIcon; $ni.Icon = [Drawing.SystemIcons]::Information; $ni.Visible = $true
        $ni.ShowBalloonTip(8000, "GSTX Cleaner", "Varredura concluída em $(Fmt $dec).", 'Info')
        if ($c.Fim.SelectedIndex -gt 0) {
            $arg = if ($c.Fim.SelectedIndex -eq 1) { '/s' } else { '/r' }; shutdown $arg /t 60 /c "GSTX Cleaner: fim da varredura"
            $script:shut = $true; $c.Sair.Content = "Cancelar desligamento"; $c.Detalhe.Text += "`nO PC vai $(if ($arg -eq '/s') { 'desligar' } else { 'reiniciar' }) em 60 s."
        }
    }
})

# ====================================================================
#  BLOCO 11 - BOTOES (O QUE CADA CLIQUE FAZ)
# ====================================================================
# Iniciar: valida as escolhas, liga o motor (BLOCO 4)
$c.Iniciar.Add_Click({
    $sync.Sel = @($Chk | ForEach-Object { [bool]$_.IsChecked }); $sync.WinOld = [bool]$c.WinOld.IsChecked
    if (-not ($sync.Sel -contains $true)) { [Windows.MessageBox]::Show("Marque pelo menos uma etapa.", "GSTX Cleaner") | Out-Null; return }
    if ($sync.Sel[1]) {
        $lista = @($Cats); if ($c.WinOld.IsChecked -and (Test-Path C:\Windows.old)) { $lista += $CatOld }
        $win.Cursor = 'Wait'; PreviaLimpeza $lista; $win.Cursor = $null
        if (-not $script:prevOk) { return }
        $sync.Cats = $script:prevSel
    }
    $sync.Rapida = [bool]$c.Rapida.IsChecked
    $sync.Rel = Join-Path $desktop ("Relatorio-PC-" + (Get-Date -Format 'yyyy-MM-dd_HH-mm') + ".txt")
    "Relatório de varredura - $(Get-Date)" | Out-File $sync.Rel -Encoding utf8
    $script:t0 = Get-Date; $script:antes = [math]::Round((Get-PSDrive C).Free / 1GB, 2)
    $c.TelaInicio.Visibility = 'Collapsed'; $c.TelaRodando.Visibility = 'Visible'
    $rs = [runspacefactory]::CreateRunspace(); $rs.Open(); $rs.SessionStateProxy.SetVariable('sync', $sync)
    $script:ps = [powershell]::Create(); $script:ps.Runspace = $rs
    [void]$script:ps.AddScript($worker); [void]$script:ps.BeginInvoke()
    $timer.Start()
})
$c.RelIni.Add_Click({ AbrirRelatorio })
$c.Rel.Add_Click({ AbrirRelatorio })
# Sair/Cancelar desligamento, Desinstalar, Revisar arquivos, Cancelar varredura
$c.Sair.Add_Click({ if ($script:shut) { shutdown /a; $script:shut = $false; $c.Sair.Content = "Fechar" } else { $win.Close() } })
$c.Desin.Add_Click({ AbrirDesinstalador })
$c.RevFim.Add_Click({ AbrirArquivos })
$c.RevSusp.Add_Click({ AbrirSuspeitos })
$c.Ferr.Add_Click({ AbrirFerramentas })
$c.Hist.Add_Click({ AbrirHistorico })
$c.PfRapida.Add_Click({ Perfil @(0, 1, 3) $true })
$c.PfCompleta.Add_Click({ Perfil (0..7) $false })
$c.PfLimpeza.Add_Click({ Perfil @(1) $false })
$c.Cancelar.Add_Click({
    $timer.Stop(); $sync.Done = $true
    & "$env:ProgramFiles\Windows Defender\MpCmdRun.exe" -Cancel | Out-Null
    Get-Process winget, dism, sfc, DismHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    try { [void]$script:ps.BeginStop($null, $null) } catch {}
    $c.Etapa.Text = "⛔  Varredura cancelada"; $c.Detalhe.Text = "O relatório parcial foi salvo na Área de Trabalho."
    $c.Cancelar.Visibility = 'Collapsed'; $c.Botoes.Visibility = 'Visible'
})
$c.Fechar.Add_Click({ $win.Close() })
$win.Add_MouseLeftButtonDown({ try { $win.DragMove() } catch {} })
$win.Add_Closing({
    if ($c.TelaRodando.Visibility -eq 'Visible' -and -not $sync.Done) {
        if ([Windows.MessageBox]::Show("A varredura ainda está em andamento. Fechar mesmo assim?", "GSTX Cleaner", 'YesNo', 'Question') -ne 'Yes') { $_.Cancel = $true }
    }
})
# ====================================================================
#  BLOCO 12 - ABRIR A JANELA
#   O programa fica parado aqui ate a janela ser fechada.
# ====================================================================
$win.Height = [math]::Min($win.Height, [Windows.SystemParameters]::WorkArea.Height - 16)
$win.ShowDialog() | Out-Null
[Environment]::Exit(0)
