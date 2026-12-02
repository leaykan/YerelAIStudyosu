# Yerel AI Stüdyosu - Ağ kalkanı (Windows Güvenlik Duvarı)
#
# Uygulamanın app\ klasöründeki bütün motorların (Python, llama.cpp, stable-diffusion.cpp, whisper.cpp, Piper...)
# internete ÇIKIŞINI engeller. Yalnızca uygulamanın sunucusu (node.exe: web araması, model indirme, güncelleme) ve
# paket kurulumunda kullanılan Python kopyası (python-kurulum.exe) hariç tutulur.
#
#   -Islem Kur     : (yönetici) bu betiği korumalı %ProgramData%\YerelAIStudyosu klasörüne kopyalar, kuralları ekler ve
#                    kuralları 10 dakikada bir ve her açılışta kendiliğinden güncelleyen SYSTEM görevini kaydeder.
#                    Böylece sonradan inen yeni motorlar da kimse bir şey yapmadan korunur.
#   -Islem Esitle  : (görev) app\ altındaki yeni .exe'ler için kural ekler.
#   -Islem Kaldir  : (yönetici) görevi ve kuralları kaldırır (uygulamayı silerken).
#   -Islem Kapat   : (yönetici) kuralları devre dışı bırakır; görev onları yeniden açmaz (kalkan "kapalı" kalır).
#   -Islem Ac      : (yönetici) kuralları yeniden etkinleştirir.
#   -Islem Izin    : (yönetici) -Program ile verilen programın internete çıkmasına izin verir: kuralı kaldırılır, program
#                    korumalı izin listesine (özetiyle) yazılır; gözcü de onu durdurmaz. Program dosyası değişirse izin geçmez.
#   -Islem IzinKaldir : (yönetici) izni geri alır; kural yeniden eklenir.
#
# Görevin çalıştırdığı kopya yalnızca Yöneticiler ve SYSTEM tarafından değiştirilebilir (uygulama klasöründeki bir
# dosyayı değiştiren kötü niyetli bir kod, SYSTEM yetkisiyle çalışan bu görevi ele geçiremez).
param(
    [ValidateSet('Kur', 'Esitle', 'Kaldir', 'Kapat', 'Ac', 'Izin', 'IzinKaldir')][string]$Islem = 'Esitle',
    [Parameter(Mandatory = $true)][string]$Kok,
    [string]$Sonuc = '',
    [string]$Program = '',
    [string]$Aciklama = ''
)
$ErrorActionPreference = 'Stop'

function Ozet([string]$s) {
    $sha = [Security.Cryptography.SHA256]::Create()
    return (($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($s.ToLowerInvariant())) | ForEach-Object { $_.ToString('x2') }) -join '')
}
function SonucYaz([string]$m) { if ($Sonuc) { Set-Content -LiteralPath $Sonuc -Value $m -Encoding UTF8 } }

$Kok = [IO.Path]::GetFullPath($Kok.Trim('"')).TrimEnd('\')
$kimlik = (Ozet $Kok).Substring(0, 8)
$grup = "YerelAIStudyosuKalkani-$kimlik"
$gorev = "YerelAIStudyosu Ag Kalkani $kimlik"
$guvenliKlasor = Join-Path $env:ProgramData 'YerelAIStudyosu'
$guvenliBetik = Join-Path $guvenliKlasor 'ag-kalkani.ps1'

$isaretYolu = Join-Path $guvenliKlasor "kalkan-$kimlik.json"
$izinYolu = Join-Path $guvenliKlasor "izinli-$kimlik.json"
function IzinleriOku {
    # Windows PowerShell 5.1 diziyi tek nesne olarak verir; değişkene alıp borudan geçirerek öğelere açılır
    try { $v = Get-Content -LiteralPath $izinYolu -Raw -ErrorAction Stop | ConvertFrom-Json; return @($v | ForEach-Object { $_ } | Where-Object { $_ }) } catch { return @() }
}
function IzinleriYaz($liste) {
    Set-Content -LiteralPath $izinYolu -Value (ConvertTo-Json -InputObject @($liste) -Compress -Depth 3) -Encoding UTF8
}
# Korumalı klasör: sahibi Yöneticiler; Yöneticiler ve SYSTEM tam yetkili, Kullanıcılar yalnızca okur/çalıştırır.
# Klasör önceden başka biri tarafından oluşturulmuş olsa bile sahiplik ve izinler sıfırlanır.
function GuvenliKlasorHazirla {
    New-Item -ItemType Directory -Force -Path $guvenliKlasor | Out-Null
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetOwner((New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544'))
    $acl.SetAccessRuleProtection($true, $false)
    $miras = [Security.AccessControl.InheritanceFlags]'ContainerInherit, ObjectInherit'
    $yayilim = [Security.AccessControl.PropagationFlags]::None
    foreach ($hak in @(@('S-1-5-32-544', 'FullControl'), @('S-1-5-18', 'FullControl'), @('S-1-5-32-545', 'ReadAndExecute'))) {
        $sid = New-Object Security.Principal.SecurityIdentifier $hak[0]
        $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule($sid, $hak[1], $miras, $yayilim, 'Allow')))
    }
    Set-Acl -LiteralPath $guvenliKlasor -AclObject $acl
    # İçerideki dosyalar da aynı izinleri miras alsın (önceden yazılmış dosyalardaki açık izinler kaldırılır)
    Get-ChildItem -LiteralPath $guvenliKlasor -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $d = Get-Acl -LiteralPath $_.FullName
        $d.SetOwner((New-Object Security.Principal.SecurityIdentifier 'S-1-5-32-544'))
        $d.SetAccessRuleProtection($false, $false)
        foreach ($k in @($d.Access | Where-Object { -not $_.IsInherited })) { [void]$d.RemoveAccessRuleSpecific($k) }
        Set-Acl -LiteralPath $_.FullName -AclObject $d
    }
}
function KendiniKopyala {
    # SYSTEM görevi korumalı kopyayı çalıştırır; izin listesini bilen güncel sürüm orada olmalı
    if ($PSCommandPath -and (Test-Path -LiteralPath $guvenliKlasor) -and ([IO.Path]::GetFullPath($PSCommandPath) -ne [IO.Path]::GetFullPath($guvenliBetik))) {
        Copy-Item -LiteralPath $PSCommandPath -Destination $guvenliBetik -Force
    }
}
function KapaliMi {
    try { $i = Get-Content -LiteralPath $isaretYolu -Raw -ErrorAction Stop | ConvertFrom-Json; return [bool]$i.kapali } catch { return $false }
}
function IsaretYaz([bool]$kapali) {
    if (-not (Test-Path -LiteralPath $guvenliKlasor)) { return }
    $etkin = @(Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | Where-Object { "$($_.Enabled)" -eq 'True' }).Count
    $isaret = @{ kimlik = $kimlik; kok = $Kok; sonEsitleme = (Get-Date).ToUniversalTime().ToString('o'); kural = $etkin; kapali = $kapali
        gorev = [bool](Get-ScheduledTask -TaskName $gorev -ErrorAction SilentlyContinue)
        duvarAcik = (@(Get-NetFirewallProfile -ErrorAction SilentlyContinue | Where-Object { "$($_.Enabled)" -eq 'True' }).Count -gt 0) }
    Set-Content -LiteralPath $isaretYolu -Value ($isaret | ConvertTo-Json -Compress) -Encoding UTF8
}
function Esitle {
    $kapali = KapaliMi
    $app = Join-Path $Kok 'app'
    $haric = @((Join-Path $app 'tools\node-win\node.exe'), (Join-Path $app 'tools\python-win\python-kurulum.exe')) | ForEach-Object { $_.ToLowerInvariant() }
    # Henüz inmemiş olsa da bilinen motor yolları baştan kurala bağlanır
    $bilinen = @('tools\python-win\python.exe', 'tools\python-win\pythonw.exe') | ForEach-Object { Join-Path $app $_ }
    $bulunan = @()
    if (Test-Path -LiteralPath $app) {
        $bulunan = @(Get-ChildItem -LiteralPath $app -Recurse -Filter '*.exe' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\(node_modules|kullanicilar|outputs|tts-outputs|chat-history|frontend|dist)\\' } |
            ForEach-Object { $_.FullName })
    }
    # Yöneticinin izin verdiği programlar (dosya özeti hâlâ aynıysa) kural almaz
    $izinli = @{}
    foreach ($i in (IzinleriOku)) {
        if ($i.program -and (Test-Path -LiteralPath $i.program)) {
            $h = (Get-FileHash -LiteralPath $i.program -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($h -eq "$($i.sha256)".ToLowerInvariant()) { $izinli[([IO.Path]::GetFullPath($i.program)).ToLowerInvariant()] = $true }
        }
    }
    $hedef = @(@($bulunan) + @($bilinen) | Where-Object { $_ -and ($haric -notcontains $_.ToLowerInvariant()) -and -not $izinli.ContainsKey($_.ToLowerInvariant()) } | Sort-Object -Unique)
    $mevcut = @{}
    Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | ForEach-Object {
        $f = $_ | Get-NetFirewallApplicationFilter
        if ($f.Program) {
            if ($izinli.ContainsKey($f.Program.ToLowerInvariant())) { $_ | Remove-NetFirewallRule }
            else { $mevcut[$f.Program.ToLowerInvariant()] = $true }
        }
    }
    $eklenen = 0
    foreach ($p in $hedef) {
        if (-not $mevcut.ContainsKey($p.ToLowerInvariant())) {
            $kural = New-NetFirewallRule -DisplayName "Yerel AI Studyosu - motor internet engeli ($kimlik)" -Group $grup -Direction Outbound -Action Block -Program $p -Profile Any
            if ($kapali) { $kural | Disable-NetFirewallRule }
            $eklenen++
        }
    }
    IsaretYaz $kapali
    return $eklenen
}

try {
    if ($Islem -eq 'Kaldir') {
        Unregister-ScheduledTask -TaskName $gorev -Confirm:$false -ErrorAction SilentlyContinue
        Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | Remove-NetFirewallRule
        Remove-Item -LiteralPath (Join-Path $guvenliKlasor "kalkan-$kimlik.json") -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $izinYolu -Force -ErrorAction SilentlyContinue
        SonucYaz 'tamam kaldirildi'
        exit 0
    }
    if ($Islem -eq 'Izin' -or $Islem -eq 'IzinKaldir') {
        if (-not $Program) { throw 'Program belirtilmedi.' }
        $Program = [IO.Path]::GetFullPath($Program.Trim('"'))
        $liste = @(IzinleriOku | Where-Object { $_.program -and ([IO.Path]::GetFullPath($_.program)).ToLowerInvariant() -ne $Program.ToLowerInvariant() })
        if ($Islem -eq 'Izin') {
            if (-not (Test-Path -LiteralPath $Program -PathType Leaf)) { throw "Program bulunamadı: $Program" }
            $h = (Get-FileHash -LiteralPath $Program -Algorithm SHA256).Hash.ToLowerInvariant()
            $liste += [pscustomobject]@{ program = $Program; sha256 = $h; tarih = (Get-Date).ToUniversalTime().ToString('o'); aciklama = $Aciklama }
        }
        GuvenliKlasorHazirla
        IzinleriYaz $liste
        KendiniKopyala
        $n = Esitle
        SonucYaz "tamam izin $n"
        exit 0
    }
    if ($Islem -eq 'Kapat') {
        Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | Disable-NetFirewallRule
        IsaretYaz $true
        SonucYaz 'tamam kapatildi'
        exit 0
    }
    if ($Islem -eq 'Ac') {
        Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | Enable-NetFirewallRule
        IsaretYaz $false
        $n = Esitle
        SonucYaz "tamam acildi $n"
        exit 0
    }
    if ($Islem -eq 'Kur') {
        GuvenliKlasorHazirla
        if ($PSCommandPath -and ([IO.Path]::GetFullPath($PSCommandPath) -ne [IO.Path]::GetFullPath($guvenliBetik))) {
            Copy-Item -LiteralPath $PSCommandPath -Destination $guvenliBetik -Force
        }
        $arg = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$guvenliBetik`" -Islem Esitle -Kok `"$Kok`""
        $eylem = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
        $t1 = New-ScheduledTaskTrigger -AtStartup
        $t2 = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(1)) -RepetitionInterval (New-TimeSpan -Minutes 10) -RepetitionDuration (New-TimeSpan -Days 3650)
        $kim = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $ayar = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
        Register-ScheduledTask -TaskName $gorev -Action $eylem -Trigger @($t1, $t2) -Principal $kim -Settings $ayar -Description "Yerel AI Studyosu ($Kok): motorlarin internete cikisini engelleyen guvenlik duvari kurallarini gunceller." -Force | Out-Null
    }
    if ($Islem -eq 'Kur') { Get-NetFirewallRule -Group $grup -ErrorAction SilentlyContinue | Enable-NetFirewallRule; IsaretYaz $false }
    $n = Esitle
    SonucYaz "tamam $n"
    exit 0
} catch {
    SonucYaz ("hata " + $_.Exception.Message)
    exit 1
}
