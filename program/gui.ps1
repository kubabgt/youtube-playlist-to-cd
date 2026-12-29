<#
    gui.ps1 - okno graficzne (WPF) do pobierania muzyki z YouTube.
    Jasny, wesoly motyw (kremowa plansza w kratke), logo, pasek postepu, logi,
    wykrywanie playlisty i listy piosenek po wklejeniu linku.
    Uruchamiane przez "Pobieranie muzyki.exe" albo "Uruchom GUI.cmd".
#>

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms

$rdzenPath = Join-Path $PSScriptRoot "rdzen.ps1"
$wypalPath = Join-Path $PSScriptRoot "wypal.ps1"
$logoPath  = Join-Path $PSScriptRoot "logo.png"

# Dolaczone narzedzia (program\bin) na poczatek PATH - dziedzicza je tez runspace'y
$bin = Join-Path $PSScriptRoot "bin"
if (Test-Path $bin) { $env:PATH = $bin + ";" + $env:PATH }

# Kodowanie: yt-dlp wypisuje tytuly w systemowym kodowaniu ANSI (np. CP1250),
# a nie w UTF-8. Czytamy jego wyjscie tym samym kodowaniem, zeby polskie
# i hiszpanskie znaki (a, e, n...) nie zamienialy sie w "krzaczki".
try { [Console]::OutputEncoding = [System.Text.Encoding]::Default } catch {}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Pobieranie muzyki z YouTube" Height="884" Width="760"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI" FontSize="13"
        WindowStyle="None" AllowsTransparency="True" ResizeMode="CanMinimize"
        Foreground="#4A3B2A" Background="Transparent">
  <Window.Resources>
    <Style x:Key="Etykieta" TargetType="TextBlock">
      <Setter Property="Foreground" Value="#A2916F"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="FontWeight" Value="Bold"/>
    </Style>
    <Style x:Key="Pole" TargetType="TextBox">
      <Setter Property="Height" Value="38"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Foreground" Value="#4A3B2A"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="CaretBrush" Value="#F1572A"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Background" Value="#FBF4E2"/>
      <Setter Property="BorderBrush" Value="#E3D4AC"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border CornerRadius="11" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1.5" Background="{TemplateBinding Background}">
              <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Akcent" TargetType="Button">
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="14.5"/>
      <Setter Property="Height" Value="46"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" CornerRadius="14" Padding="{TemplateBinding Padding}">
              <Border.Background>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                  <GradientStop Color="#F4703F" Offset="0"/>
                  <GradientStop Color="#EC4E1F" Offset="1"/>
                </LinearGradientBrush>
              </Border.Background>
              <Border.Effect>
                <DropShadowEffect Color="#EC4E1F" BlurRadius="16" ShadowDepth="0" Opacity="0.5"/>
              </Border.Effect>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Opacity" Value="0.92"/></Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Drugi" TargetType="Button">
      <Setter Property="Foreground" Value="#5A4632"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Height" Value="46"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="#FFFFFF" CornerRadius="14"
                    BorderBrush="#E3D4AC" BorderThickness="1.5" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#F4ECD8"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Height" Value="36"/>
      <Setter Property="Foreground" Value="#4A3B2A"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="false" ClickMode="Press"
                            IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border CornerRadius="11" Background="#FBF4E2" BorderBrush="#E3D4AC" BorderThickness="1.5">
                      <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0"
                            Data="M 0 0 L 5 5 L 10 0 Z" Fill="#A08A5E"/>
                    </Border>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}"
                                ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"
                                Margin="12,0,28,0" VerticalAlignment="Center"/>
              <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom"
                     AllowsTransparency="True" Focusable="False" PopupAnimation="Slide">
                <Border Background="#FFFDF8" BorderBrush="#E3D4AC" BorderThickness="1.5" CornerRadius="11" Margin="0,4,0,0"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="240">
                  <Border.Effect><DropShadowEffect Color="#3B2A12" BlurRadius="14" ShadowDepth="2" Opacity="0.18"/></Border.Effect>
                  <ScrollViewer><StackPanel IsItemsHost="True"/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#4A3B2A"/>
      <Setter Property="Padding" Value="12,8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="bd" Background="Transparent" Padding="{TemplateBinding Padding}">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#F0E7CE"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="RadioButton">
      <Setter Property="Foreground" Value="#4A3B2A"/>
      <Setter Property="Margin" Value="0,5"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <StackPanel Orientation="Horizontal">
              <Border x:Name="outer" Width="22" Height="22" CornerRadius="11" BorderBrush="#CBB587"
                      BorderThickness="2" Background="#FFFFFF" VerticalAlignment="Top" Margin="0,2,10,0">
                <Ellipse x:Name="dot" Width="10" Height="10" Fill="#2E7CE4"
                         HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="dot" Property="Visibility" Value="Visible"/>
                <Setter TargetName="outer" Property="BorderBrush" Value="#2E7CE4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ProgressBar">
      <Setter Property="Height" Value="14"/>
      <Setter Property="Background" Value="#E6D7B0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ProgressBar">
            <Border CornerRadius="7" Background="{TemplateBinding Background}" ClipToBounds="True">
              <Grid>
                <Border x:Name="PART_Track"/>
                <Border x:Name="PART_Indicator" HorizontalAlignment="Left" CornerRadius="7">
                  <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                      <GradientStop Color="#54B56A" Offset="0"/>
                      <GradientStop Color="#2E9E6B" Offset="0.55"/>
                      <GradientStop Color="#2E7CE4" Offset="1"/>
                    </LinearGradientBrush>
                  </Border.Background>
                </Border>
              </Grid>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ListBoxItem">
      <Setter Property="Foreground" Value="#4A3B2A"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="8,3"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ListBoxItem">
            <Border x:Name="bd" Background="Transparent" Padding="{TemplateBinding Padding}" CornerRadius="6">
              <ContentPresenter/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#F0E7CE"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Karta" TargetType="Border">
      <Setter Property="CornerRadius" Value="18"/>
      <Setter Property="Background" Value="#FFFDF8"/>
      <Setter Property="BorderBrush" Value="#EADCB8"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="20,18"/>
      <Setter Property="Margin" Value="0,0,0,14"/>
      <Setter Property="Effect">
        <Setter.Value>
          <DropShadowEffect Color="#3B2A12" BlurRadius="18" ShadowDepth="3" Opacity="0.14"/>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Badge" TargetType="Border">
      <Setter Property="Width" Value="32"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="CornerRadius" Value="16"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#3B8DF0" Offset="0"/>
            <GradientStop Color="#2E7CE4" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="TytulSekcji" TargetType="TextBlock">
      <Setter Property="FontSize" Value="16"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Foreground" Value="#3C2F20"/>
    </Style>
    <Style x:Key="PodTytul" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Foreground" Value="#9A8A6E"/>
      <Setter Property="Margin" Value="0,1,0,0"/>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False" IsTabStop="False"/>
                </Track.DecreaseRepeatButton>
                <Track.Thumb>
                  <Thumb>
                    <Thumb.Template>
                      <ControlTemplate TargetType="Thumb">
                        <Border CornerRadius="5" Background="#D2C098" Margin="2,1"/>
                      </ControlTemplate>
                    </Thumb.Template>
                  </Thumb>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False" IsTabStop="False"/>
                </Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="PrzyciskOkna" TargetType="Button">
      <Setter Property="Width" Value="30"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Margin" Value="4,0,0,0"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="#26FFFFFF" CornerRadius="15">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="Background" Value="#44FFFFFF"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid Background="Transparent">
    <!-- Zaokraglona powloka aplikacji (kremowa plansza w kratke) -->
    <Border x:Name="shell" CornerRadius="22" Margin="12">
      <Border.Effect>
        <DropShadowEffect Color="#0A1120" BlurRadius="28" ShadowDepth="0" Opacity="0.55"/>
      </Border.Effect>
      <Border.Background>
        <DrawingBrush TileMode="Tile" Viewport="0,0,56,56" ViewportUnits="Absolute" Stretch="None">
          <DrawingBrush.Drawing>
            <DrawingGroup>
              <GeometryDrawing Brush="#EFE3C4">
                <GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,56,56"/></GeometryDrawing.Geometry>
              </GeometryDrawing>
              <GeometryDrawing Brush="#E6D6AE">
                <GeometryDrawing.Geometry>
                  <GeometryGroup>
                    <RectangleGeometry Rect="0,0,28,28"/>
                    <RectangleGeometry Rect="28,28,28,28"/>
                  </GeometryGroup>
                </GeometryDrawing.Geometry>
              </GeometryDrawing>
            </DrawingGroup>
          </DrawingBrush.Drawing>
        </DrawingBrush>
      </Border.Background>

    <!-- TRESC -->
    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <!-- Naglowek: granatowy pasek ze wzgorzami -->
      <Grid x:Name="pasekTytulu" Grid.Row="0" Height="122">
        <Border CornerRadius="22,22,0,0">
          <Border.Background>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#2C5AA6" Offset="0"/>
              <GradientStop Color="#3A74C4" Offset="1"/>
            </LinearGradientBrush>
          </Border.Background>
        </Border>
        <Canvas VerticalAlignment="Bottom" Height="46" ClipToBounds="True">
          <Path Fill="#7CB85E" Data="M0,46 L0,18 C150,32 280,6 430,22 C560,34 690,10 900,24 L900,46 Z"/>
          <Path Fill="#5BA346" Data="M0,46 L0,28 C140,12 270,36 410,20 C560,4 700,30 900,16 L900,46 Z"/>
        </Canvas>
        <StackPanel Orientation="Horizontal" Margin="24,20,24,0" VerticalAlignment="Top">
          <Border CornerRadius="15" Padding="5" Background="#26FFFFFF">
            <Image x:Name="imgLogo" Width="50" Height="50"/>
          </Border>
          <StackPanel VerticalAlignment="Center" Margin="14,0,0,0">
            <TextBlock Text="Pobieranie muzyki z YouTube" FontSize="23" FontWeight="Bold" Foreground="#FFFFFF"/>
            <TextBlock Text="Pobierz cala playliste, podziel na plyty i wypal - w jednym oknie." Foreground="#D4E3F7" FontSize="12.5" Margin="0,2,0,0"/>
          </StackPanel>
        </StackPanel>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,8,10,0">
          <Button x:Name="btnMinimalizuj" Style="{StaticResource PrzyciskOkna}" Content="&#x2013;" ToolTip="Minimalizuj"/>
          <Button x:Name="btnZamknij" Style="{StaticResource PrzyciskOkna}" Content="&#x2715;" ToolTip="Zamknij"/>
        </StackPanel>
      </Grid>

      <!-- Przewijana tresc -->
      <ScrollViewer x:Name="scroller" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="0,0,2,0">
        <StackPanel Margin="20,2,20,12">

          <!-- 1. Link do playlisty + lista -->
          <Border Style="{StaticResource Karta}">
            <StackPanel>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
                <Border Style="{StaticResource Badge}"><TextBlock Text="1" FontWeight="Bold" FontSize="14" Foreground="#FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                <StackPanel Margin="13,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="Link do playlisty" Style="{StaticResource TytulSekcji}"/>
                  <TextBlock Text="Wklej adres - sprawdzimy playliste i pokazemy piosenki." Style="{StaticResource PodTytul}"/>
                </StackPanel>
              </StackPanel>
              <TextBox x:Name="txtPlaylist" Style="{StaticResource Pole}"/>
              <TextBlock x:Name="lblWykryto" Text="Wklej link, a sprawdze playliste..." Foreground="#3C9B52" FontSize="12" Margin="2,8,0,0"/>
              <Border Height="1" Background="#EADCB8" Margin="0,14,0,12"/>
              <TextBlock x:Name="lblPiosenkiNag" Text="PIOSENKI W PLAYLISCIE" Style="{StaticResource Etykieta}"/>
              <ListBox x:Name="lstUtwory" Height="150" Margin="0,8,0,0" Background="Transparent" BorderThickness="0"
                       Foreground="#4A3B2A" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
            </StackPanel>
          </Border>

          <!-- 2. Gdzie zapisac -->
          <Border Style="{StaticResource Karta}">
            <StackPanel>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
                <Border Style="{StaticResource Badge}"><TextBlock Text="2" FontWeight="Bold" FontSize="14" Foreground="#FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                <StackPanel Margin="13,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="Gdzie zapisac" Style="{StaticResource TytulSekcji}"/>
                  <TextBlock Text="Folder docelowy i opcjonalna nazwa podfolderu." Style="{StaticResource PodTytul}"/>
                </StackPanel>
              </StackPanel>
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" Margin="0,0,9,0">
                  <TextBlock Text="FOLDER DOCELOWY" Style="{StaticResource Etykieta}"/>
                  <Grid Margin="0,6,0,0">
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition Width="*"/>
                      <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBox x:Name="txtKatalog" Style="{StaticResource Pole}"/>
                    <Button x:Name="btnPrzegladaj" Grid.Column="1" Content="..." Style="{StaticResource Drugi}" Height="36" Width="40" Margin="6,0,0,0"/>
                  </Grid>
                </StackPanel>
                <StackPanel Grid.Column="1" Margin="9,0,0,0">
                  <TextBlock Text="NAZWA FOLDERU (OPCJONALNIE)" Style="{StaticResource Etykieta}"/>
                  <TextBox x:Name="txtNazwa" Style="{StaticResource Pole}" Margin="0,6,0,0"/>
                </StackPanel>
              </Grid>
              <TextBlock Text="Puste pole nazwy = uzyje nazwy playlisty z YouTube." Foreground="#6B7688" FontSize="11" Margin="2,8,0,0"/>
            </StackPanel>
          </Border>

          <!-- 3. Co zrobic z muzyka -->
          <Border Style="{StaticResource Karta}">
            <StackPanel>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
                <Border Style="{StaticResource Badge}"><TextBlock Text="3" FontWeight="Bold" FontSize="14" Foreground="#FFFFFF" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
                <StackPanel Margin="13,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="Co zrobic z muzyka" Style="{StaticResource TytulSekcji}"/>
                  <TextBlock Text="Podzial na plyty albo wszystko razem, plus format i jakosc." Style="{StaticResource PodTytul}"/>
                </StackPanel>
              </StackPanel>
              <RadioButton x:Name="rbCD" IsChecked="True">
                <StackPanel>
                  <TextBlock Text="Podziel na plyty CD" FontWeight="SemiBold" Foreground="#3C2F20"/>
                  <TextBlock Text="Foldery CD_01, CD_02... gotowe do wypalenia (po kolei, do ~650 MB)." Foreground="#9A8A6E" FontSize="11.5"/>
                </StackPanel>
              </RadioButton>
              <RadioButton x:Name="rbFolder">
                <StackPanel>
                  <TextBlock Text="Wszystko do jednego folderu" FontWeight="SemiBold" Foreground="#3C2F20"/>
                  <TextBlock Text="Po prostu cala playlista, bez dzielenia na plyty." Foreground="#9A8A6E" FontSize="11.5"/>
                </StackPanel>
              </RadioButton>

              <Border x:Name="panelCD" Background="#F6EED6" CornerRadius="12" Padding="14,12" Margin="0,12,0,0" BorderBrush="#E3D4AC" BorderThickness="1">
                <StackPanel>
                  <StackPanel Orientation="Horizontal">
                    <TextBlock Text="Dziel wg:" VerticalAlignment="Center" Margin="0,0,8,0" Foreground="#4A3B2A"/>
                    <ComboBox x:Name="cmbTryb" Width="230">
                      <ComboBoxItem Content="Rozmiaru (MB) - plyta z danymi" IsSelected="True"/>
                      <ComboBoxItem Content="Czasu (min) - Audio CD"/>
                    </ComboBox>
                    <TextBlock Text="Limit:" VerticalAlignment="Center" Margin="18,0,8,0" Foreground="#4A3B2A"/>
                    <TextBox x:Name="txtLimit" Style="{StaticResource Pole}" Width="88" Height="32" Padding="6,0" Text="650" HorizontalContentAlignment="Center"/>
                    <TextBlock x:Name="lblJedn" Text="MB" VerticalAlignment="Center" Margin="8,0,0,0" FontWeight="SemiBold" Foreground="#2E7CE4"/>
                  </StackPanel>
                  <StackPanel Orientation="Horizontal" Margin="0,10,0,0">
                    <TextBlock Text="Przy dopobraniu:" VerticalAlignment="Center" Margin="0,0,8,0" Foreground="#4A3B2A"/>
                    <ComboBox x:Name="cmbDopelnij" Width="260">
                      <ComboBoxItem Content="Dopelniaj ostatnia, niepelna plyte" IsSelected="True"/>
                      <ComboBoxItem Content="Zawsze zaczynaj nowa plyte"/>
                    </ComboBox>
                    <Button x:Name="btnWypalone" Content="Oznacz jako wypalona" Style="{StaticResource Drugi}"
                            Height="32" Padding="12,0" Margin="10,0,0,0"
                            ToolTip="Oznacza ostatnia plyte CD jako juz wypalona - program jej nie dotknie."/>
                  </StackPanel>
                </StackPanel>
              </Border>

              <StackPanel Orientation="Horizontal" Margin="0,14,0,0">
                <StackPanel Margin="0,0,18,0">
                  <TextBlock Text="FORMAT" Style="{StaticResource Etykieta}"/>
                  <ComboBox x:Name="cmbFormat" Width="120" Margin="0,6,0,0">
                    <ComboBoxItem Content="mp3" IsSelected="True"/>
                    <ComboBoxItem Content="m4a"/>
                    <ComboBoxItem Content="opus"/>
                    <ComboBoxItem Content="flac"/>
                    <ComboBoxItem Content="wav"/>
                  </ComboBox>
                </StackPanel>
                <StackPanel>
                  <TextBlock Text="JAKOSC" Style="{StaticResource Etykieta}"/>
                  <ComboBox x:Name="cmbJakosc" Width="210" Margin="0,6,0,0">
                    <ComboBoxItem Content="0 - najlepsza" IsSelected="True"/>
                    <ComboBoxItem Content="2 - bardzo dobra"/>
                    <ComboBoxItem Content="5 - srednia"/>
                    <ComboBoxItem Content="9 - najmniejszy plik"/>
                  </ComboBox>
                </StackPanel>
              </StackPanel>
            </StackPanel>
          </Border>

          <!-- Wypalanie na CD -->
          <Border Style="{StaticResource Karta}">
            <StackPanel>
              <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
                <Border Style="{StaticResource Badge}" Background="#FFF0E6">
                  <Grid Width="30" Height="30">
                    <Ellipse Width="18" Height="18" Stroke="#F1572A" StrokeThickness="2" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                    <Ellipse Width="5" Height="5" Fill="#F1572A" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                  </Grid>
                </Border>
                <StackPanel Margin="13,0,0,0" VerticalAlignment="Center">
                  <TextBlock Text="Wypalanie na CD" Style="{StaticResource TytulSekcji}"/>
                  <TextBlock Text="Wskaz gotowy folder (CD_xx lub AUDIO_xx) i wypal plyte." Style="{StaticResource PodTytul}"/>
                </StackPanel>
              </StackPanel>
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <TextBox x:Name="txtWypalFolder" Style="{StaticResource Pole}"/>
                <Button x:Name="btnWypalPrzegladaj" Grid.Column="1" Content="..." Style="{StaticResource Drugi}" Height="36" Width="40" Margin="6,0,0,0"/>
                <ComboBox x:Name="cmbWypalTryb" Grid.Column="2" Width="200" Margin="8,0,0,0">
                  <ComboBoxItem Content="Audio CD (dla odtwarzaczy)" IsSelected="True"/>
                  <ComboBoxItem Content="Dane / MP3"/>
                </ComboBox>
                <Button x:Name="btnWypal" Grid.Column="3" Content="Wypal" Style="{StaticResource Akcent}" Height="36" Padding="22,0" Margin="8,0,0,0"/>
              </Grid>
              <TextBlock Text="Audio CD = dla zwyklego radia i auta (max ~80 min). Dane / MP3 = pliki mp3 na komputer (~700 MB)."
                         Foreground="#6B7688" FontSize="11" Margin="2,8,0,0"/>
            </StackPanel>
          </Border>

          <!-- Log -->
          <Border Style="{StaticResource Karta}" Padding="16,14">
            <StackPanel>
              <TextBlock Text="SZCZEGOLY / LOG" Style="{StaticResource Etykieta}" Margin="0,0,0,8"/>
              <Border Background="#F6EED6" CornerRadius="12" Padding="10" BorderBrush="#E3D4AC" BorderThickness="1">
                <TextBox x:Name="txtLog" Height="110" Background="Transparent" Foreground="#5A4632" FontFamily="Consolas" FontSize="12"
                         IsReadOnly="True" BorderThickness="0" VerticalScrollBarVisibility="Auto"
                         HorizontalScrollBarVisibility="Disabled" TextWrapping="Wrap"/>
              </Border>
            </StackPanel>
          </Border>

        </StackPanel>
      </ScrollViewer>

      <!-- Stopka: postep + akcje (zawsze widoczna) -->
      <Border Grid.Row="2" Background="#FFFDF8" BorderBrush="#E3D4AC" BorderThickness="0,1.5,0,0" CornerRadius="0,0,22,22" Padding="24,14,24,16">
        <StackPanel>
          <Grid>
            <TextBlock x:Name="lblPostep" Text="Gotowy" Foreground="#4A3B2A" FontWeight="SemiBold"/>
            <TextBlock x:Name="lblProcent" Text="0%" HorizontalAlignment="Right" Foreground="#2E7CE4" FontWeight="Bold"/>
          </Grid>
          <ProgressBar x:Name="pb" Minimum="0" Maximum="100" Value="0" Margin="0,8,0,0"/>
          <Grid Margin="0,14,0,0">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>
            <TextBlock Grid.Column="0" x:Name="lblStatus" Text="Gotowy." VerticalAlignment="Center" Foreground="#9A8A6E"/>
            <StackPanel Grid.Column="1" Orientation="Horizontal">
              <Button x:Name="btnOtworz" Content="Otworz folder" Style="{StaticResource Drugi}" Padding="18,0" Margin="0,0,10,0"/>
              <Button x:Name="btnPobierz" Content="Pobierz" Style="{StaticResource Akcent}" Padding="40,0"/>
            </StackPanel>
          </Grid>
        </StackPanel>
      </Border>
    </Grid>
    </Border>
  </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$win = [Windows.Markup.XamlReader]::Load($reader)

$txtPlaylist   = $win.FindName("txtPlaylist")
$script:lblWykryto = $win.FindName("lblWykryto")
$txtKatalog    = $win.FindName("txtKatalog")
$txtNazwa      = $win.FindName("txtNazwa")
$btnPrzegladaj = $win.FindName("btnPrzegladaj")
$rbCD          = $win.FindName("rbCD")
$rbFolder      = $win.FindName("rbFolder")
$panelCD       = $win.FindName("panelCD")
$cmbTryb       = $win.FindName("cmbTryb")
$txtLimit      = $win.FindName("txtLimit")
$lblJedn       = $win.FindName("lblJedn")
$cmbFormat     = $win.FindName("cmbFormat")
$cmbJakosc     = $win.FindName("cmbJakosc")
$cmbDopelnij   = $win.FindName("cmbDopelnij")
$btnWypalone   = $win.FindName("btnWypalone")
$script:lstUtwory  = $win.FindName("lstUtwory")
$script:lblPiosenkiNag = $win.FindName("lblPiosenkiNag")
$script:pb         = $win.FindName("pb")
$script:lblPostep  = $win.FindName("lblPostep")
$script:lblProcent = $win.FindName("lblProcent")
$script:txtLog     = $win.FindName("txtLog")
$script:lblStatus  = $win.FindName("lblStatus")
$btnOtworz     = $win.FindName("btnOtworz")
$script:btnPobierz = $win.FindName("btnPobierz")
$imgLogo       = $win.FindName("imgLogo")
$txtWypalFolder    = $win.FindName("txtWypalFolder")
$btnWypalPrzegladaj = $win.FindName("btnWypalPrzegladaj")
$cmbWypalTryb      = $win.FindName("cmbWypalTryb")
$script:btnWypal   = $win.FindName("btnWypal")

# Logo
try {
    if (Test-Path $logoPath) {
        $bi = New-Object System.Windows.Media.Imaging.BitmapImage
        $bi.BeginInit(); $bi.CacheOption = "OnLoad"
        $bi.UriSource = New-Object System.Uri($logoPath)
        $bi.EndInit()
        $imgLogo.Source = $bi
        $win.Icon = $bi
    }
} catch { }

$txtKatalog.Text = Join-Path ([Environment]::GetFolderPath('MyMusic')) "YouTube"

$rbCD.Add_Checked({ if ($panelCD) { $panelCD.IsEnabled = $true } })
$rbFolder.Add_Checked({ if ($panelCD) { $panelCD.IsEnabled = $false } })

$cmbTryb.Add_SelectionChanged({
    if ($cmbTryb.SelectedIndex -eq 1) { $lblJedn.Text = "min"; $txtLimit.Text = "80" }
    else                              { $lblJedn.Text = "MB";  $txtLimit.Text = "650" }
})

$btnPrzegladaj.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Wybierz folder, w ktorym powstanie folder z muzyka"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $txtKatalog.Text = $dlg.SelectedPath }
})

$btnOtworz.Add_Click({
    $k = $txtKatalog.Text
    if (Test-Path $k) { Start-Process explorer.exe $k }
    else { [System.Windows.MessageBox]::Show("Folder jeszcze nie istnieje.", "Info") | Out-Null }
})

# Sciezka folderu playlisty (baza + nazwa recznie lub wykryta)
function Resolve-FolderPlaylisty {
    $base = $txtKatalog.Text.Trim()
    $nazwa = $txtNazwa.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($nazwa)) {
        $t = $script:lblWykryto.Text
        if ($t -like "Wykryta playlista:*") { $nazwa = $t.Substring($t.IndexOf(":") + 1).Trim() }
    }
    if ([string]::IsNullOrWhiteSpace($nazwa)) { return $null }
    $nazwa = ($nazwa -replace '[\\/:*?"<>|]', '_').Trim().TrimEnd('.')
    if ([string]::IsNullOrWhiteSpace($nazwa)) { return $null }
    return (Join-Path $base $nazwa)
}

$btnWypalone.Add_Click({
    $folder = Resolve-FolderPlaylisty
    if (-not $folder -or -not (Test-Path $folder)) {
        [System.Windows.MessageBox]::Show("Najpierw pobierz playliste (folder z plytami jeszcze nie istnieje).", "Info") | Out-Null
        return
    }
    $cds = Get-ChildItem -Path $folder -Directory -ErrorAction SilentlyContinue |
           Where-Object { $_.Name -match '^CD_\d+$' } | Sort-Object Name
    if (-not $cds) {
        [System.Windows.MessageBox]::Show("Brak folderow CD_xx do oznaczenia.", "Info") | Out-Null
        return
    }
    $ost = $cds | Select-Object -Last 1
    $odp = [System.Windows.MessageBox]::Show(
        "Oznaczyc plyte $($ost.Name) jako juz wypalona?`n`nProgram nie bedzie do niej nic dokladal.",
        "Oznacz wypalona plyte", [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Question)
    if ($odp -ne [System.Windows.MessageBoxResult]::Yes) { return }
    $marker = Join-Path $ost.FullName ".wypalone"
    try {
        Set-Content -LiteralPath $marker -Value ("wypalone: " + (Get-Date).ToString("yyyy-MM-dd HH:mm")) -Encoding UTF8
        [System.Windows.MessageBox]::Show("Oznaczono $($ost.Name) jako wypalona. Przy nastepnym pobraniu zacznie sie nowa plyta.", "Gotowe") | Out-Null
    } catch {
        [System.Windows.MessageBox]::Show("Nie udalo sie zapisac znacznika: " + $_.Exception.Message, "Blad") | Out-Null
    }
})

function Dodaj-Log($txt) {
    $script:txtLog.AppendText($txt + "`r`n"); $script:txtLog.ScrollToEnd()
}

$script:tytuly = New-Object System.Collections.ArrayList

# Ustawia tekst pozycji na liscie z mini-statusem: pending / cur (procent) / done
function Set-ItemStan($i0, $stan, $pct) {
    if ($null -eq $script:tytuly) { return }
    if ($i0 -lt 0 -or $i0 -ge $script:lstUtwory.Items.Count -or $i0 -ge $script:tytuly.Count) { return }
    $num = $i0 + 1
    if     ($stan -eq 'done') { $pre = [char]0x2714 + "    " }
    elseif ($stan -eq 'cur')  { $pre = ("{0,3}%  " -f [int]$pct) }
    else                      { $pre = [char]0x2022 + "     " }
    $script:lstUtwory.Items[$i0] = ("{0}{1}. {2}" -f $pre, $num, $script:tytuly[$i0])
}

# ---------- Wykrywanie playlisty i listy piosenek (po wklejeniu linku) ----------
function Fetch-Playlista {
    $link = $txtPlaylist.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($link)) {
        $script:lblWykryto.Text = "Wklej link, a sprawdze playliste..."
        $script:lstUtwory.Items.Clear()
        $script:lblPiosenkiNag.Text = "PIOSENKI W PLAYLISCIE"
        return
    }
    if ($script:nzPoll) { $script:nzPoll.Stop() }
    try { if ($script:nzPs) { $script:nzPs.Dispose() } } catch {}
    try { if ($script:nzRs) { $script:nzRs.Dispose() } } catch {}

    $script:lblWykryto.Text = "Sprawdzam playliste..."
    $script:lstUtwory.Items.Clear()

    $script:nzRs = [runspacefactory]::CreateRunspace(); $script:nzRs.ApartmentState = "STA"; $script:nzRs.Open()
    $script:nzPs = [powershell]::Create(); $script:nzPs.Runspace = $script:nzRs
    [void]$script:nzPs.AddScript({
        param($Playlist)
        try {
            $n = & yt-dlp --no-warnings --flat-playlist --playlist-items 1 --print "%(playlist_title,title)s" $Playlist 2>$null | Select-Object -First 1
            if ([string]::IsNullOrWhiteSpace($n)) { $n = "" }
            "@@NAME@@" + $n
            & yt-dlp --no-warnings --flat-playlist --print "%(title)s" $Playlist 2>$null
        } catch { "@@ERR@@" }
    })
    [void]$script:nzPs.AddParameter("Playlist", $link)
    $script:nzOut = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $inp = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $script:nzHandle = $script:nzPs.BeginInvoke($inp, $script:nzOut)

    $script:nzPoll = New-Object System.Windows.Threading.DispatcherTimer
    $script:nzPoll.Interval = [TimeSpan]::FromMilliseconds(250)
    $script:nzPoll.Add_Tick({
        if (-not $script:nzHandle.IsCompleted) { return }
        $script:nzPoll.Stop()
        try { $script:nzPs.EndInvoke($script:nzHandle) | Out-Null } catch {}
        $nazwa = ""; $tytuly = New-Object System.Collections.ArrayList
        foreach ($o in $script:nzOut) {
            $s = [string]$o
            if ($s.StartsWith("@@NAME@@")) { $nazwa = $s.Substring(8) }
            elseif ($s.StartsWith("@@ERR@@")) { }
            elseif (-not [string]::IsNullOrWhiteSpace($s)) { [void]$tytuly.Add($s) }
        }
        try { $script:nzPs.Dispose(); $script:nzRs.Dispose() } catch {}

        if ($tytuly.Count -eq 0 -and [string]::IsNullOrWhiteSpace($nazwa)) {
            $script:lblWykryto.Text = "Nie udalo sie odczytac playlisty (sprawdz link; przy 1. uruchomieniu kliknij Pobierz, aby doinstalowac yt-dlp)."
            return
        }
        if ([string]::IsNullOrWhiteSpace($nazwa)) { $nazwa = "(bez nazwy)" }
        $script:lblWykryto.Text = "Wykryta playlista:  $nazwa"
        $script:lblPiosenkiNag.Text = "PIOSENKI W PLAYLISCIE  -  $($tytuly.Count)"
        $script:tytuly = New-Object System.Collections.ArrayList
        foreach ($t in $tytuly) { [void]$script:tytuly.Add([string]$t) }
        $script:lstUtwory.Items.Clear()
        for ($i = 0; $i -lt $script:tytuly.Count; $i++) {
            [void]$script:lstUtwory.Items.Add("")
            Set-ItemStan $i 'pending' 0
        }
    })
    $script:nzPoll.Start()
}

$script:debounce = New-Object System.Windows.Threading.DispatcherTimer
$script:debounce.Interval = [TimeSpan]::FromMilliseconds(700)
$script:debounce.Add_Tick({ $script:debounce.Stop(); Fetch-Playlista })
$txtPlaylist.Add_TextChanged({ $script:debounce.Stop(); $script:debounce.Start() })

# ---------- Pobieranie ----------
$script:btnPobierz.Add_Click({
    $playlist = $txtPlaylist.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($playlist)) {
        [System.Windows.MessageBox]::Show("Wklej link do playlisty.", "Brak linku") | Out-Null; return
    }
    $katalog = $txtKatalog.Text.Trim()
    $nazwa   = $txtNazwa.Text.Trim()
    $dziel   = [bool]$rbCD.IsChecked
    if ($cmbTryb.SelectedIndex -eq 1) { $tryb = "czas" } else { $tryb = "rozmiar" }
    $limit = 0; [void][int]::TryParse($txtLimit.Text, [ref]$limit)
    if ($limit -le 0) { if ($tryb -eq "czas") { $limit = 80 } else { $limit = 650 } }
    $format = ($cmbFormat.SelectedItem.Content).ToString()
    $jakosc = (($cmbJakosc.SelectedItem.Content).ToString() -split ' ')[0]
    $dopelnij = [bool]($cmbDopelnij.SelectedIndex -eq 0)

    $script:txtLog.Clear()
    $script:btnPobierz.IsEnabled = $false
    $script:lblStatus.Text = "Pracuje..."
    $script:curItem = 0; $script:total = 0; $script:lastKey = ""
    $script:pb.Value = 0; $script:lblProcent.Text = "0%"; $script:lblPostep.Text = "Pobieranie..."
    if ($script:tytuly -and $script:tytuly.Count -eq $script:lstUtwory.Items.Count) {
        for ($i = 0; $i -lt $script:lstUtwory.Items.Count; $i++) { Set-ItemStan $i 'pending' 0 }
    }

    $script:rs = [runspacefactory]::CreateRunspace(); $script:rs.ApartmentState = "STA"; $script:rs.Open()
    $script:ps = [powershell]::Create(); $script:ps.Runspace = $script:rs
    [void]$script:ps.AddScript({
        param($rdzenPath, $Playlist, $Katalog, $Nazwa, $Dziel, $Tryb, $Limit, $Format, $Jakosc, $Dopelnij)
        try {
            . $rdzenPath
            if ($Tryb -eq "czas") {
                Invoke-PobierzMuzyke -Playlist $Playlist -Katalog $Katalog -NazwaFolderu $Nazwa -DzielNaPlyty $Dziel -Tryb $Tryb -LimitMin $Limit -Format $Format -Jakosc $Jakosc -DopelniajOstatnia $Dopelnij
            } else {
                Invoke-PobierzMuzyke -Playlist $Playlist -Katalog $Katalog -NazwaFolderu $Nazwa -DzielNaPlyty $Dziel -Tryb $Tryb -LimitMB $Limit -Format $Format -Jakosc $Jakosc -DopelniajOstatnia $Dopelnij
            }
        } catch { Write-Output ("[!] BLAD: " + $_.Exception.Message) }
    })
    [void]$script:ps.AddParameters(@{
        rdzenPath = $rdzenPath; Playlist = $playlist; Katalog = $katalog; Nazwa = $nazwa
        Dziel = $dziel; Tryb = $tryb; Limit = $limit; Format = $format; Jakosc = $jakosc; Dopelnij = $dopelnij
    })

    $script:out = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $script:idx = 0
    $wejscie = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $script:handle = $script:ps.BeginInvoke($wejscie, $script:out)

    $script:timer = New-Object System.Windows.Threading.DispatcherTimer
    $script:timer.Interval = [TimeSpan]::FromMilliseconds(200)
    $script:timer.Add_Tick({
        while ($script:idx -lt $script:out.Count) {
            $line = [string]$script:out[$script:idx]; $script:idx++

            $mi = [regex]::Match($line, 'item\s+(\d+)\s+of\s+(\d+)')
            if ($mi.Success) {
                $newN = [int]$mi.Groups[1].Value; $script:total = [int]$mi.Groups[2].Value
                for ($k = 0; $k -lt $newN - 1; $k++) { Set-ItemStan $k 'done' 0 }
                $script:curItem = $newN
                Set-ItemStan ($newN - 1) 'cur' 0
                $script:pb.Value = 0; $script:lastKey = ""
                Dodaj-Log $line
                continue
            }

            $mp = [regex]::Match($line, '(\d+(?:\.\d+)?)%')
            if ($mp.Success) {
                $pct = [double]$mp.Groups[1].Value
                if ($pct -lt 0) { $pct = 0 }; if ($pct -gt 100) { $pct = 100 }
                $ipct = [int]$pct
                $key = "$($script:curItem):$ipct"
                if ($key -ne $script:lastKey) {
                    $script:lastKey = $key
                    $script:pb.Value = $pct
                    $script:lblProcent.Text = "$ipct%"
                    if ($script:total -gt 0) {
                        $ov = [int]((($script:curItem - 1) + $pct / 100.0) / $script:total * 100.0)
                        $script:lblPostep.Text = "Utwor $($script:curItem) z $($script:total)  -  lacznie $ov%"
                    } else {
                        $script:lblPostep.Text = "Pobieranie..."
                    }
                    if ($script:curItem -gt 0) {
                        if ($pct -ge 100) { Set-ItemStan ($script:curItem - 1) 'done' 0 }
                        else { Set-ItemStan ($script:curItem - 1) 'cur' $ipct }
                    }
                }
                if ($pct -ge 100) { Dodaj-Log $line }
                continue
            }

            Dodaj-Log $line
        }
        if ($script:handle.IsCompleted) {
            $script:timer.Stop()
            try { $script:ps.EndInvoke($script:handle) | Out-Null } catch {}
            $script:ps.Dispose(); $script:rs.Dispose()
            for ($k = 0; $k -lt $script:curItem; $k++) { Set-ItemStan $k 'done' 0 }
            $script:pb.Value = 100; $script:lblProcent.Text = "100%"
            if ($script:total -gt 0) { $script:lblPostep.Text = "Zakonczono ($($script:total) utw.)" } else { $script:lblPostep.Text = "Zakonczono" }
            $script:btnPobierz.IsEnabled = $true
            $script:lblStatus.Text = "Zakonczono."
        }
    })
    $script:timer.Start()
})

# ---------- Wypalanie na CD ----------
$btnWypalPrzegladaj.Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = "Wybierz folder z utworami (CD_xx lub AUDIO_xx)"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $txtWypalFolder.Text = $dlg.SelectedPath }
})

$script:btnWypal.Add_Click({
    $folder = $txtWypalFolder.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($folder) -or -not (Test-Path $folder)) {
        [System.Windows.MessageBox]::Show("Wskaz istniejacy folder z utworami (CD_xx lub AUDIO_xx).", "Brak folderu") | Out-Null
        return
    }
    $audio = ($cmbWypalTryb.SelectedIndex -eq 0)
    if ($audio) { $opis = "Audio CD (dla odtwarzaczy)" } else { $opis = "plyte z danymi / MP3" }
    $odp = [System.Windows.MessageBox]::Show(
        "Wypalic zawartosc folderu:`n$folder`n`njako $opis ?`n`nWloz czysta plyte CD-R do nagrywarki.",
        "Wypalanie", [System.Windows.MessageBoxButton]::OKCancel, [System.Windows.MessageBoxImage]::Question)
    if ($odp -ne [System.Windows.MessageBoxResult]::OK) { return }

    $script:txtLog.Clear()
    $script:btnWypal.IsEnabled = $false
    $script:btnPobierz.IsEnabled = $false
    $script:lblStatus.Text = "Wypalanie..."
    $script:pb.Value = 0; $script:lblProcent.Text = "0%"; $script:lblPostep.Text = "Wypalanie..."

    $script:bRs = [runspacefactory]::CreateRunspace(); $script:bRs.ApartmentState = "STA"; $script:bRs.Open()
    $script:bPs = [powershell]::Create(); $script:bPs.Runspace = $script:bRs
    [void]$script:bPs.AddScript({
        param($wypalPath, $Folder, $Audio)
        try {
            . $wypalPath
            if ($Audio) {
                Invoke-WypalAudio $Folder
            } else {
                $nazwa = (Split-Path $Folder -Leaf) -replace '[^A-Za-z0-9_]', '_'
                if ($nazwa.Length -gt 16) { $nazwa = $nazwa.Substring(0, 16) }
                Invoke-WypalDane $Folder $nazwa
            }
        } catch { Write-Output ("BLAD WYPALANIA: " + $_.Exception.Message) }
    })
    [void]$script:bPs.AddParameters(@{ wypalPath = $wypalPath; Folder = $folder; Audio = $audio })

    $script:bOut = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $script:bIdx = 0
    $bIn = New-Object 'System.Management.Automation.PSDataCollection[psobject]'
    $script:bHandle = $script:bPs.BeginInvoke($bIn, $script:bOut)

    $script:bTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:bTimer.Interval = [TimeSpan]::FromMilliseconds(200)
    $script:bTimer.Add_Tick({
        while ($script:bIdx -lt $script:bOut.Count) {
            $line = [string]$script:bOut[$script:bIdx]; $script:bIdx++
            $mp = [regex]::Match($line, '^##PROG##\s+(\d+)\s+(\d+)')
            if ($mp.Success) {
                $n = [int]$mp.Groups[1].Value; $m = [int]$mp.Groups[2].Value
                if ($m -gt 0) { $ov = [int]($n / $m * 100) } else { $ov = 0 }
                $script:pb.Value = $ov; $script:lblProcent.Text = "$ov%"
                $script:lblPostep.Text = "Wypalanie: utwor $n z $m"
            } else {
                Dodaj-Log $line
            }
        }
        if ($script:bHandle.IsCompleted) {
            $script:bTimer.Stop()
            try { $script:bPs.EndInvoke($script:bHandle) | Out-Null } catch {}
            $script:bPs.Dispose(); $script:bRs.Dispose()
            $script:pb.Value = 100; $script:lblProcent.Text = "100%"; $script:lblPostep.Text = "Zakonczono wypalanie"
            $script:btnWypal.IsEnabled = $true
            $script:btnPobierz.IsEnabled = $true
            $script:lblStatus.Text = "Zakonczono."
        }
    })
    $script:bTimer.Start()
})

# Okno bez systemowej belki: przeciaganie za naglowek + wlasne przyciski
$pasekTytulu = $win.FindName("pasekTytulu")
if ($pasekTytulu) { $pasekTytulu.Add_MouseLeftButtonDown({ try { $win.DragMove() } catch {} }) }
$btnZamknij = $win.FindName("btnZamknij")
if ($btnZamknij) { $btnZamknij.Add_Click({ $win.Close() }) }
$btnMinimalizuj = $win.FindName("btnMinimalizuj")
if ($btnMinimalizuj) { $btnMinimalizuj.Add_Click({ $win.WindowState = [System.Windows.WindowState]::Minimized }) }

$win.ShowDialog() | Out-Null
