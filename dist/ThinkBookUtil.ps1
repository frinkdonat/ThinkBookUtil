#requires -Version 5.1
<#
.SYNOPSIS
    ThinkBookUtil - Standalone zero-local-file release bundle for ThinkPad T14s Gen 1 AMD.
.DESCRIPTION
    Compiled from src/ via Build-Release.ps1 (CTT WinUtil-style single-script distribution).
    Pure ASCII, LF line endings, UTF-8 without BOM; safe for direct 'irm <raw-url> | iex' execution.
#>
[CmdletBinding()]
param([switch]$HeadlessTest)

$Script:EmbeddedApp      = $true
$Script:SelfCompiledPath = $PSCommandPath

function Start-ThinkBookUtil {
    [CmdletBinding()]
    param([switch]$HeadlessTest)

    $Script:EmbeddedApp = $true

    $Script:EmbeddedXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="ThinkBookUtil - ThinkPad T14s Gen 1 AMD | Omakase Edition"
        Width="980" Height="670" MinWidth="860" MinHeight="580"
        WindowStartupLocation="CenterScreen"
        Background="#0F1117" Foreground="#F3F4F6"
        FontFamily="Segoe UI">

    <Window.Resources>
        <Style x:Key="NavButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#9CA3AF"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="HorizontalContentAlignment" Value="Left"/>
            <Setter Property="Padding" Value="14,10"/>
            <Setter Property="Margin" Value="0,2"/>
            <Setter Property="FontSize" Value="13.5"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1E2230"/>
                                <Setter Property="Foreground" Value="#F9FAFB"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="PrimaryButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="#3B82F6"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Padding" Value="22,12"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" CornerRadius="10" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2563EB"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.5"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="DangerOutlineButtonStyle" TargetType="Button">
            <Setter Property="Background" Value="#161922"/>
            <Setter Property="Foreground" Value="#F87171"/>
            <Setter Property="BorderBrush" Value="#7F1D1D"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="18,12"/>
            <Setter Property="FontSize" Value="13.5"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="10" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#2A161B"/>
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.5"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style x:Key="MetricCardStyle" TargetType="Border">
            <Setter Property="Background" Value="#161922"/>
            <Setter Property="BorderBrush" Value="#252A38"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="CornerRadius" Value="12"/>
            <Setter Property="Padding" Value="16"/>
            <Setter Property="Margin" Value="6"/>
        </Style>
    </Window.Resources>

    <Grid>
        <Grid.ColumnDefinitions>
            <ColumnDefinition Width="220"/>
            <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>

        <!-- Sidebar -->
        <Border Grid.Column="0" Background="#131620" BorderBrush="#222634" BorderThickness="0,0,1,0" Padding="14,18">
            <DockPanel LastChildFill="False">
                <StackPanel DockPanel.Dock="Top">
                    <TextBlock Text="ThinkBookUtil" FontSize="19" FontWeight="Bold" Foreground="#F9FAFB"/>
                    <TextBlock Text="T14s Gen 1 AMD | Omakase" FontSize="11.5" Foreground="#6B7280" Margin="0,2,0,18"/>

                    <Button x:Name="NavHome" Content="Home (Omakase)" Style="{StaticResource NavButtonStyle}" Background="#1E2230" Foreground="#F9FAFB" FontWeight="SemiBold"/>
                    <Button x:Name="NavPower" Content="Power &amp; CPU" Style="{StaticResource NavButtonStyle}"/>
                    <Button x:Name="NavSleep" Content="Sleep &amp; Radio" Style="{StaticResource NavButtonStyle}"/>
                    <Button x:Name="NavDebloat" Content="Debloat &amp; Privacy" Style="{StaticResource NavButtonStyle}"/>
                    <Button x:Name="NavThinkPad" Content="ThinkPad &amp; Polish" Style="{StaticResource NavButtonStyle}"/>
                </StackPanel>

                <StackPanel DockPanel.Dock="Bottom">
                    <TextBlock Text="Zero third-party drivers" FontSize="11" Foreground="#4B5563"/>
                    <TextBlock x:Name="TxtVersion" Text="v1.0.2 | MIT License" FontSize="11" Foreground="#4B5563" Margin="0,2,0,0"/>
                </StackPanel>
            </DockPanel>
        </Border>

        <!-- Main Content -->
        <DockPanel Grid.Column="1" Margin="22,18,22,16">
            <!-- Non-Admin Banner -->
            <Border x:Name="AdminBanner" DockPanel.Dock="Top" Background="#2A2010" BorderBrush="#92400E" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,0,0,10" Visibility="Collapsed">
                <DockPanel>
                    <Button x:Name="BtnElevate" DockPanel.Dock="Right" Content="Relaunch as Admin" Background="#D97706" Foreground="#FFFFFF" BorderThickness="0" Padding="12,5" FontSize="12" FontWeight="SemiBold" Cursor="Hand"/>
                    <TextBlock Text="Read-only preview mode - Administrator privileges are needed to apply or revert system tweaks." VerticalAlignment="Center" Foreground="#FDE68A" FontSize="12.5"/>
                </DockPanel>
            </Border>

            <!-- Non-Target Hardware Banner -->
            <Border x:Name="HardwareBanner" DockPanel.Dock="Top" Background="#172554" BorderBrush="#1D4ED8" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,0,0,10" Visibility="Collapsed">
                <TextBlock x:Name="TxtHardwareBanner" Text="Non-ThinkPad hardware detected: AMD/ThinkPad-specific BIOS checks are safely skipped." VerticalAlignment="Center" Foreground="#BFDBFE" FontSize="12"/>
            </Border>

            <!-- Footer Progress & Status -->
            <Border DockPanel.Dock="Bottom" Background="#161922" BorderBrush="#252A38" BorderThickness="1" CornerRadius="8" Padding="12,8" Margin="0,12,0,0">
                <Grid>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="200"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock x:Name="TxtStatus" Text="Ready - live telemetry active." VerticalAlignment="Center" Foreground="#9CA3AF" FontSize="12"/>
                    <ProgressBar x:Name="ProgressBarMain" Grid.Column="1" Height="8" Minimum="0" Maximum="100" Value="0" Background="#0F1117" Foreground="#3B82F6" BorderThickness="0"/>
                </Grid>
            </Border>

            <!-- View 1: Home Omakase -->
            <Grid x:Name="ViewHome" Visibility="Visible">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>

                <StackPanel Grid.Row="0" Margin="6,0,6,10">
                    <TextBlock Text="MacBook Mode Dashboard" FontSize="22" FontWeight="Bold" Foreground="#F9FAFB"/>
                    <TextBlock Text="Everything Windows Settings leaves out - curated and verified for your Ryzen 5 PRO 4650U." FontSize="13" Foreground="#9CA3AF" Margin="0,3,0,0"/>
                </StackPanel>

                <!-- 2x3 Live Metric Cards -->
                <Grid Grid.Row="1" VerticalAlignment="Top">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="*"/>
                    </Grid.ColumnDefinitions>

                    <Border Grid.Row="0" Grid.Column="0" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="LIVE POWER DRAW" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtDrainValue" Text="-- W" FontSize="26" FontWeight="Bold" Foreground="#22C55E" Margin="0,6,0,2"/>
                            <TextBlock x:Name="TxtDrainSub" Text="Checking battery..." FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>

                    <Border Grid.Row="0" Grid.Column="1" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="ESTIMATED RUNTIME" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtRuntimeValue" Text="-- hrs" FontSize="26" FontWeight="Bold" Foreground="#F9FAFB" Margin="0,6,0,2"/>
                            <TextBlock x:Name="TxtRuntimeSub" Text="-- / -- Wh" FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>

                    <Border Grid.Row="0" Grid.Column="2" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="LAST SLEEP EFFICIENCY" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtSleepValue" Text="--% DRIPS" FontSize="26" FontWeight="Bold" Foreground="#60A5FA" Margin="0,6,0,2"/>
                            <TextBlock x:Name="TxtSleepSub" Text="Modern Standby + Hibernate" FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>

                    <Border Grid.Row="1" Grid.Column="0" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="MACBOOK READINESS" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtScoreValue" Text="--%" FontSize="26" FontWeight="Bold" Foreground="#22C55E" Margin="0,6,0,2"/>
                            <TextBlock x:Name="TxtScoreSub" Text="-- / -- optimal" FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>

                    <Border Grid.Row="1" Grid.Column="1" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="CPU &amp; BACKLIGHT" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtCpuBrightValue" Text="--% | --%" FontSize="26" FontWeight="Bold" Foreground="#F9FAFB" Margin="0,6,0,2"/>
                            <TextBlock x:Name="TxtCpuBrightSub" Text="CPU load | Screen brightness" FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>

                    <Border Grid.Row="1" Grid.Column="2" Style="{StaticResource MetricCardStyle}">
                        <StackPanel>
                            <TextBlock Text="TOP ACTIVE PROCESS" FontSize="11" FontWeight="SemiBold" Foreground="#6B7280"/>
                            <TextBlock x:Name="TxtTopAppValue" Text="--" FontSize="22" FontWeight="Bold" Foreground="#F9FAFB" Margin="0,8,0,4" TextTrimming="CharacterEllipsis"/>
                            <TextBlock x:Name="TxtTopAppSub" Text="Highest cumulative CPU" FontSize="12" Foreground="#9CA3AF"/>
                        </StackPanel>
                    </Border>
                </Grid>

                <!-- Pure 2-Button Hero Action Bar -->
                <Border Grid.Row="2" Background="#161922" BorderBrush="#252A38" BorderThickness="1" CornerRadius="12" Padding="18" Margin="6,8,6,0">
                    <DockPanel>
                        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
                            <Button x:Name="BtnApplyOmakase" Content="Apply / Fix Drift (Omakase)" Style="{StaticResource PrimaryButtonStyle}" Margin="0,0,10,0"/>
                            <Button x:Name="BtnRevertAll" Content="Revert All to Stock" Style="{StaticResource DangerOutlineButtonStyle}"/>
                        </StackPanel>
                        <StackPanel VerticalAlignment="Center" Margin="0,0,16,0">
                            <TextBlock Text="Chef's Omakase Setup" FontSize="15" FontWeight="SemiBold" Foreground="#F9FAFB"/>
                            <TextBlock Text="One click enforces all power, sleep, radio, debloat, and desktop polish tweaks with full backup." FontSize="12.5" Foreground="#9CA3AF" TextWrapping="Wrap" Margin="0,3,0,0"/>
                        </StackPanel>
                    </DockPanel>
                </Border>
            </Grid>

            <!-- View 2: Audit Tabs -->
            <Grid x:Name="ViewAudit" Visibility="Collapsed">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>

                <DockPanel Grid.Row="0" Margin="0,0,0,12">
                    <TextBlock x:Name="TxtAuditSummary" DockPanel.Dock="Right" Text="0 Optimal | 0 Drifted" VerticalAlignment="Center" FontSize="13" FontWeight="SemiBold" Foreground="#9CA3AF"/>
                    <TextBlock x:Name="TxtAuditTitle" Text="Category Audit" FontSize="22" FontWeight="Bold" Foreground="#F9FAFB"/>
                </DockPanel>

                <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="0,0,6,0">
                    <StackPanel x:Name="AuditRowsHost"/>
                </ScrollViewer>

                <Expander x:Name="ExpTechnical" Grid.Row="2" Header="Inspect Technical Details" Foreground="#9CA3AF" Background="#161922" BorderBrush="#252A38" BorderThickness="1" Padding="8" Margin="0,10,0,0" IsExpanded="False">
                    <ScrollViewer MaxHeight="150" VerticalScrollBarVisibility="Auto">
                        <StackPanel x:Name="TechRowsHost" Margin="4"/>
                    </ScrollViewer>
                </Expander>
            </Grid>
        </DockPanel>
    </Grid>
</Window>
'@

# --- Config.ps1 ---
$Script:AppName        = "ThinkBookUtil"
$Script:AppVersion     = "1.0.2"
$Script:TargetHardware = "ThinkPad T14s Gen 1 AMD (Ryzen 5 PRO 4650U)"

$Script:RepoSlug = "frinkdonat/ThinkBookUtil"

# All state (backups, logs) lives under LOCALAPPDATA so it behaves identically when run
# from GitHub (irm | iex), from a local clone, or after the local project is deleted.
$Script:DataRoot  = Join-Path $env:LOCALAPPDATA "ThinkBookUtil"
$Script:BackupDir = Join-Path $Script:DataRoot "backups"
$Script:ReportDir = Join-Path $Script:DataRoot "reports"

# Updater services that re-assert their own startup type; treated as Optimal when simply Stopped.
$Script:SelfHealingServices = @("edgeupdate", "GoogleUpdaterService*", "GoogleUpdaterInternalService*")

$Script:BalancedScheme   = "381b4222-f694-41f0-9685-ff5bb260df2e"
$Script:OverlayMinScheme = "961cc777-2547-4f9d-8174-7d86181b8a7a"

$Script:ProtectedLenovoServices = @(
    "IBMPMSVC", "LITSSVC", "LPlatSvc", "TPHKLOAD", "LenovoVantageService",
    "WSearch", "ClickToRunSvc", "WinDefend", "RpcSs", "DcomLaunch",
    "PlugPlay", "Power", "WlanSvc", "EventLog", "AudioSrv", "AudioEndpointBuilder"
)

# Declarative Power Plan & Overlay checks (Tab 1: Power & CPU, Tab 2: Sleep & Radio)
$Script:PowerSettingsCatalog = @(
    # --- Tab 1: Power & CPU ---
    @{ Key="PROCFREQMAX"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Primary)"; Friendly="Caps battery boost spikes at the 2.6 GHz Zen 2 efficiency sweet spot"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e100"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PROCFREQMAX1"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Class 1)"; Friendly="Applies 2.6 GHz efficiency cap to class-1 scheduling"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e101"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PROCFREQMAX2"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Class 2)"; Friendly="Applies 2.6 GHz efficiency cap to class-2 scheduling"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e102"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PERFBOOSTMODE"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Processor Performance Boost Mode"; Friendly="Uses Efficient Enabled (3) instead of Aggressive (2) to eliminate voltage spikes"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="be337238-0d82-4146-a960-4f3749d470c7"; Target=3; Stock=2; Unit="" },
    @{ Key="PERFEPP"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Primary)"; Friendly="Biases Ryzen CPPC hardware scheduler strongly toward battery efficiency (85%)"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6863"; Target=85; Stock=50; Unit="%" },
    @{ Key="PERFEPP1"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Class 1)"; Friendly="Consistent 85% efficiency preference for heterogeneous class 1"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6864"; Target=85; Stock=50; Unit="%" },
    @{ Key="PERFEPP2"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Class 2)"; Friendly="Consistent 85% efficiency preference for heterogeneous class 2"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6865"; Target=85; Stock=50; Unit="%" },
    @{ Key="CPMINCORES"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Minimum Unparked Cores"; Friendly="Allows parking all idle CPU cores (0% floor) during light tasks"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="0cc5b647-c1df-4637-891a-dec35c318583"; Target=0; Stock=10; Unit="%" },
    @{ Key="PERFBOOSTPOL"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Boost Policy Aggressiveness"; Friendly="Reduces transient boost sensitivity (15%) on battery"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="45bcc044-d885-43e2-8605-ee0ec6e96b59"; Target=15; Stock=40; Unit="%" },
    @{ Key="PERFDECTHRESHOLD"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Performance Decrease Threshold"; Friendly="Steps CPU clocks back down faster after brief load bursts"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="12a0ab44-fe28-4fa9-b3bd-4b64f44960a6"; Target=45; Stock=30; Unit="%" },
    @{ Key="PERFCHECK"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Processor Check Interval"; Friendly="Polls P-state transitions at 45 ms for smoother idle residency"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="4d2b0152-7d5c-498b-88e2-34345392a2c5"; Target=45; Stock=30; Unit="ms" },
    @{ Key="SYSCOOLPOL"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="System Cooling Policy"; Friendly="Passive cooling first on battery for silent MacBook-like acoustics"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="94d3a615-a899-4ac5-ae2b-e4d8f634367f"; Target=0; Stock=0; Unit="" },
    @{ Key="COALTIME"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="I/O Timer Coalescing"; Friendly="Batches background I/O wakeups (100 ms) like macOS Timer Coalescing"; Sub="2e601130-5351-4d9d-8e04-252966bad054"; Guid="c36f0eb4-2988-4a70-8eee-0884fc2c2433"; Target=100; Stock=50; Unit="ms" },
    @{ Key="GPUPREFERENCEPOLICY"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="GPU Preference Policy"; Friendly="Favors low-power integrated Radeon state (1) on battery"; Sub="5fb4938d-1ee8-4b0f-9a3c-5036b0ab995c"; Guid="dd848b2a-8a5d-4451-9ae2-39cd41658f6c"; Target=1; Stock=0; Unit="" },
    @{ Key="AMD_POWER_SLIDER"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="AMD Power Slider"; Friendly="Pins AMD power driver overlay to Battery Saver (0) on DC"; Sub="c763b4ec-0e50-4b6b-9bed-2b92a6ee884e"; Guid="7ec1751b-60ed-4588-afb5-9819d3d77d90"; Target=0; Stock=2; Unit="" },
    @{ Key="ESBATTTHRESHOLD"; Scheme="Balanced"; Tab="Power & CPU"; Group="Energy Saver"; Title="Always-On Energy Saver Threshold"; Friendly="Keeps Energy Saver active at 100% on battery to throttle background sync"; Sub="de830923-a562-41af-a086-e3a2c6bad2da"; Guid="e69653ca-cf7f-4f05-aa73-cb833fa90ad4"; Target=100; Stock=30; Unit="%" },
    @{ Key="ESBRIGHTNESS"; Scheme="Balanced"; Tab="Power & CPU"; Group="Energy Saver"; Title="Energy Saver Screen Scaling"; Friendly="Prevents harsh brightness drops (90%) while Energy Saver runs continuously"; Sub="de830923-a562-41af-a086-e3a2c6bad2da"; Guid="13d09884-f74e-474a-a852-b6bde8ad03a8"; Target=90; Stock=100; Unit="%" },
    @{ Key="MIN_PERFEPP"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay EPP (Best Efficiency)"; Friendly="Aligns Windows Best Power Efficiency overlay EPP to 85%"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6863"; Target=85; Stock=70; Unit="%" },
    @{ Key="MIN_GPUPREF"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay GPU Policy"; Friendly="Keeps Best Efficiency overlay on Power Saving GPU preference"; Sub="5fb4938d-1ee8-4b0f-9a3c-5036b0ab995c"; Guid="dd848b2a-8a5d-4451-9ae2-39cd41658f6c"; Target=1; Stock=1; Unit="" },
    @{ Key="MIN_AMD_SLIDER"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay AMD Slider"; Friendly="Sets Best Efficiency overlay AMD Power Slider to 0 (Battery Saver)"; Sub="c763b4ec-0e50-4b6b-9bed-2b92a6ee884e"; Guid="7ec1751b-60ed-4588-afb5-9819d3d77d90"; Target=0; Stock=1; Unit="" },

    # --- Tab 2: Sleep & Radio ---
    @{ Key="CONNECTIVITYINSTANDBY"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Network During Modern Standby"; Friendly="Disables Wi-Fi polling during sleep (0) to eliminate standby drain"; Sub="fea3413e-7e05-4911-9a71-700331f1c294"; Guid="f15576e8-98b7-4186-b944-eafa664402d9"; Target=0; Stock=2; Unit="" },
    @{ Key="DISCONNECTEDSTANDBYMODE"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Disconnected Standby Mode"; Friendly="Uses Aggressive (1) deep hardware sleep when lid is closed"; Sub="fea3413e-7e05-4911-9a71-700331f1c294"; Guid="68afb2d9-ee95-47a8-8f50-4115088073b1"; Target=1; Stock=0; Unit="" },
    @{ Key="HIBERNATEIDLE"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Auto-Hibernate Timeout"; Friendly="Transitions from Modern Standby to 0%-drain Hibernate after 30 minutes"; Sub="238c9fa8-0aad-41ed-83f4-97be242c8f20"; Guid="9d7815a6-7ee4-497e-8888-515a05f02364"; Target=1800; Stock=0; Unit="sec" },
    @{ Key="STANDBYBUDGETPERCENT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Adaptive Standby Drain Cap"; Friendly="Forces auto-hibernate if sleep ever uses more than 2% battery"; Sub="8619b916-e004-4dd8-9b66-dae86f806698"; Guid="9fe527be-1b70-48da-930d-7bcf17b44990"; Target=2; Stock=5; Unit="%" },
    @{ Key="WIRELESS_PSM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Wireless Adapter Power Saving"; Friendly="Sets Wi-Fi power saving to Maximum (3) on battery"; Sub="19cbb8fa-5279-450e-9fac-8a3d5fedd0c1"; Guid="12bbebe6-58d6-4636-95bb-3217ef867c1a"; Target=3; Stock=2; Unit="" },
    @{ Key="USB3_LPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="USB 3 Link Power Management"; Friendly="Uses Maximum Power Savings (3) for idle USB ports/controllers"; Sub="2a737441-1930-4402-8d77-b2bebba308a3"; Guid="d4e98f31-5ffe-4ce1-be31-1b38b384c009"; Target=3; Stock=2; Unit="" },
    @{ Key="AHCI_LPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="AHCI Link Power Management"; Friendly="Enables HIPM+DIPM (2) for storage link idle transitions"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="0b2d69d7-a2a1-449c-9680-f91c70521c60"; Target=2; Stock=1; Unit="" },
    @{ Key="NVME_IDLE_TIMEOUT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Primary NVMe Idle Timeout"; Friendly="Drops SSD into low-power state after 30 ms of inactivity"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="d639518a-e56d-4345-8af2-b9f32fb26109"; Target=30; Stock=100; Unit="ms" },
    @{ Key="NVME_SEC_IDLE_TIMEOUT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Secondary NVMe Idle Timeout"; Friendly="Aggressive 250 ms idle timeout for secondary NVMe transitions"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="d3d55efd-c1ff-424e-9dc3-441be7833010"; Target=250; Stock=1000; Unit="ms" },
    @{ Key="NVME_NOPPME"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="NVMe Non-Operational Power State"; Friendly="Allows autonomous low-power NVMe states (NOPPME=1) on battery"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="fc7372b6-ab2d-43ee-8797-15e9841f2cca"; Target=1; Stock=0; Unit="" },
    @{ Key="PCIE_ASPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="PCI Express Link Power (ASPM)"; Friendly="Maximum Power Savings (2) across PCIe lanes on battery"; Sub="501a4d13-42af-4429-9fd1-a8218c268e20"; Guid="ee12f906-d277-404b-b6da-e5fa1a576df5"; Target=2; Stock=2; Unit="" },
    @{ Key="VIDEO_PLAYBACK"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Video Playback Power Bias"; Friendly="Optimizes hardware video decode for power efficiency (2)"; Sub="9596fb26-9850-41fd-ac3e-f7c3c00afd4b"; Guid="34c7b99f-9a6d-4b3c-8dc7-b6693b78cef4"; Target=2; Stock=1; Unit="" },
    @{ Key="VIDEODIM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Display Auto-Dim Timer"; Friendly="Dims display after 45s idle (fixing stock bug where dim never ran)"; Sub="7516b95f-f776-4464-8c53-06167f40cc99"; Guid="17aaa29b-8b43-4b94-aafe-35f64daaf1ee"; Target=45; Stock=225; Unit="sec" },
    @{ Key="VIDEODIMLEVEL"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Dimmed Display Level"; Friendly="Dims idle panel down to 25% before screen-off"; Sub="7516b95f-f776-4464-8c53-06167f40cc99"; Guid="f1fbfde2-a960-4165-9f88-50667911ce96"; Target=25; Stock=50; Unit="%" }
)

$Script:WifiAdvancedTargets = @(
    @{ Keyword="*WakeOnMagicPacket"; Title="Wi-Fi Wake on Magic Packet"; Friendly="Prevents LAN magic packets from waking laptop in sleep"; Target="0" },
    @{ Keyword="*WakeOnPattern"; Title="Wi-Fi Wake on Pattern Match"; Friendly="Prevents random network chatter from waking Modern Standby"; Target="0" },
    @{ Keyword="uAPSDSupport"; Title="Intel AX200 U-APSD Power Save"; Friendly="Enables WMM Unscheduled Automatic Power Save Delivery on Wi-Fi 6"; Target="1" },
    @{ Keyword="*DeviceSleepOnDisconnect"; Title="Sleep Wi-Fi Radio on Disconnect"; Friendly="Drops AX200 radio into low-power state when disconnected"; Target="1" }
)

# Tab 3: Debloat & Privacy
$Script:TargetServices = @(
    @{ Pattern="Parsec"; Title="Parsec Background Daemon"; Friendly="Manual startup so Parsec works whenever opened without draining idle"; },
    @{ Pattern="AMD Crash Defender Service"; Title="AMD Crash Defender"; Friendly="Manual startup to stop background telemetry polling"; },
    @{ Pattern="DiagTrack"; Title="Connected User Experiences & Telemetry"; Friendly="Manual/stopped to eliminate background diagnostic uploads"; },
    @{ Pattern="SysMain"; Title="SysMain (Superfetch)"; Friendly="Manual/stopped; unnecessary on fast NVMe SSDs"; },
    @{ Pattern="LenovoSmartStandby"; Title="Lenovo Smart Standby"; Friendly="Manual/stopped so Windows hibernation & Modern Standby stay predictable"; },
    @{ Pattern="edgeupdate"; Title="Microsoft Edge Update Service"; Friendly="Manual startup to prevent periodic background update checks"; },
    @{ Pattern="GoogleUpdaterService*"; Title="Google Updater Service"; Friendly="Manual startup; stops constant Chrome update polling"; },
    @{ Pattern="GoogleUpdaterInternalService*"; Title="Google Internal Updater"; Friendly="Manual startup; stops secondary updater polling"; },
    @{ Pattern="InventorySvc"; Title="Program Inventory Service"; Friendly="Manual/stopped to avoid background app telemetry scans"; },
    @{ Pattern="whesvc"; Title="Windows Health & Optimized Experiences"; Friendly="Manual/stopped to reduce background diagnostics"; },
    @{ Pattern="WSAIFabricSvc"; Title="Windows AI Fabric Service"; Friendly="Manual/stopped (unneeded on non-NPU Ryzen 4650U)"; },
    @{ Pattern="PcaSvc"; Title="Program Compatibility Assistant"; Friendly="Manual startup to minimize background compatibility hooks"; }
)

$Script:TelemetryTasks = @(
    @{ Path="\Microsoft\Windows\Application Experience\"; Name="Microsoft Compatibility Appraiser Exp"; Title="Compatibility Appraiser"; Friendly="Stops scheduled background disk/app telemetry sweeps" },
    @{ Path="\Microsoft\Windows\Customer Experience Improvement Program\"; Name="Consolidator"; Title="CEIP Consolidator"; Friendly="Disables Windows Customer Experience upload task" },
    @{ Path="\Microsoft\Windows\Customer Experience Improvement Program\"; Name="UsbCeip"; Title="USB Telemetry Task"; Friendly="Stops periodic USB device usage telemetry" },
    @{ Path="\Microsoft\Windows\Maps\"; Name="MapsToastTask"; Title="Offline Maps Toast"; Friendly="Disables background Maps notification checks" },
    @{ Path="\Microsoft\Windows\PerformanceTrace\"; Name="ShowFeedbackToast"; Title="Performance Feedback Toast"; Friendly="Disables background performance feedback prompts" },
    @{ Path="\Microsoft\Windows\Windows Error Reporting\"; Name="QueueReporting"; Title="Error Reporting Queue"; Friendly="Stops background crash-report queue uploads" },
    @{ Path="\Microsoft\Windows\DiskDiagnostic\"; Name="Microsoft-Windows-DiskDiagnosticDataCollector"; Title="Disk Diagnostic Collector"; Friendly="Disables scheduled S.M.A.R.T. telemetry uploads" },
    @{ Path="\Microsoft\Windows\Sustainability\"; Name="SustainabilityTelemetry"; Title="Sustainability Telemetry"; Friendly="Disables periodic Windows sustainability telemetry sweep" }
)

$Script:HklmPolicies = @(
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="BackgroundModeEnabled"; Val=0; Title="Chrome: Disable Background Apps"; Friendly="Stops Chrome processes staying resident after closing browser" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="HighEfficiencyModeEnabled"; Val=1; Title="Chrome: Memory Saver"; Friendly="Automatically suspends idle tabs to save RAM & CPU" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="BatterySaverModeAvailability"; Val=2; Title="Chrome: Auto Battery Saver"; Friendly="Enables Chrome Energy Saver automatically on battery" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="BackgroundModeEnabled"; Val=0; Title="Edge: Disable Background Mode"; Friendly="Stops Edge processes running invisibly in background" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="SleepingTabsEnabled"; Val=1; Title="Edge: Sleeping Tabs"; Friendly="Freezes inactive tabs to cut browser battery draw" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="EfficiencyModeEnabled"; Val=1; Title="Edge: Efficiency Mode"; Friendly="Throttles background tab timers and GPU activity" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="EfficiencyModeOnPowerEnabled"; Val=1; Title="Edge: Efficiency Mode on Battery"; Friendly="Activates aggressive tab efficiency whenever unplugged" },
    @{ Tab="Debloat & Privacy"; Group="Windows Policies"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"; Name="DODownloadMode"; Val=0; Title="Disable P2P Update Sharing"; Friendly="Stops Windows Update uploading patches to other PCs" },
    @{ Tab="Debloat & Privacy"; Group="Windows Policies"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"; Name="AllowTelemetry"; Val=0; Title="Minimize Diagnostic Telemetry"; Friendly="Caps Windows diagnostic collection to minimum policy level" }
)

# Tab 4: ThinkPad & Polish (HKCU + Classic Win11 + Touchpad/Input)
$Script:HkcuTweaks = @(
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="EnableTransparency"; Val=0; Type="DWord"; Title="Disable Acrylic Transparency Blur"; Friendly="Eliminates continuous DWM GPU shader blur for crisper UI & lower draw" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\System\GameConfigStore"; Name="GameDVR_Enabled"; Val=0; Type="DWord"; Title="Disable GameDVR Recording"; Friendly="Stops background Xbox overlay capture hooks" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"; Name="AppCaptureEnabled"; Val=0; Type="DWord"; Title="Disable Background App Capture"; Friendly="Prevents background video buffer allocation" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"; Name="GlobalUserDisabled"; Val=1; Type="DWord"; Title="Block Background UWP Apps"; Friendly="Stops Store/UWP apps running silently when minimized" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-338389Enabled"; Val=0; Type="DWord"; Title="Disable Windows Tips & Suggestions"; Friendly="Kills lockscreen & shell promotional tips" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SystemPaneSuggestionsEnabled"; Val=0; Type="DWord"; Title="Disable Start Menu Ads"; Friendly="Removes promoted Start suggestions" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SoftLandingEnabled"; Val=0; Type="DWord"; Title="Disable SoftLanding App Prompts"; Friendly="Prevents background consumer app suggestions" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenEnabled"; Val=0; Type="DWord"; Title="Disable Spotlight Lockscreen Sync"; Friendly="Stops background Spotlight wallpaper downloads" },

    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="HideFileExt"; Val=0; Type="DWord"; Title="Show File Extensions"; Friendly="Always display real file extensions in File Explorer" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Policies\Microsoft\Windows\Explorer"; Name="DisableSearchBoxSuggestions"; Val=1; Type="DWord"; Title="Disable Bing Web Search in Start"; Friendly="Keeps Start search instant & local with zero web requests" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"; Name="BingSearchEnabled"; Val=0; Type="DWord"; Title="Disable Bing Search Integration"; Friendly="Prevents Start menu search from querying Bing in background" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32"; Name="(default)"; Val=""; Type="String"; Title="Classic Full Right-Click Menu"; Friendly="Restores instant full context menu without 'Show more options' click" },

    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseSpeed"; Val="0"; Type="String"; Title="Disable Pointer Acceleration"; Friendly="1:1 raw linear cursor movement without Windows Enhance Pointer Precision" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseThreshold1"; Val="0"; Type="String"; Title="Pointer Threshold 1 (Linear)"; Friendly="Removes cursor acceleration knee 1" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseThreshold2"; Val="0"; Type="String"; Title="Pointer Threshold 2 (Linear)"; Friendly="Removes cursor acceleration knee 2" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="TapsEnabled"; Val=1; Type="DWord"; Title="Touchpad Tap-to-Click"; Friendly="Enables crisp single-finger tap-to-click like macOS" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="TwoFingerTapEnabled"; Val=1; Type="DWord"; Title="Touchpad Two-Finger Right-Click"; Friendly="Enables macOS-style two-finger tap for right-click" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="AAPThreshold"; Val=0; Type="DWord"; Title="Zero Touchpad Palm-Delay Lag"; Friendly="Removes post-typing cursor freeze delay for MacBook-like responsiveness" }
)

# --- Engine.ps1 ---
function Test-IsAdministrator {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-Progress {
    param([scriptblock]$Callback, [int]$Percent, [string]$Message)
    if ($Callback) { & $Callback $Percent $Message }
}

function Write-ThinkBookLog {
    param([string]$Level = "INFO", [string]$Message)
    try {
        if (-not (Test-Path $Script:ReportDir)) {
            New-Item -ItemType Directory -Force -Path $Script:ReportDir -ErrorAction SilentlyContinue | Out-Null
        }
        $logPath = Join-Path $Script:ReportDir "thinkbookutil.log"
        $line = "[{0}] [{1}] {2}" -f (Get-Date).ToString("yyyy-MM-dd HH:mm:ss"), $Level, $Message
        Add-Content -Path $logPath -Value $line -Encoding ASCII -ErrorAction SilentlyContinue
    } catch { }
}

function ConvertTo-RegDWord {
    param([Parameter(Mandatory)][object]$Value)
    $i64 = [int64]$Value
    if ($i64 -lt 0) { return [int32]$i64 }
    $u = [uint32]$i64
    return [BitConverter]::ToInt32([BitConverter]::GetBytes($u), 0)
}

function Invoke-PowerCfgSafe {
    param([Parameter(Mandatory)][string[]]$Arguments)
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $lines = @(& powercfg @Arguments 2>&1 | ForEach-Object { "$_" })
        return [PSCustomObject]@{ ExitCode = $LASTEXITCODE; Lines = $lines }
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Get-WakeArmedDevices {
    $res = Invoke-PowerCfgSafe @('/devicequery', 'wake_armed')
    if ($res.ExitCode -ne 0) { return @() }
    $devs = @($res.Lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'NONE' })
    return $devs
}

function Get-HardwareGuard {
    $bios = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\BIOS" -ErrorAction SilentlyContinue
    $cpu  = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0" -ErrorAction SilentlyContinue
    $mfg  = if ($bios) { [string]$bios.SystemManufacturer } else { "" }
    $fam  = if ($bios) { [string]$bios.SystemFamily } else { "" }
    $prod = if ($bios) { [string]$bios.SystemProductName } else { "" }
    $cpuName = if ($cpu) { [string]$cpu.ProcessorNameString } else { "" }

    $isLenovoThinkPad = ($mfg -match 'LENOVO') -and ($fam -match 'ThinkPad')
    $isAmdCpu         = ($cpuName -match 'AMD')
    $isTargetModel    = $isLenovoThinkPad -and ($fam -match 'T14s Gen 1') -and $isAmdCpu

    return [PSCustomObject]@{
        Manufacturer     = $mfg.Trim()
        Family           = $fam.Trim()
        Product          = $prod.Trim()
        Cpu              = $cpuName.Trim()
        IsLenovoThinkPad = $isLenovoThinkPad
        IsAmdCpu         = $isAmdCpu
        IsTargetModel    = $isTargetModel
        Summary          = ("{0} {1} ({2}) | {3}" -f $mfg.Trim(), $fam.Trim(), $prod.Trim(), $cpuName.Trim())
    }
}

function Get-ActiveWifiRegKey {
    $keys = @(Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}" -ErrorAction SilentlyContinue |
        ForEach-Object {
            $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
            if ($p -and $p.DriverDesc -and $p.DriverDesc -notmatch 'Virtual|Direct|Miniport|Bluetooth') {
                [PSCustomObject]@{ Key = $_; Desc = [string]$p.DriverDesc }
            }
        })
    $best = $keys | Where-Object { $_.Desc -match 'AX200|AX210|AX211|AX201' } | Select-Object -First 1
    if (-not $best) { $best = $keys | Where-Object { $_.Desc -match 'Wi-Fi|Wireless|WLAN' } | Select-Object -First 1 }
    if ($best) { return $best.Key }
    return $null
}

function Get-ActiveWifiAdapterName {
    param($WifiRegKey = $null)
    try {
        if (-not $WifiRegKey) { $WifiRegKey = Get-ActiveWifiRegKey }
        if ($WifiRegKey) {
            $wp = Get-ItemProperty $WifiRegKey.PSPath -ErrorAction SilentlyContinue
            if ($wp -and $wp.NetCfgInstanceId) {
                $connPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Network\{4D36E972-E325-11CE-BFC1-08002BE10318}\$($wp.NetCfgInstanceId)\Connection"
                $connName = (Get-ItemProperty $connPath -Name Name -ErrorAction SilentlyContinue).Name
                if (-not [string]::IsNullOrWhiteSpace($connName)) { return [string]$connName }
            }
        }
    } catch { }
    try {
        $cands = @(Get-NetAdapter -ErrorAction Stop |
            Where-Object { ($_.InterfaceDescription -match 'Wi-Fi|Wireless|AX200|AX210|WLAN' -or $_.Name -match 'Wi-Fi|WLAN') -and $_.InterfaceDescription -notmatch 'Virtual|Direct|Bluetooth' })
        $up = @($cands | Where-Object { $_.Status -eq 'Up' }) | Select-Object -First 1
        if ($up) { return $up.Name }
        $any = $cands | Select-Object -First 1
        if ($any) { return $any.Name }
    } catch { }
    return "Wi-Fi"
}

function Get-WifiAdvancedValueMap {
    param([string]$AdapterName, $WifiRegKey = $null)
    $map = @{}
    if (-not $WifiRegKey) { $WifiRegKey = Get-ActiveWifiRegKey }
    $wp = if ($WifiRegKey) { Get-ItemProperty $WifiRegKey.PSPath -ErrorAction SilentlyContinue } else { $null }
    foreach ($w in $Script:WifiAdvancedTargets) {
        if ($wp) {
            if ($wp.PSObject.Properties.Name -contains $w.Keyword) {
                $map[$w.Keyword] = [string]$wp.($w.Keyword)
            }
        } else {
            $prop = Get-NetAdapterAdvancedProperty -Name $AdapterName -RegistryKeyword $w.Keyword -ErrorAction SilentlyContinue
            if ($prop) {
                $map[$w.Keyword] = ($prop.RegistryValue -join ',')
            }
        }
    }
    return $map
}

function Get-ScheduledTaskStateMap {
    $map = @{}
    $comOk = $false
    try {
        $ss = New-Object -ComObject Schedule.Service
        $ss.Connect()
        $comOk = $true
        foreach ($t in $Script:TelemetryTasks) {
            try {
                $folder = $ss.GetFolder($t.Path.TrimEnd('\'))
                $tk = $folder.GetTask($t.Name)
                $stateStr = switch ([int]$tk.State) {
                    1 { "Disabled" }
                    2 { "Queued" }
                    3 { "Ready" }
                    4 { "Running" }
                    default { "Unknown" }
                }
                $map["$($t.Path)$($t.Name)"] = $stateStr
            } catch { }
        }
    } catch { }
    if (-not $comOk) {
        foreach ($t in $Script:TelemetryTasks) {
            $st = Get-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue
            if ($st) { $map["$($t.Path)$($t.Name)"] = $st.State.ToString() }
        }
    }
    return $map
}

function Test-SelfHealingService {
    param([string]$Name)
    foreach ($pat in $Script:SelfHealingServices) { if ($Name -like $pat) { return $true } }
    return $false
}

function Test-ServiceOptimal {
    param([Parameter(Mandatory)]$Service)
    $startVal = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($Service.Name)" -Name Start -ErrorAction SilentlyContinue).Start
    if (Test-SelfHealingService $Service.Name) {
        return (($startVal -in @(3, 4)) -or $Service.Status -ne 'Running')
    }
    # Startup type is what matters (a user may legitimately be running e.g. Parsec right now).
    return ($startVal -in @(3, 4))
}

function Get-PowerSchemeDcMap {
    param([string]$SchemeGuid)
    $map = @{}
    $res = Invoke-PowerCfgSafe @('/qh', $SchemeGuid)
    if ($res.ExitCode -ne 0) { return $map }
    $curGuid = $null
    foreach ($line in $res.Lines) {
        if ($line -match 'Power Setting GUID:\s*([0-9a-fA-F-]{36})') {
            $curGuid = $Matches[1].ToLowerInvariant()
        } elseif ($curGuid -and $line -match 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)') {
            $map[$curGuid] = [Convert]::ToInt64($Matches[1], 16)
        }
    }
    return $map
}

function Get-SleepStats {
    $out = [ordered]@{ DripsPct = $null; DrainPct = $null; Minutes = $null; HealthPct = $null }
    try {
        $since = (Get-Date).AddDays(-3)
        $evts = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 507; StartTime = $since } -ErrorAction SilentlyContinue |
            Select-Object -First 10
        foreach ($ev in $evts) {
            $xml = [xml]$ev.ToXml()
            $d = @{}
            foreach ($x in $xml.Event.EventData.Data) { $d[$x.Name] = $x.'#text' }
            if ($d['SleepEntered'] -eq 'true' -and [double]$d['SleepDurationInUs'] -gt 60000000) {
                $durUs = [double]$d['SleepDurationInUs']
                $hwUs  = [double]$d['SleepHwDripsResidencyInUs']
                $out.DripsPct = [math]::Round(100.0 * $hwUs / $durUs, 1)
                $out.Minutes  = [math]::Round($durUs / 60000000.0, 0)
                $startCap = [double]$d['SleepEnergyCapacityAtStart']
                $endCap   = [double]$d['SleepEnergyCapacityAtEnd']
                $fullCap  = [double]$d['SleepFullEnergyCapacityAtEnd']
                if ($fullCap -gt 0 -and $startCap -ge $endCap) {
                    $out.DrainPct = [math]::Round(100.0 * ($startCap - $endCap) / $fullCap, 1)
                }
                if ([int]$d['FullChargeCapacityRatio'] -gt 0) { $out.HealthPct = [int]$d['FullChargeCapacityRatio'] }
                break
            }
        }
    } catch { }
    return [PSCustomObject]$out
}

function Get-LiveTelemetry {
    param([switch]$SkipSleep, [switch]$SkipTopProcess)
    $res = [ordered]@{
        PowerOnline        = $null
        DischargeWatts     = 0.0
        RemainingWh        = 0.0
        FullWh             = 0.0
        EstHours           = 0.0
        BatteryHealthPct   = $null
        BrightnessPct      = $null
        CpuLoadPct         = 0
        TopProcess         = "n/a"
        LastSleepDripsPct  = $null
        LastSleepDrainPct  = $null
        LastSleepMinutes   = $null
    }

    try {
        $bat = Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1
        if ($bat) {
            $res.PowerOnline    = [bool]$bat.PowerOnline
            $res.DischargeWatts = [math]::Round([double]$bat.DischargeRate / 1000.0, 2)
            $res.RemainingWh    = [math]::Round([double]$bat.RemainingCapacity / 1000.0, 2)
        }
        $bf = Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($bf -and $bf.FullChargedCapacity -gt 0) {
            $res.FullWh = [math]::Round([double]$bf.FullChargedCapacity / 1000.0, 2)
        }
        if (-not $res.PowerOnline -and $res.DischargeWatts -gt 0.1 -and $res.RemainingWh -gt 0) {
            $res.EstHours = [math]::Round($res.RemainingWh / $res.DischargeWatts, 1)
        }
        $bs = Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($bs -and $bs.DesignedCapacity -gt 0 -and $res.FullWh -gt 0) {
            $res.BatteryHealthPct = [math]::Round(100.0 * $res.FullWh / ($bs.DesignedCapacity / 1000.0), 0)
        }
    } catch { }

    try {
        $br = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBrightness -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($br) { $res.BrightnessPct = [int]$br.CurrentBrightness }
    } catch { }

    try {
        $cpu = (Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Measure-Object -Property LoadPercentage -Average).Average
        if ($null -ne $cpu) { $res.CpuLoadPct = [int][math]::Round($cpu, 0) }
    } catch { }

    if (-not $SkipTopProcess) {
        try {
            $top = Get-Process -ErrorAction SilentlyContinue |
                Where-Object { $_.ProcessName -notin @("Idle", "System", "powershell", "pwsh") } |
                Sort-Object CPU -Descending |
                Select-Object -First 1
            if ($top) { $res.TopProcess = $top.ProcessName }
        } catch { }
    }

    if (-not $SkipSleep) {
        $s = Get-SleepStats
        $res.LastSleepDripsPct = $s.DripsPct
        $res.LastSleepDrainPct = $s.DrainPct
        $res.LastSleepMinutes  = $s.Minutes
        if ($null -eq $res.BatteryHealthPct -and $null -ne $s.HealthPct) { $res.BatteryHealthPct = $s.HealthPct }
    }

    return [PSCustomObject]$res
}

function Get-RegistryPropertyValue {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path $Path)) { return @{ Exists = $false; Value = $null } }
    if ($Name -eq "(default)") {
        $k = Get-Item -Path $Path -ErrorAction SilentlyContinue
        if ($k) {
            $v = $k.GetValue("", $null)
            if ($null -ne $v) { return @{ Exists = $true; Value = [string]$v } }
        }
        return @{ Exists = $false; Value = $null }
    }
    $obj = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
    if ($obj -and ($obj.PSObject.Properties.Name -contains $Name)) {
        return @{ Exists = $true; Value = $obj.$Name }
    }
    return @{ Exists = $false; Value = $null }
}

function Get-LenovoBiosAudit {
    param([pscustomobject]$Hardware)
    $items = @()
    if ($Hardware -and -not $Hardware.IsLenovoThinkPad) {
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = "ThinkPad BIOS Power"
            Title           = "ThinkPad WMI BIOS Interface"
            FriendlySummary = "Skipped on non-ThinkPad hardware ($($Hardware.Manufacturer) $($Hardware.Family))"
            TechnicalDetail = "root\wmi:Lenovo_BiosSetting"
            Expected        = "ThinkPad only"
            Actual          = $Hardware.Summary
            Status          = "Info"
            BiosKey         = $null
            AuditOnly       = $true
        }
        return $items
    }

    try {
        $all = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_BiosSetting -ErrorAction Stop
        $parsed = @{}
        foreach ($row in $all) {
            $cs = [string]$row.CurrentSetting
            if ($cs -match '^([^,]+),(.+)$') {
                $k = $Matches[1].Trim()
                $v = ($Matches[2] -split ';')[0].Trim()
                $parsed[$k] = $v
            }
        }

        foreach ($spec in @(
            @{ Key = "AlwaysOnUSB"; Title = "BIOS: Always-On USB"; Friendly = "Stops ThinkPad USB ports drawing battery power when asleep/off (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "ChargeInBatteryMode"; Title = "BIOS: Charge In Battery Mode"; Friendly = "Stops USB charging from the battery while on battery (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "WakeOnLAN"; Title = "BIOS: Wake on LAN"; Friendly = "Disables firmware Ethernet/LAN wake triggers (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "SleepState"; Title = "BIOS: Sleep State Mode"; Friendly = "Verifies Windows Modern Standby (S0ix) firmware alignment"; Target = "Windows"; AuditOnly = $true }
        )) {
            if (-not $parsed.ContainsKey($spec.Key)) { continue }
            $foundKey = $spec.Key
            $actual = $parsed[$foundKey]
            $isOk = if ($spec.AuditOnly) { $actual -match '^Windows' } else { $actual -match '^Disable' }
            $items += [PSCustomObject]@{
                Tab             = "ThinkPad & Polish"
                Group           = "ThinkPad BIOS Power"
                Title           = $spec.Title
                FriendlySummary = $spec.Friendly
                TechnicalDetail = "Lenovo_BiosSetting::$foundKey"
                Expected        = $spec.Target
                Actual          = $actual
                Status          = $(if ($spec.AuditOnly -and -not $isOk) { "Info" } elseif ($isOk) { "Optimal" } else { "Drifted" })
                BiosKey         = $foundKey
                AuditOnly       = $spec.AuditOnly
            }
        }
    } catch {
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = "ThinkPad BIOS Power"
            Title           = "ThinkPad WMI BIOS Interface"
            FriendlySummary = "Run ThinkBookUtil as Administrator to read/audit ThinkPad BIOS power flags"
            TechnicalDetail = "root\wmi:Lenovo_BiosSetting"
            Expected        = "Accessible (Admin)"
            Actual          = "Requires Admin"
            Status          = "Info"
            BiosKey         = $null
            AuditOnly       = $true
        }
    }
    return $items
}

function Get-SystemAudit {
    $hw       = Get-HardwareGuard
    $balMap   = Get-PowerSchemeDcMap -SchemeGuid $Script:BalancedScheme
    $minMap   = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap  = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    $taskMap  = Get-ScheduledTaskStateMap
    $items    = @()

    # 1. Power & Sleep Settings
    foreach ($p in $Script:PowerSettingsCatalog) {
        if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) { continue }
        if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) { continue }
        $map = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $g = $p.Guid.ToLowerInvariant()
        $actual = if ($map.ContainsKey($g)) { $map[$g] } else { $null }
        $ok = ($null -ne $actual -and $actual -eq $p.Target)
        $u = if ($p.Unit) { " $($p.Unit)" } else { "" }
        $items += [PSCustomObject]@{
            Tab             = $p.Tab
            Group           = $p.Group
            Title           = $p.Title
            FriendlySummary = $p.Friendly
            TechnicalDetail = "$($p.Scheme) / $($p.Key) ($g)"
            Expected        = "$($p.Target)$u"
            Actual          = $(if ($null -ne $actual) { "$actual$u" } else { "Unknown" })
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 2. Intel AX200 Radio Properties
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wifiMap.ContainsKey($w.Keyword)) { continue }
        $actual = $wifiMap[$w.Keyword]
        $ok = ($actual -eq $w.Target)
        $items += [PSCustomObject]@{
            Tab             = "Sleep & Radio"
            Group           = "Wi-Fi Radio Power Save ($wifiName)"
            Title           = $w.Title
            FriendlySummary = $w.Friendly
            TechnicalDetail = "$wifiName::$($w.Keyword)"
            Expected        = $w.Target
            Actual          = $actual
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 3. Wake-armed devices
    $wakeDevs = @(Get-WakeArmedDevices)
    $wakeOk = ($wakeDevs.Count -eq 0)
    $items += [PSCustomObject]@{
        Tab             = "Sleep & Radio"
        Group           = "Wake Hygiene"
        Title           = "Zero Wake-Armed Peripherals"
        FriendlySummary = "Ensures no USB/network device can silently wake the laptop in your bag"
        TechnicalDetail = "powercfg /devicequery wake_armed"
        Expected        = "NONE"
        Actual          = $(if ($wakeOk) { "NONE" } else { $wakeDevs -join '; ' })
        Status          = $(if ($wakeOk) { "Optimal" } else { "Drifted" })
    }

    # 4. Services
    foreach ($ts in $Script:TargetServices) {
        $found = Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue
        if (-not $found) { continue }
        $allOk = $true
        $states = @()
        foreach ($svc in $found) {
            if ($Script:ProtectedLenovoServices -contains $svc.Name) { continue }
            $startVal = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($svc.Name)" -Name Start -ErrorAction SilentlyContinue).Start
            if (-not (Test-ServiceOptimal $svc)) { $allOk = $false }
            $states += "$($svc.Name):Start=$startVal/$($svc.Status)"
        }
        $items += [PSCustomObject]@{
            Tab             = "Debloat & Privacy"
            Group           = "Background Services"
            Title           = $ts.Title
            FriendlySummary = $ts.Friendly
            TechnicalDetail = "Service($($ts.Pattern))"
            Expected        = $(if (Test-SelfHealingService $ts.Pattern) { "Not running (self-managing updater)" } else { "Manual (Start=3) & Stopped" })
            Actual          = ($states -join "; ")
            Status          = $(if ($allOk) { "Optimal" } else { "Drifted" })
        }
    }

    # 5. Telemetry Scheduled Tasks
    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $taskMap.ContainsKey($tk)) { continue }
        $tState = $taskMap[$tk]
        $ok = ($tState -eq 'Disabled')
        $items += [PSCustomObject]@{
            Tab             = "Debloat & Privacy"
            Group           = "Telemetry Tasks"
            Title           = $t.Title
            FriendlySummary = $t.Friendly
            TechnicalDetail = $tk
            Expected        = "Disabled"
            Actual          = $tState
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 6. HKLM Startup bloat
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    $items += [PSCustomObject]@{
        Tab             = "Debloat & Privacy"
        Group           = "Startup Bloat"
        Title           = "Logitech Download Assistant Removed"
        FriendlySummary = "Prevents background Logitech fetcher DLL from spawning at login"
        TechnicalDetail = "HKLM\...\Run\Logitech Download Assistant"
        Expected        = "Absent"
        Actual          = $(if ($logi.Exists) { "Present" } else { "Absent" })
        Status          = $(if (-not $logi.Exists) { "Optimal" } else { "Drifted" })
    }

    # 7. HKLM Browser & Windows Policies
    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
        $ok = ($rv.Exists -and "$($rv.Value)" -eq "$($pol.Val)")
        $items += [PSCustomObject]@{
            Tab             = $pol.Tab
            Group           = $pol.Group
            Title           = $pol.Title
            FriendlySummary = $pol.Friendly
            TechnicalDetail = "$($pol.Path)\$($pol.Name)"
            Expected        = "$($pol.Val)"
            Actual          = $(if ($rv.Exists) { "$($rv.Value)" } else { "Unset" })
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 8. HKCU Polish Tweaks
    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
        if ($tk.Name -in @("TapsEnabled", "TwoFingerTapEnabled")) {
            $ok = ($rv.Exists -and ([string]$rv.Value -in @("1", "4294967295", "-1")))
        } else {
            $ok = ($rv.Exists -and ("$($rv.Value)" -eq "$($tk.Val)"))
        }
        $isEmptyExp = ($tk.Val -is [string] -and $tk.Val -eq "")
        $isEmptyAct = ($rv.Value -is [string] -and $rv.Value -eq "")
        $dispExp = if ($isEmptyExp) { '"" (Enabled)' } else { "$($tk.Val)" }
        $dispAct = if (-not $rv.Exists) { "Unset" } elseif ($isEmptyAct) { '"" (Enabled)' } else { "$($rv.Value)" }
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = $tk.Group
            Title           = $tk.Title
            FriendlySummary = $tk.Friendly
            TechnicalDetail = "$($tk.Path)\$($tk.Name)"
            Expected        = $dispExp
            Actual          = $dispAct
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 9. ThinkPad BIOS Audit
    $items += Get-LenovoBiosAudit -Hardware $hw

    $checked = @($items | Where-Object { $_.Status -ne "Info" })
    $optimal = @($checked | Where-Object { $_.Status -eq "Optimal" }).Count
    $drifted = @($checked | Where-Object { $_.Status -eq "Drifted" }).Count
    $total   = $checked.Count
    $pct     = if ($total -gt 0) { [int][math]::Round(100.0 * $optimal / $total, 0) } else { 100 }

    return [PSCustomObject]@{
        Items        = $items
        OptimalCount = $optimal
        DriftedCount = $drifted
        TotalChecked = $total
        ScorePct     = $pct
        Hardware     = $hw
    }
}

function Save-MergedBackups {
    param([switch]$DryRun)
    if ($DryRun) { return }
    New-Item -ItemType Directory -Force -Path $Script:BackupDir | Out-Null
    New-Item -ItemType Directory -Force -Path $Script:ReportDir | Out-Null

    # Informational snapshot only; Revert restores verified Stock values from Config.ps1
    $powBackup = Join-Path $Script:BackupDir "pre-thinkbookutil-snapshot.pow"
    if (-not (Test-Path $powBackup)) {
        [void](Invoke-PowerCfgSafe @('/export', "$powBackup", $Script:BalancedScheme))
    }

    # Merge Services backup
    $svcPath = Join-Path $Script:BackupDir "before-services.json"
    $svcSnap = @(); $seenSvc = @{}
    if (Test-Path $svcPath) {
        try {
            foreach ($x in @(Get-Content $svcPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Name) { $svcSnap += $x; $seenSvc[$x.Name] = $true }
            }
        } catch { }
    }
    foreach ($ts in $Script:TargetServices) {
        Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue | ForEach-Object {
            if (-not ($Script:ProtectedLenovoServices -contains $_.Name) -and -not $seenSvc.ContainsKey($_.Name)) {
                $st = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($_.Name)" -Name Start -ErrorAction SilentlyContinue).Start
                $svcSnap += [PSCustomObject]@{ Name = $_.Name; Status = $_.Status.ToString(); Start = $st }
                $seenSvc[$_.Name] = $true
            }
        }
    }
    ConvertTo-Json -InputObject @($svcSnap) -Depth 3 | Out-File -FilePath $svcPath -Encoding UTF8

    # Merge Tasks backup
    $taskPath = Join-Path $Script:BackupDir "before-tasks.json"
    $taskSnap = @(); $seenTask = @{}
    if (Test-Path $taskPath) {
        try {
            foreach ($x in @(Get-Content $taskPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Name) { $taskSnap += $x; $seenTask["$($x.Path)$($x.Name)"] = $true }
            }
        } catch { }
    }
    $taskStateMap = Get-ScheduledTaskStateMap
    foreach ($t in $Script:TelemetryTasks) {
        $key = "$($t.Path)$($t.Name)"
        if (-not $seenTask.ContainsKey($key) -and $taskStateMap.ContainsKey($key)) {
            $taskSnap += [PSCustomObject]@{ Path = $t.Path; Name = $t.Name; State = $taskStateMap[$key] }
            $seenTask[$key] = $true
        }
    }
    ConvertTo-Json -InputObject @($taskSnap) -Depth 3 | Out-File -FilePath $taskPath -Encoding UTF8

    # Merge Wi-Fi backup
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap  = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    $wifiPath = Join-Path $Script:BackupDir "before-wifi.json"
    $wVals = [ordered]@{}
    if (Test-Path $wifiPath) {
        try {
            $lw = Get-Content $wifiPath -Raw | ConvertFrom-Json
            if ($lw.Values) { foreach ($p in $lw.Values.PSObject.Properties) { $wVals[$p.Name] = $p.Value } }
        } catch { }
    }
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wVals.Contains($w.Keyword) -and $wifiMap.ContainsKey($w.Keyword)) {
            $wVals[$w.Keyword] = $wifiMap[$w.Keyword]
        }
    }
    $kp = if ($wifiKey) { $wifiKey.PSPath } else { "" }
    [ordered]@{ AdapterName = $wifiName; KeyPath = $kp; Values = $wVals } | ConvertTo-Json -Depth 3 | Out-File -FilePath $wifiPath -Encoding UTF8

    # Merge HKCU backup (never overwrite previously saved pre-optimization values)
    $hkcuPath = Join-Path $Script:BackupDir "hkcu-backup.json"
    $hkcuSnap = @(); $seenHkcu = @{}
    if (Test-Path $hkcuPath) {
        try {
            foreach ($x in @(Get-Content $hkcuPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Path -and $x.Name) { $hkcuSnap += $x; $seenHkcu["$($x.Path)|$($x.Name)"] = $true }
            }
        } catch { }
    }
    foreach ($tk in $Script:HkcuTweaks) {
        $k = "$($tk.Path)|$($tk.Name)"
        if (-not $seenHkcu.ContainsKey($k)) {
            $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
            $hkcuSnap += [PSCustomObject]@{ Path = $tk.Path; Name = $tk.Name; Exists = $rv.Exists; Value = $rv.Value }
            $seenHkcu[$k] = $true
        }
    }
    ConvertTo-Json -InputObject @($hkcuSnap) -Depth 3 | Out-File -FilePath $hkcuPath -Encoding UTF8

    # HKLM Run backup
    $runBackup = Join-Path $Script:BackupDir "before-hklm-run.json"
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    if ($logi.Exists -and -not (Test-Path $runBackup)) {
        [PSCustomObject]@{ Path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"; Name = "Logitech Download Assistant"; Value = $logi.Value } |
            ConvertTo-Json -Depth 3 | Out-File -FilePath $runBackup -Encoding UTF8
    }

    # Wake-armed devices backup
    $wakeBackup = Join-Path $Script:BackupDir "before-wake.json"
    if (-not (Test-Path $wakeBackup)) {
        $wakeDevs = @(Get-WakeArmedDevices)
        if ($wakeDevs.Count -gt 0) {
            ConvertTo-Json -InputObject @($wakeDevs) -Depth 2 | Out-File -FilePath $wakeBackup -Encoding UTF8
        }
    }
}

function Invoke-OmakaseApply {
    param(
        [switch]$DryRun,
        [switch]$IncludeBiosChanges,
        [switch]$AllowUnsupportedHardware,
        [scriptblock]$ProgressCallback
    )

    if (-not $DryRun -and -not (Test-IsAdministrator)) {
        throw "Administrator privileges are required to apply all Omakase tweaks."
    }

    $hw       = Get-HardwareGuard
    if (-not $DryRun -and -not $hw.IsTargetModel -and -not $AllowUnsupportedHardware) {
        throw "Unsupported hardware ($($hw.Summary)). ThinkBookUtil is tuned for the ThinkPad T14s Gen 1 AMD. Re-run with explicit confirmation to override."
    }
    $applied  = 0
    $skipped  = 0
    $warnings = @()

    Write-ThinkBookLog "INFO" ("Starting Omakase Apply (DryRun={0}, IncludeBios={1}) on {2}" -f $DryRun, $IncludeBiosChanges, $hw.Summary)

    Invoke-Progress $ProgressCallback 5 "Saving safety backups & creating restore point..."
    Save-MergedBackups -DryRun:$DryRun
    $rpMarker = Join-Path $Script:BackupDir "restore-point-created.flag"
    if (-not $DryRun -and -not (Test-Path $rpMarker)) {
        try {
            Checkpoint-Computer -Description "ThinkBookUtil Pre-Omakase" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
            "Created $(Get-Date -Format o)" | Out-File -FilePath $rpMarker -Encoding ASCII -ErrorAction SilentlyContinue
            Write-ThinkBookLog "INFO" "Created System Restore Point: ThinkBookUtil Pre-Omakase"
        } catch {
            Write-ThinkBookLog "INFO" "System Restore Point skipped: $($_.Exception.Message)"
        }
    }

    Invoke-Progress $ProgressCallback 20 "Applying MacBook power, sleep & coalescing curve..."
    $balMap = Get-PowerSchemeDcMap -SchemeGuid $Script:BalancedScheme
    $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    $changedPower = $false
    foreach ($p in $Script:PowerSettingsCatalog) {
        if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) {
            $skipped++
            continue
        }
        if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) {
            $skipped++
            continue
        }
        $map    = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
        $g      = $p.Guid.ToLowerInvariant()
        if ($map.ContainsKey($g) -and $map[$g] -eq $p.Target) {
            $skipped++
            continue
        }
        if (-not $DryRun) {
            $pRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Target)")
            if ($pRes.ExitCode -eq 0) {
                $applied++; $changedPower = $true
                Write-ThinkBookLog "APPLY" "Power $($p.Scheme)::$($p.Key) -> $($p.Target)"
            } else {
                $msg = ($pRes.Lines -join ' ').Trim()
                $warnings += "Power $($p.Key): $msg"
                Write-ThinkBookLog "WARN" "Power $($p.Key) failed: $msg"
            }
        } else {
            $applied++
        }
    }
    if (-not $DryRun -and $changedPower) {
        [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme))
    }

    Invoke-Progress $ProgressCallback 40 "Setting bloat & telemetry services to on-demand..."
    foreach ($ts in $Script:TargetServices) {
        Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue | ForEach-Object {
            if ($Script:ProtectedLenovoServices -contains $_.Name) {
                $warnings += "Protected service skipped: $($_.Name)"
                return
            }
            if (Test-ServiceOptimal $_) {
                $skipped++
                return
            }
            if (-not $DryRun) {
                try {
                    if ($_.Status -eq 'Running') { Stop-Service -Name $_.Name -Force -ErrorAction Stop }
                    Set-Service -Name $_.Name -StartupType Manual -ErrorAction Stop
                    $applied++
                    Write-ThinkBookLog "APPLY" "Service $($_.Name) -> Manual & Stopped"
                } catch {
                    $warnings += "Service $($_.Name): $($_.Exception.Message)"
                    Write-ThinkBookLog "WARN" "Service $($_.Name) failed: $($_.Exception.Message)"
                }
            } else {
                $applied++
            }
        }
    }
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    if ($logi.Exists) {
        if (-not $DryRun) {
            try {
                Remove-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant" -ErrorAction Stop
                $applied++
                Write-ThinkBookLog "APPLY" "Removed Logitech Download Assistant startup entry"
            } catch {
                $warnings += "Startup Logitech Download Assistant: $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    } else {
        $skipped++
    }

    Invoke-Progress $ProgressCallback 55 "Disabling background telemetry scheduled tasks..."
    $applyTaskMap = Get-ScheduledTaskStateMap
    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $applyTaskMap.ContainsKey($tk)) { continue }
        if ($applyTaskMap[$tk] -eq 'Disabled') { $skipped++; continue }
        if (-not $DryRun) {
            try {
                Disable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null
                $applied++
                Write-ThinkBookLog "APPLY" "Disabled task $($t.Name)"
            } catch {
                $warnings += "Task $($t.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }

    Invoke-Progress $ProgressCallback 70 "Tuning Wi-Fi radio power save & wake hygiene (idempotent)..."
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $applyWifiMap = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $applyWifiMap.ContainsKey($w.Keyword)) { continue }
        $cur = $applyWifiMap[$w.Keyword]
        if ($cur -eq $w.Target) {
            $skipped++
            continue
        }
        if (-not $DryRun) {
            try {
                Set-NetAdapterAdvancedProperty -Name $wifiName -RegistryKeyword $w.Keyword -RegistryValue $w.Target -ErrorAction Stop | Out-Null
                $applied++
                Write-ThinkBookLog "APPLY" "Wi-Fi $wifiName::$($w.Keyword) -> $($w.Target)"
            } catch {
                if ($wifiKey) {
                    try {
                        Set-ItemProperty -Path $wifiKey.PSPath -Name $w.Keyword -Value $w.Target -Force -ErrorAction Stop
                        $applied++
                    } catch {
                        $warnings += "Wi-Fi $($w.Keyword): $($_.Exception.Message)"
                    }
                } else {
                    $warnings += "Wi-Fi $($w.Keyword): $($_.Exception.Message)"
                }
            }
        } else {
            $applied++
        }
    }

    $wakeDevs = @(Get-WakeArmedDevices | Where-Object { $_ -notmatch 'ACPI|Lid|Power Button|Sleep Button' })
    if ($wakeDevs.Count -eq 0) {
        $skipped++
    } else {
        foreach ($dev in $wakeDevs) {
            if (-not $DryRun) {
                $wRes = Invoke-PowerCfgSafe @('/devicedisablewake', $dev)
                if ($wRes.ExitCode -eq 0) {
                    $applied++
                    Write-ThinkBookLog "APPLY" "Disabled wake-armed device: $dev"
                } else {
                    $msg = ($wRes.Lines -join ' ').Trim()
                    $warnings += "Wake $dev`: $msg"
                    Write-ThinkBookLog "WARN" "Disable wake failed ($dev): $msg"
                }
            } else {
                $applied++
            }
        }
    }

    Invoke-Progress $ProgressCallback 82 "Applying browser, delivery optimization & desktop polish..."
    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
        if ($rv.Exists -and ("$($rv.Value)" -eq "$($pol.Val)")) { $skipped++; continue }
        if (-not $DryRun) {
            try {
                if (-not (Test-Path $pol.Path)) { New-Item -Path $pol.Path -Force | Out-Null }
                Set-ItemProperty -Path $pol.Path -Name $pol.Name -Value $pol.Val -Type DWord -Force -ErrorAction Stop
                $applied++
                Write-ThinkBookLog "APPLY" "Policy $($pol.Path)\$($pol.Name) -> $($pol.Val)"
            } catch {
                $warnings += "Policy $($pol.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }
    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
        if ($tk.Name -in @("TapsEnabled", "TwoFingerTapEnabled")) {
            if ($rv.Exists -and ([string]$rv.Value -in @("1", "4294967295", "-1"))) { $skipped++; continue }
        } else {
            if ($rv.Exists -and ("$($rv.Value)" -eq "$($tk.Val)")) { $skipped++; continue }
        }
        if (-not $DryRun) {
            try {
                if (-not (Test-Path $tk.Path)) { New-Item -Path $tk.Path -Force | Out-Null }
                if ($tk.Name -eq "(default)") {
                    Set-ItemProperty -Path $tk.Path -Name "(default)" -Value $tk.Val -Force -ErrorAction Stop
                } else {
                    $tp = if ($tk.Type -eq "String") { "String" } else { "DWord" }
                    Set-ItemProperty -Path $tk.Path -Name $tk.Name -Value $tk.Val -Type $tp -Force -ErrorAction Stop
                }
                $applied++
                Write-ThinkBookLog "APPLY" "HKCU $($tk.Path)\$($tk.Name) -> $($tk.Val)"
            } catch {
                $warnings += "HKCU $($tk.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }

    Invoke-Progress $ProgressCallback 92 "Checking ThinkPad WMI BIOS power settings..."
    if ($IncludeBiosChanges -and $hw.IsLenovoThinkPad) {
        $biosAudit = Get-LenovoBiosAudit -Hardware $hw
        $biosChanges = @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.Status -eq "Drifted" -and $_.BiosKey })
        if ($biosChanges.Count -gt 0 -and -not $DryRun) {
            $biosBackupPath = Join-Path $Script:BackupDir "before-bios.json"
            if (-not (Test-Path $biosBackupPath)) {
                ConvertTo-Json -InputObject @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.BiosKey } | Select-Object BiosKey, Actual) -Depth 3 |
                    Out-File -FilePath $biosBackupPath -Encoding UTF8
            }
            try {
                $setter = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SetBiosSetting -ErrorAction Stop
                $saver  = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SaveBiosSettings -ErrorAction Stop
                $anySaved = $false
                foreach ($bc in $biosChanges) {
                    $r = Invoke-CimMethod -InputObject $setter -MethodName SetBiosSetting -Arguments @{ parameter = "$($bc.BiosKey),$($bc.Expected)" } -ErrorAction Stop
                    if ($r.return -eq "Success") {
                        $anySaved = $true; $applied++
                        Write-ThinkBookLog "APPLY" "BIOS $($bc.BiosKey) -> $($bc.Expected)"
                    } else {
                        $warnings += "BIOS $($bc.BiosKey): $($r.return)"
                        Write-ThinkBookLog "WARN" "BIOS $($bc.BiosKey) returned: $($r.return)"
                    }
                }
                if ($anySaved) {
                    $sr = Invoke-CimMethod -InputObject $saver -MethodName SaveBiosSettings -Arguments @{ parameter = "" } -ErrorAction Stop
                    if ($sr.return -and $sr.return -ne "Success") {
                        $warnings += "SaveBiosSettings: $($sr.return)"
                    }
                }
            } catch {
                $warnings += "BIOS WMI: $($_.Exception.Message)"
                Write-ThinkBookLog "WARN" "BIOS WMI error: $($_.Exception.Message)"
            }
        }
    } else {
        Write-ThinkBookLog "INFO" "BIOS writes skipped (opt-in not requested or non-ThinkPad)"
    }

    Invoke-Progress $ProgressCallback 100 "Omakase optimization complete!"
    return [PSCustomObject]@{
        Applied  = $applied
        Skipped  = $skipped
        Warnings = $warnings
        LogPath  = (Join-Path $Script:ReportDir "thinkbookutil.log")
    }
}

function Invoke-OmakaseRevert {
    param([switch]$DryRun, [scriptblock]$ProgressCallback)

    if (-not $DryRun -and -not (Test-IsAdministrator)) {
        throw "Administrator privileges are required to revert system optimizations."
    }

    $restored = 0
    $warnings = @()
    Write-ThinkBookLog "INFO" "Starting Omakase Revert (DryRun=$DryRun)"

    Invoke-Progress $ProgressCallback 15 "Restoring verified Windows stock power plan values..."
    $hw = Get-HardwareGuard
    $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    if (-not $DryRun) {
        foreach ($p in $Script:PowerSettingsCatalog) {
            if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) { continue }
            if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) { continue }
            $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
            $rRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Stock)")
            if ($rRes.ExitCode -eq 0) {
                $restored++
            } else {
                $msg = ($rRes.Lines -join ' ').Trim()
                $warnings += "Power revert $($p.Key): $msg"
                Write-ThinkBookLog "WARN" "Power revert $($p.Key) failed: $msg"
            }
        }
        [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme))
    } else {
        $restored++
    }

    Invoke-Progress $ProgressCallback 35 "Restoring services & scheduled tasks..."
    $svcPath = Join-Path $Script:BackupDir "before-services.json"
    if (-not (Test-Path $svcPath)) {
        $warnings += "Backup file missing (skipped service restore): before-services.json"
    } elseif (-not $DryRun) {
        foreach ($s in @(Get-Content $svcPath -Raw | ConvertFrom-Json)) {
            if (-not $s -or -not $s.Name -or ($Script:ProtectedLenovoServices -contains $s.Name)) { continue }
            try {
                $rp = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)"
                if (Test-Path $rp -and $null -ne $s.Start) { Set-ItemProperty -Path $rp -Name Start -Value $s.Start -Force -ErrorAction Stop }
                if ($s.Status -eq "Running") { Start-Service -Name $s.Name -ErrorAction SilentlyContinue }
                $restored++
            } catch {
                $warnings += "Service $($s.Name): $($_.Exception.Message)"
            }
        }
    }
    $taskPath = Join-Path $Script:BackupDir "before-tasks.json"
    if (-not (Test-Path $taskPath)) {
        $warnings += "Backup file missing (skipped task restore): before-tasks.json"
    } elseif (-not $DryRun) {
        foreach ($t in @(Get-Content $taskPath -Raw | ConvertFrom-Json)) {
            if ($t.State -ne "Disabled") {
                try {
                    Enable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null
                    $restored++
                } catch {
                    $warnings += "Task $($t.Name): $($_.Exception.Message)"
                }
            }
        }
    }

    Invoke-Progress $ProgressCallback 55 "Restoring Wi-Fi & startup entries..."
    $wifiPath = Join-Path $Script:BackupDir "before-wifi.json"
    if (-not (Test-Path $wifiPath)) {
        $warnings += "Backup file missing (skipped Wi-Fi restore): before-wifi.json"
    } elseif (-not $DryRun) {
        try {
            $w = Get-Content $wifiPath -Raw | ConvertFrom-Json
            $adapterName = if ($w.AdapterName) { $w.AdapterName } else { Get-ActiveWifiAdapterName }
            if ($w.Values) {
                foreach ($prop in $w.Values.PSObject.Properties) {
                    try {
                        Set-NetAdapterAdvancedProperty -Name $adapterName -RegistryKeyword $prop.Name -RegistryValue ([string]$prop.Value) -ErrorAction Stop | Out-Null
                        $restored++
                    } catch {
                        if ($w.KeyPath -and (Test-Path $w.KeyPath)) {
                            Set-ItemProperty -Path $w.KeyPath -Name $prop.Name -Value $prop.Value -Force -ErrorAction SilentlyContinue
                            $restored++
                        }
                    }
                }
            }
        } catch {
            $warnings += "Wi-Fi revert: $($_.Exception.Message)"
        }
    }
    $runBackup = Join-Path $Script:BackupDir "before-hklm-run.json"
    if ((Test-Path $runBackup) -and -not $DryRun) {
        try {
            $r = Get-Content $runBackup -Raw | ConvertFrom-Json
            Set-ItemProperty -Path $r.Path -Name $r.Name -Value $r.Value -Force -ErrorAction Stop
            $restored++
        } catch {
            $warnings += "Startup revert: $($_.Exception.Message)"
        }
    }
    $wakeBackup = Join-Path $Script:BackupDir "before-wake.json"
    if ((Test-Path $wakeBackup) -and -not $DryRun) {
        try {
            foreach ($dev in @(Get-Content $wakeBackup -Raw | ConvertFrom-Json)) {
                if (-not [string]::IsNullOrWhiteSpace($dev)) {
                    $wRes = Invoke-PowerCfgSafe @('/deviceenablewake', "$dev")
                    if ($wRes.ExitCode -eq 0) { $restored++ }
                }
            }
        } catch {
            $warnings += "Wake revert: $($_.Exception.Message)"
        }
    }

    Invoke-Progress $ProgressCallback 75 "Restoring UI, browser & desktop defaults..."
    foreach ($pol in $Script:HklmPolicies) {
        if (-not $DryRun) {
            $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
            if ($rv.Exists) {
                Remove-ItemProperty -Path $pol.Path -Name $pol.Name -ErrorAction SilentlyContinue
                $restored++
            }
        }
    }
    if (-not $DryRun) {
        foreach ($pk in @("HKLM:\SOFTWARE\Policies\Google\Chrome", "HKLM:\SOFTWARE\Policies\Google", "HKLM:\SOFTWARE\Policies\Microsoft\Edge")) {
            if (Test-Path $pk) {
                try {
                    $item = Get-Item $pk -ErrorAction Stop
                    if ($item.Property.Count -eq 0 -and $item.SubKeyCount -eq 0) {
                        Remove-Item -Path $pk -ErrorAction SilentlyContinue
                    }
                } catch { }
            }
        }
    }
    $hkcuPath = Join-Path $Script:BackupDir "hkcu-backup.json"
    if (-not (Test-Path $hkcuPath)) {
        $warnings += "Backup file missing (skipped HKCU restore): hkcu-backup.json"
    } elseif (-not $DryRun) {
        foreach ($it in @(Get-Content $hkcuPath -Raw | ConvertFrom-Json)) {
            try {
                if ($it.Name -eq "(default)") {
                    if (-not $it.Exists) {
                        Remove-Item -Path "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}" -Recurse -Force -ErrorAction SilentlyContinue
                    } else {
                        if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                        Set-ItemProperty -Path $it.Path -Name "(default)" -Value $it.Value -Force -ErrorAction Stop
                    }
                } elseif ($it.Exists) {
                    if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                    if ($it.Value -is [int] -or $it.Value -is [long] -or $it.Value -is [uint32]) {
                        $dw = ConvertTo-RegDWord $it.Value
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value $dw -Type DWord -Force -ErrorAction Stop
                    } else {
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value ([string]$it.Value) -Type String -Force -ErrorAction Stop
                    }
                } else {
                    Remove-ItemProperty -Path $it.Path -Name $it.Name -ErrorAction SilentlyContinue
                }
                $restored++
            } catch {
                $warnings += "HKCU $($it.Name): $($_.Exception.Message)"
                Write-ThinkBookLog "WARN" "HKCU revert $($it.Name) failed: $($_.Exception.Message)"
            }
        }
    }

    Invoke-Progress $ProgressCallback 90 "Restoring ThinkPad WMI BIOS defaults if backed up..."
    $biosBackup = Join-Path $Script:BackupDir "before-bios.json"
    if ((Test-Path $biosBackup) -and -not $DryRun) {
        try {
            $setter = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SetBiosSetting -ErrorAction Stop
            $saver  = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SaveBiosSettings -ErrorAction Stop
            foreach ($b in @(Get-Content $biosBackup -Raw | ConvertFrom-Json)) {
                Invoke-CimMethod -InputObject $setter -MethodName SetBiosSetting -Arguments @{ parameter = "$($b.BiosKey),$($b.Actual)" } -ErrorAction Stop | Out-Null
                $restored++
            }
            Invoke-CimMethod -InputObject $saver -MethodName SaveBiosSettings -Arguments @{ parameter = "" } -ErrorAction Stop | Out-Null
        } catch {
            $warnings += "BIOS revert: $($_.Exception.Message)"
        }
    }

    Write-ThinkBookLog "INFO" ("Revert finished (Restored={0}, Warnings={1})" -f $restored, $warnings.Count)
    Invoke-Progress $ProgressCallback 100 "Reverted to original backed-up settings."
    return [PSCustomObject]@{
        Restored = $restored
        Warnings = $warnings
        LogPath  = (Join-Path $Script:ReportDir "thinkbookutil.log")
    }
}

# --- App.ps1 ---
$ErrorActionPreference = "Stop"
if ($env:THINKBOOKUTIL_HEADLESS -eq "1") { $HeadlessTest = $true }

function Invoke-SelfRelaunch {
    param([switch]$Elevate, [switch]$StageOnly)
    $targetPath = if ($Script:SelfCompiledPath) { $Script:SelfCompiledPath } elseif ($PSCommandPath) { $PSCommandPath } else { $null }
    $createdStage = $false
    if ((-not $targetPath -or $StageOnly) -and (Get-Command Start-ThinkBookUtil -ErrorAction SilentlyContinue)) {
        $elevDir = Join-Path $env:LOCALAPPDATA "ThinkBookUtil"
        New-Item -ItemType Directory -Force -Path $elevDir | Out-Null
        $targetPath = Join-Path $elevDir "ThinkBookUtil-elevate.ps1"
        $fnBody = (Get-Command Start-ThinkBookUtil).Definition
        $staged = "function Start-ThinkBookUtil {`r`n$fnBody`r`n}`r`nStart-ThinkBookUtil"
        [System.IO.File]::WriteAllText($targetPath, $staged, [System.Text.UTF8Encoding]::new($false))
        $createdStage = $true
    }
    if ($StageOnly) { return $targetPath }
    if (-not $targetPath) { return $false }
    $argList = @("-STA", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", "`"$targetPath`"")
    try {
        if ($Elevate) {
            Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs
        } else {
            Start-Process -FilePath "powershell.exe" -ArgumentList $argList
        }
        return $true
    } catch {
        if ($createdStage -and $targetPath -and (Test-Path $targetPath)) {
            Remove-Item -Path $targetPath -Force -ErrorAction SilentlyContinue
        }
        return $false
    }
}

# Clean up any temporary elevation wrapper after startup
if ($PSCommandPath -and ($PSCommandPath -like "*ThinkBookUtil-elevate.ps1") -and (Test-Path $PSCommandPath)) {
    Remove-Item -Path $PSCommandPath -Force -ErrorAction SilentlyContinue
}

# Ensure STA apartment state for WPF (never call exit; return keeps caller's shell open under irm | iex)
if (-not $HeadlessTest -and [System.Threading.Thread]::CurrentThread.ApartmentState -ne [System.Threading.ApartmentState]::STA) {
    if (Invoke-SelfRelaunch) { return }
}

if (-not $Script:EmbeddedApp) {
    $srcDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    . (Join-Path $srcDir "Config.ps1")
    . (Join-Path $srcDir "Engine.ps1")
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

if ($Script:EmbeddedXaml) {
    $xamlText = $Script:EmbeddedXaml
} else {
    $xamlText = Get-Content (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "MainWindow.xaml") -Raw -Encoding UTF8
}

$reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]::new($xamlText))
$window = [Windows.Markup.XamlReader]::Load($reader)

function Get-UiCtrl {
    param([string]$Name)
    $c = $window.FindName($Name)
    if (-not $c) { throw "Missing XAML control: $Name" }
    return $c
}

$ctrl = @{
    NavHome           = Get-UiCtrl "NavHome"
    NavPower          = Get-UiCtrl "NavPower"
    NavSleep          = Get-UiCtrl "NavSleep"
    NavDebloat        = Get-UiCtrl "NavDebloat"
    NavThinkPad       = Get-UiCtrl "NavThinkPad"
    TxtVersion        = Get-UiCtrl "TxtVersion"
    AdminBanner       = Get-UiCtrl "AdminBanner"
    BtnElevate        = Get-UiCtrl "BtnElevate"
    HardwareBanner    = Get-UiCtrl "HardwareBanner"
    TxtHardwareBanner = Get-UiCtrl "TxtHardwareBanner"
    TxtStatus         = Get-UiCtrl "TxtStatus"
    ProgressBarMain   = Get-UiCtrl "ProgressBarMain"
    ViewHome          = Get-UiCtrl "ViewHome"
    ViewAudit         = Get-UiCtrl "ViewAudit"
    TxtDrainValue     = Get-UiCtrl "TxtDrainValue"
    TxtDrainSub       = Get-UiCtrl "TxtDrainSub"
    TxtRuntimeValue   = Get-UiCtrl "TxtRuntimeValue"
    TxtRuntimeSub     = Get-UiCtrl "TxtRuntimeSub"
    TxtSleepValue     = Get-UiCtrl "TxtSleepValue"
    TxtSleepSub       = Get-UiCtrl "TxtSleepSub"
    TxtScoreValue     = Get-UiCtrl "TxtScoreValue"
    TxtScoreSub       = Get-UiCtrl "TxtScoreSub"
    TxtCpuBrightValue = Get-UiCtrl "TxtCpuBrightValue"
    TxtCpuBrightSub   = Get-UiCtrl "TxtCpuBrightSub"
    TxtTopAppValue    = Get-UiCtrl "TxtTopAppValue"
    TxtTopAppSub      = Get-UiCtrl "TxtTopAppSub"
    BtnApplyOmakase   = Get-UiCtrl "BtnApplyOmakase"
    BtnRevertAll      = Get-UiCtrl "BtnRevertAll"
    TxtAuditTitle     = Get-UiCtrl "TxtAuditTitle"
    TxtAuditSummary   = Get-UiCtrl "TxtAuditSummary"
    AuditRowsHost     = Get-UiCtrl "AuditRowsHost"
    TechRowsHost      = Get-UiCtrl "TechRowsHost"
}

$ctrl.TxtVersion.Text = "v$($Script:AppVersion) | MIT License"
$ctrl.TxtStatus.Text  = "Ready | Backups: $($Script:BackupDir)"
$isAdmin = Test-IsAdministrator
if (-not $isAdmin) {
    $ctrl.AdminBanner.Visibility = "Visible"
}

$Script:CurrentTab  = "Home"
$Script:LastAudit   = $null
$Script:CachedSleep = $null
$Script:TickCounter = 0

$brushGreen       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#22C55E")
$brushAmber       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#F59E0B")
$brushBlue        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#60A5FA")
$brushCard        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#161922")
$brushBorder      = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#252A38")
$brushNavAct      = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#1E2230")
$brushTrans       = [System.Windows.Media.Brushes]::Transparent
$brushText        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#F9FAFB")
$brushMuted       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#9CA3AF")
$brushBadgeOkBg   = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#0F291E")
$brushBadgeWarnBg = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#2B1F0B")
$brushBadgeInfoBg = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#172554")

function Update-TelemetryUI {
    param([switch]$RefreshSleep, [switch]$SkipTopProcess)
    if ($RefreshSleep -or $null -eq $Script:CachedSleep) {
        $Script:CachedSleep = Get-SleepStats
    }
    $t = Get-LiveTelemetry -SkipSleep -SkipTopProcess:$SkipTopProcess
    $s = $Script:CachedSleep

    if ($null -eq $t.PowerOnline) {
        $ctrl.TxtDrainValue.Text = "n/a"
        $ctrl.TxtDrainSub.Text   = "Battery telemetry unavailable"
    } elseif ($t.PowerOnline) {
        $ctrl.TxtDrainValue.Text = "Plugged In"
        $ctrl.TxtDrainValue.Foreground = $brushBlue
        $ctrl.TxtDrainSub.Text   = "AC mode (full speed)"
    } else {
        $ctrl.TxtDrainValue.Text = ("{0:N2} W" -f $t.DischargeWatts)
        $ctrl.TxtDrainValue.Foreground = $(if ($t.DischargeWatts -le 7.5) { $brushGreen } else { $brushAmber })
        $ctrl.TxtDrainSub.Text   = "On battery (target 4.5-7.5 W)"
    }

    $ctrl.TxtRuntimeValue.Text = $(if ($t.EstHours -gt 0) { "$($t.EstHours) hrs" } elseif ($t.PowerOnline) { "AC" } else { "-- hrs" })
    $healthVal = if ($null -ne $t.BatteryHealthPct) { $t.BatteryHealthPct } elseif ($s -and $null -ne $s.HealthPct) { $s.HealthPct } else { $null }
    $healthStr = if ($null -ne $healthVal) { " | $healthVal% health" } else { "" }
    $ctrl.TxtRuntimeSub.Text   = ("{0:N1} / {1:N1} Wh{2}" -f $t.RemainingWh, $t.FullWh, $healthStr)

    if ($s -and $null -ne $s.DripsPct) {
        $ctrl.TxtSleepValue.Text = "$($s.DripsPct)% DRIPS"
        $drainStr = if ($null -ne $s.DrainPct) { "$($s.DrainPct)% lost over $($s.Minutes)m" } else { "$($s.Minutes)m sleep" }
        $ctrl.TxtSleepSub.Text   = $drainStr
    } else {
        $ctrl.TxtSleepValue.Text = "No recent sleep"
        $ctrl.TxtSleepSub.Text   = "Auto-hibernate at 30 min"
    }

    $brStr = if ($null -ne $t.BrightnessPct) { "$($t.BrightnessPct)%" } else { "--%" }
    $ctrl.TxtCpuBrightValue.Text = "$($t.CpuLoadPct)% | $brStr"
    if (-not $SkipTopProcess -and $t.TopProcess) {
        $ctrl.TxtTopAppValue.Text = $t.TopProcess
    }
}

function Render-AuditTab {
    param([string]$TabName)
    if (-not $Script:LastAudit) { return }

    $ctrl.TxtAuditTitle.Text = $TabName
    $rows = @($Script:LastAudit.Items | Where-Object { $_.Tab -eq $TabName })
    $opt  = @($rows | Where-Object { $_.Status -eq "Optimal" }).Count
    $drf  = @($rows | Where-Object { $_.Status -eq "Drifted" }).Count
    $ctrl.TxtAuditSummary.Text = "$opt Optimal | $drf Drifted"

    $ctrl.AuditRowsHost.Children.Clear()
    $ctrl.TechRowsHost.Children.Clear()

    foreach ($r in $rows) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = $brushCard
        $card.BorderBrush = $brushBorder
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)

        $dp = New-Object System.Windows.Controls.DockPanel

        $badge = New-Object System.Windows.Controls.Border
        $badge.CornerRadius = [System.Windows.CornerRadius]::new(6)
        $badge.Padding = [System.Windows.Thickness]::new(10, 4, 10, 4)
        $badge.VerticalAlignment = "Center"
        [System.Windows.Controls.DockPanel]::SetDock($badge, "Right")

        $badgeTxt = New-Object System.Windows.Controls.TextBlock
        $badgeTxt.Text = $r.Status
        $badgeTxt.FontSize = 11.5
        $badgeTxt.FontWeight = "SemiBold"

        if ($r.Status -eq "Optimal") {
            $badge.Background = $brushBadgeOkBg
            $badgeTxt.Foreground = $brushGreen
        } elseif ($r.Status -eq "Drifted") {
            $badge.Background = $brushBadgeWarnBg
            $badgeTxt.Foreground = $brushAmber
        } else {
            $badge.Background = $brushBadgeInfoBg
            $badgeTxt.Foreground = $brushBlue
        }
        $badge.Child = $badgeTxt
        [void]$dp.Children.Add($badge)

        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Margin = [System.Windows.Thickness]::new(0, 0, 12, 0)
        $t1 = New-Object System.Windows.Controls.TextBlock
        $t1.Text = $r.Title
        $t1.FontSize = 13.5
        $t1.FontWeight = "SemiBold"
        $t1.Foreground = $brushText

        $t2 = New-Object System.Windows.Controls.TextBlock
        $t2.Text = $r.FriendlySummary
        $t2.FontSize = 12
        $t2.Foreground = $brushMuted
        $t2.TextWrapping = "Wrap"

        [void]$sp.Children.Add($t1)
        [void]$sp.Children.Add($t2)
        [void]$dp.Children.Add($sp)

        $card.Child = $dp
        [void]$ctrl.AuditRowsHost.Children.Add($card)

        $tech = New-Object System.Windows.Controls.TextBlock
        $tech.Text = "[$($r.Status)] $($r.TechnicalDetail) | Expected: $($r.Expected) | Actual: $($r.Actual)"
        $tech.FontFamily = [System.Windows.Media.FontFamily]::new("Consolas")
        $tech.FontSize = 11
        $tech.Foreground = $brushMuted
        $tech.Margin = [System.Windows.Thickness]::new(0, 1, 0, 2)
        [void]$ctrl.TechRowsHost.Children.Add($tech)
    }
}

function Update-AuditUI {
    $Script:LastAudit = Get-SystemAudit
    $a = $Script:LastAudit

    if ($a.Hardware -and -not $a.Hardware.IsTargetModel) {
        $ctrl.HardwareBanner.Visibility = "Visible"
        $ctrl.TxtHardwareBanner.Text = "Unsupported hardware: $($a.Hardware.Summary). ThinkBookUtil is tuned for ThinkPad T14s Gen 1 AMD."
    } else {
        $ctrl.HardwareBanner.Visibility = "Collapsed"
    }

    $ctrl.TxtScoreValue.Text = "$($a.ScorePct)%"
    $ctrl.TxtScoreValue.Foreground = $(if ($a.DriftedCount -eq 0) { $brushGreen } else { $brushAmber })
    $ctrl.TxtScoreSub.Text   = "$($a.OptimalCount) / $($a.TotalChecked) optimal ($($a.DriftedCount) drifted)"

    if ($a.DriftedCount -eq 0) {
        $ctrl.BtnApplyOmakase.Content = "All Optimal - Re-verify"
    } else {
        $ctrl.BtnApplyOmakase.Content = "Fix $($a.DriftedCount) Drifted Settings (Omakase)"
    }

    if ($Script:CurrentTab -ne "Home") {
        Render-AuditTab -TabName $Script:CurrentTab
    }
}

function Switch-Tab {
    param([string]$TabName)
    $Script:CurrentTab = $TabName
    $navMap = @{
        "Home"              = $ctrl.NavHome
        "Power & CPU"       = $ctrl.NavPower
        "Sleep & Radio"     = $ctrl.NavSleep
        "Debloat & Privacy" = $ctrl.NavDebloat
        "ThinkPad & Polish" = $ctrl.NavThinkPad
    }
    foreach ($kv in $navMap.GetEnumerator()) {
        if ($kv.Key -eq $TabName) {
            $kv.Value.Background = $brushNavAct
            $kv.Value.Foreground = $brushText
            $kv.Value.FontWeight = "SemiBold"
        } else {
            $kv.Value.Background = $brushTrans
            $kv.Value.Foreground = $brushMuted
            $kv.Value.FontWeight = "Normal"
        }
    }
    if ($TabName -eq "Home") {
        $ctrl.ViewHome.Visibility = "Visible"
        $ctrl.ViewAudit.Visibility = "Collapsed"
    } else {
        $ctrl.ViewHome.Visibility = "Collapsed"
        $ctrl.ViewAudit.Visibility = "Visible"
        Render-AuditTab -TabName $TabName
    }
}

$ctrl.NavHome.Add_Click({ Switch-Tab "Home" })
$ctrl.NavPower.Add_Click({ Switch-Tab "Power & CPU" })
$ctrl.NavSleep.Add_Click({ Switch-Tab "Sleep & Radio" })
$ctrl.NavDebloat.Add_Click({ Switch-Tab "Debloat & Privacy" })
$ctrl.NavThinkPad.Add_Click({ Switch-Tab "ThinkPad & Polish" })

$ctrl.BtnElevate.Add_Click({
    if (Invoke-SelfRelaunch -Elevate) {
        $window.Close()
    } else {
        $ctrl.TxtStatus.Text = "Elevation canceled - staying in read-only preview mode."
    }
})

$ctrl.BtnApplyOmakase.Add_Click({
    if (-not $isAdmin) {
        [System.Windows.MessageBox]::Show("Click 'Relaunch as Admin' in the yellow banner first so ThinkBookUtil can update services, Wi-Fi, and policies.", "Administrator Required", "OK", "Information") | Out-Null
        return
    }

    $allowUnsupported = $false
    if ($Script:LastAudit.Hardware -and -not $Script:LastAudit.Hardware.IsTargetModel) {
        $hwAns = [System.Windows.MessageBox]::Show(
            "This PC ($($Script:LastAudit.Hardware.Summary)) is not a ThinkPad T14s Gen 1 AMD.`r`n`r`nApplying a 2600 MHz CPU cap and ThinkPad profile on other hardware is not recommended. Continue anyway?",
            "Unsupported Hardware Warning",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Warning,
            [System.Windows.MessageBoxResult]::No
        )
        if ($hwAns -ne [System.Windows.MessageBoxResult]::Yes) { return }
        $allowUnsupported = $true
    }

    $preview = Invoke-OmakaseApply -DryRun
    $driftedBios = @($Script:LastAudit.Items | Where-Object { -not $_.AuditOnly -and $_.BiosKey -and $_.Status -eq "Drifted" })

    if ($preview.Applied -eq 0 -and $driftedBios.Count -eq 0) {
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        [System.Windows.MessageBox]::Show("All $($Script:LastAudit.TotalChecked) settings are already optimal - no changes needed!", "ThinkBookUtil", "OK", "Information") | Out-Null
        return
    }

    if ($preview.Applied -gt 0) {
        $conf = [System.Windows.MessageBox]::Show(
            "$($preview.Applied) setting(s) will be updated ($($preview.Skipped) already optimal).`r`n`r`nBackups are stored in:`r`n$($Script:BackupDir)`r`n`r`nYou can undo everything anytime with 'Revert All to Stock'. Proceed?",
            "Confirm Omakase Apply",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Question,
            [System.Windows.MessageBoxResult]::No
        )
        if ($conf -ne [System.Windows.MessageBoxResult]::Yes) { return }
    }

    $includeBios = $false
    if ($driftedBios.Count -gt 0) {
        $biosList = ($driftedBios | ForEach-Object { "- $($_.Title): $($_.Actual) -> $($_.Expected)" }) -join "`r`n"
        $bAns = [System.Windows.MessageBox]::Show(
            "Optional ThinkPad BIOS power settings can also be optimized:`r`n`r`n$biosList`r`n`r`nApply these Lenovo BIOS NVRAM updates as well? (No applies Windows tweaks only.)",
            "Optional ThinkPad BIOS Update",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Question,
            [System.Windows.MessageBoxResult]::No
        )
        $includeBios = ($bAns -eq [System.Windows.MessageBoxResult]::Yes)
    }

    if ($preview.Applied -eq 0 -and -not $includeBios) { return }

    $ctrl.BtnApplyOmakase.IsEnabled = $false
    $ctrl.BtnRevertAll.IsEnabled = $false
    try {
        $res = Invoke-OmakaseApply -IncludeBiosChanges:$includeBios -AllowUnsupportedHardware:$allowUnsupported -ProgressCallback {
            param($p, $m)
            $ctrl.ProgressBarMain.Value = $p
            $ctrl.TxtStatus.Text = $m
            $window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        }
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        $warnNote = if ($res.Warnings.Count -gt 0) { "`r`nWarnings ($($res.Warnings.Count)): see $($res.LogPath)" } else { "" }
        $tipNote  = if ($res.Applied -gt 0) { "`r`n`r`nTip: Sign out or restart Windows once so File Explorer, touchpad, and any BIOS changes take full effect." } else { "" }
        $ctrl.TxtStatus.Text = "Applied: $($res.Applied) | Skipped: $($res.Skipped) | Warnings: $($res.Warnings.Count) | Backups: $($Script:BackupDir)"
        [System.Windows.MessageBox]::Show(
            "MacBook Mode Omakase complete!`r`n`r`nScore: $($Script:LastAudit.OptimalCount)/$($Script:LastAudit.TotalChecked) optimal`r`nApplied: $($res.Applied) | Already Optimal: $($res.Skipped)$warnNote$tipNote",
            "ThinkBookUtil",
            "OK",
            "Information"
        ) | Out-Null
    } catch {
        [System.Windows.MessageBox]::Show("Error applying tweaks: $($_.Exception.Message)", "ThinkBookUtil Error", "OK", "Error") | Out-Null
    } finally {
        $ctrl.BtnApplyOmakase.IsEnabled = $true
        $ctrl.BtnRevertAll.IsEnabled = $true
    }
})

$ctrl.BtnRevertAll.Add_Click({
    if (-not $isAdmin) {
        [System.Windows.MessageBox]::Show("Click 'Relaunch as Admin' in the yellow banner first to revert system changes.", "Administrator Required", "OK", "Information") | Out-Null
        return
    }
    $ans = [System.Windows.MessageBox]::Show(
        "Restore all ThinkPad power, service, Wi-Fi, policy, and desktop settings back to your original backups in:`r`n$($Script:BackupDir)?",
        "Confirm Revert",
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Warning,
        [System.Windows.MessageBoxResult]::No
    )
    if ($ans -ne [System.Windows.MessageBoxResult]::Yes) { return }
    $ctrl.BtnApplyOmakase.IsEnabled = $false
    $ctrl.BtnRevertAll.IsEnabled = $false
    try {
        $res = Invoke-OmakaseRevert -ProgressCallback {
            param($p, $m)
            $ctrl.ProgressBarMain.Value = $p
            $ctrl.TxtStatus.Text = $m
            $window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        }
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        $warnNote = if ($res.Warnings.Count -gt 0) { "`r`nWarnings ($($res.Warnings.Count)): see $($res.LogPath)" } else { "" }
        $ctrl.TxtStatus.Text = "Reverted: $($res.Restored) | Warnings: $($res.Warnings.Count)"
        [System.Windows.MessageBox]::Show("Original backed-up settings restored ($($res.Restored) items).$warnNote`r`n`r`nTip: Sign out or restart Windows once for all Explorer/touchpad defaults to settle.", "ThinkBookUtil", "OK", "Information") | Out-Null
    } catch {
        [System.Windows.MessageBox]::Show("Error reverting: $($_.Exception.Message)", "ThinkBookUtil Error", "OK", "Error") | Out-Null
    } finally {
        $ctrl.BtnApplyOmakase.IsEnabled = $true
        $ctrl.BtnRevertAll.IsEnabled = $true
    }
})

# Lightweight 5-second telemetry timer; pauses when minimized, refreshes TopProcess every 15s
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(5)
$timer.Add_Tick({
    if ($window.WindowState -eq [System.Windows.WindowState]::Minimized -or -not $window.IsVisible) { return }
    $Script:TickCounter++
    try {
        Update-TelemetryUI -SkipTopProcess:($Script:TickCounter % 3 -ne 0)
    } catch { }
})

if ($HeadlessTest) {
    Update-TelemetryUI -RefreshSleep
    Update-AuditUI
    if ($env:THINKBOOKUTIL_STAGE_ONLY -eq "1") {
        $stagedPath = Invoke-SelfRelaunch -StageOnly
        Write-Host "STAGED_PATH=$stagedPath"
    }
    Write-Host ("HEADLESS_OK | Score={0}% ({1}/{2} optimal, {3} drifted) | Drain={4} | Runtime={5} | Sleep={6} | Backups={7}" -f `
        $Script:LastAudit.ScorePct, $Script:LastAudit.OptimalCount, $Script:LastAudit.TotalChecked, $Script:LastAudit.DriftedCount, `
        $ctrl.TxtDrainValue.Text, $ctrl.TxtRuntimeSub.Text, $ctrl.TxtSleepValue.Text, $Script:BackupDir)
    $window.Close()
    return
}

# Paint window immediately before running initial audit
$ctrl.BtnApplyOmakase.IsEnabled = $false
$ctrl.BtnRevertAll.IsEnabled = $false
$ctrl.TxtStatus.Text = "Scanning ThinkPad hardware & telemetry..."
$ctrl.ProgressBarMain.IsIndeterminate = $true

$window.Add_ContentRendered({
    $window.Dispatcher.BeginInvoke([Action]{
        try {
            Update-TelemetryUI -RefreshSleep
            Update-AuditUI
            $ctrl.TxtStatus.Text = "Ready | Backups: $($Script:BackupDir)"
        } catch {
            $ctrl.TxtStatus.Text = "Scan warning: $($_.Exception.Message)"
        } finally {
            $ctrl.ProgressBarMain.IsIndeterminate = $false
            $ctrl.ProgressBarMain.Value = 0
            $ctrl.BtnApplyOmakase.IsEnabled = $true
            $ctrl.BtnRevertAll.IsEnabled = $true
            $timer.Start()
        }
    }, [System.Windows.Threading.DispatcherPriority]::Background) | Out-Null
})

$window.Add_Closed({ $timer.Stop() })
[void]$window.ShowDialog()
}

Start-ThinkBookUtil -HeadlessTest:$HeadlessTest
