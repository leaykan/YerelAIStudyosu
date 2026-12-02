<# :
@echo off
rem ==========================================================================
rem  Yerel AI Studyosu - Kurulum (tek dosya: once Windows komut istemi, sonra PowerShell)
rem  Bu dosyayi indirip cift tiklayin. Uygulamanin son surumunu GitHub'dan indirir,
rem  ozetini (SHA256) dogrular, secilen yere acar ve windows.bat ile ilk kurulumu baslatir.
rem  Yonetici izni gerekmez; bilgisayara program kurulmaz, her sey secilen klasordedir.
rem
rem  Yerel paket (internetsiz / test kurulumu): bu dosyanin yaninda YerelAIStudyosu-*.zip
rem  ve SHA256SUMS.txt varsa indirme yerine onlar kullanilir. Zip'in yolu ilk arguman olarak
rem  da verilebilir (zip'i bu dosyanin uzerine surukleyip birakmak ayni isi yapar):
rem      Kurulum.bat "<zip dosyasinin tam yolu>"
rem ==========================================================================
setlocal
chcp 65001 >nul
title Yerel AI Studyosu - Kurulum
set "YAS_KURULUM_BAT=%~f0"
set "YAS_YEREL_PAKET=%~1"
set "YAS_KURULUM_PS1=%TEMP%\YerelAIStudyosu-kurulum-%RANDOM%%RANDOM%.ps1"
rem PowerShell 5.1 BOM'suz dosyayi ANSI okur; Turkce metinler bozulmasin diye UTF-8 (BOM'lu) kopya calistirilir
powershell -NoProfile -ExecutionPolicy Bypass -Command "[IO.File]::WriteAllText($env:YAS_KURULUM_PS1, [IO.File]::ReadAllText($env:YAS_KURULUM_BAT, [Text.Encoding]::UTF8), (New-Object Text.UTF8Encoding $true))"
if errorlevel 1 (
    echo.
    echo  [HATA] PowerShell calistirilamadi. Windows 10 veya 11 gereklidir.
    pause
    exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%YAS_KURULUM_PS1%"
set "YAS_KOD=%ERRORLEVEL%"
del "%YAS_KURULUM_PS1%" >nul 2>nul
if not "%YAS_KOD%"=="0" pause
exit /b %YAS_KOD%
#>

# ============================================================================
# PowerShell bölümü (Windows PowerShell 5.1 ile uyumlu)
# ============================================================================
$ErrorActionPreference = 'Stop'

# --- Ayarlar ---------------------------------------------------------------
# GitHub deposu (sahip/ad). Depo taşınırsa ya da çatallanırsa yalnızca bu satır değişir.
# >>> YAYINDAN ÖNCE DOLDURULACAK: depo sahibi henüz belirlenmedi; 'HESAP' yer tutucudur. <<<
# Yer tutucu dururken scripts/yayin/disa-aktar.cjs yayın paketi üretmez (yalnızca --deneme ile yerel deneme paketi);
# yayında "--depo <sahip>/YerelAIStudyosu" verilirse bu satır yalnızca dışa aktarılan kopyada doldurulur.
$Repo = 'leaykan/YerelAIStudyosu'
$RepoYerTutucu = ($Repo -like 'HESAP/*')
$RepoDegisti = $false
if ($env:YAS_REPO -and $env:YAS_REPO -ne $Repo) { $Repo = $env:YAS_REPO; $RepoDegisti = $true }
$PaketOneki = 'YerelAIStudyosu'          # sürüm paketlerinin adı: YerelAIStudyosu-<sürüm>.zip
# Sürüm imzası: SHA256SUMS.txt, geliştiricinin özel anahtarıyla imzalanır (SHA256SUMS.txt.sig). Aşağıdaki AÇIK anahtar
# imzayı doğrular; GitHub hesabı ele geçirilse bile imzasız ya da sahte imzalı paket sorulmadan kurulmaz.
# Değerleri "node scripts/yayin/imza.cjs gom <açık anahtar>" yazar; boşsa imza denetimi yapılmaz.
$ImzaModulus = 'tSoNz4dC1zHbmvRNab+yJ2mefwOk5vPc9eqLh3k7YZT1nyoyrAzrrkhl3QYnRP4OyB9lWfk72YpSY+SBJLHp2bnppSGB42uFIY6JqvNbrzhBl3TfQ7nrD7iNR/cYj/MN8zUqzMo0RRg2FEzt6qaLcGmdJsnJusRoXkItS/9XMCI7dU81QboSLEFrFUozNI21VU3ESCJ9D0J3k3QNJ4UDJ15zTZu7gQoLhLQIoVkzRukgD233cojXFYIewzSuzZBFdimBZrYj4RLKbxVq/CdGjXlGJnGKzxiUefkqVl5BU/HLXeySw1Dj0joNLD4wrJpYdwEsUvuEQCJQLhcsC+EBxx9FOUMLHn35UsUu/Mgsc2TYdHoOfWA6QbyhFORW4N2HJWWd5c32Lz8kL0y2widnNigIODrunvNAteQoJOe6cUaPDFk5fn4dwrfXM0jdjdUPAEVudLWQ6J/sj+nqN+d2Oa8Mah9wLM/nqE7i0mMXH6YOv9FueaTNXuFJnoDOd05l'
$ImzaUs = 'AQAB'
$ImzaParmakIzi = 'E6FE F1B0 583F 00E8 588D D422 6E02 2FDA'
$VarsayilanKlasorAdi = 'YerelAIStudyosu' # kurulum klasörünün önerilen adı (kullanıcı değiştirebilir)
$EnAzBosGB = 3        # uygulama + motorlar (modeller hariç)
$OnerilenBosGB = 25   # başlangıç modelleriyle birlikte rahat kullanım

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
try {
    $tls12 = [Enum]::ToObject([Net.SecurityProtocolType], 3072)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor $tls12
} catch {}

function Yaz   { param([string]$m, [string]$renk = 'Gray') Write-Host $m -ForegroundColor $renk }
function Tamam { param([string]$m) Write-Host "   OK  $m" -ForegroundColor Green }
function Bilgi { param([string]$m) Write-Host "   >>  $m" -ForegroundColor Cyan }
function Uyari { param([string]$m) Write-Host "   !!  $m" -ForegroundColor Yellow }
function Hata  { param([string]$m) Write-Host "   XX  $m" -ForegroundColor Red }

# Uygulama içinden güncelleme (Ayarlar > Uygulama güncellemesi) bu dosyayı soru sormayan kipte çalıştırır:
#   YAS_GUNCELLE_HEDEF = güncellenecek kurulum klasörü, YAS_SESSIZ = 1 (her soruya varsayılan yanıt),
#   YAS_BEKLE_PID = dosyalar değişmeden önce kapanması beklenen uygulama süreci
$Sessiz = ($env:YAS_SESSIZ -eq '1')
function Sor {
    param([string]$Soru, [string]$Varsayilan = '')
    if ($Sessiz) { Write-Host "  $Soru [$Varsayilan] (otomatik)"; return $Varsayilan }
    $ek = ''
    if ($Varsayilan -ne '') { $ek = " [$Varsayilan]" }
    $c = Read-Host "  $Soru$ek"
    if ([string]::IsNullOrWhiteSpace($c)) { return $Varsayilan }
    return $c.Trim()
}

function EvetMi {
    param([string]$Soru, [bool]$Varsayilan = $true)
    $v = 'h'
    if ($Varsayilan) { $v = 'E' }
    $c = Sor "$Soru (E/H)" $v
    return ($c -match '^(e|evet|y|yes)$')
}

function GBYaz { param([double]$bayt) return ('{0:N1} GB' -f ($bayt / 1GB)) }

function BosAlan {
    param([string]$Yol)
    $kok = [IO.Path]::GetPathRoot($Yol)
    try { return (New-Object IO.DriveInfo($kok)) } catch { return $null }
}

# Klasör adı Windows'ta geçerli mi? Geçerliyse $null, değilse Türkçe hata metni döner.
function KlasorAdiHatasi {
    param([string]$Ad)
    if ([string]::IsNullOrWhiteSpace($Ad)) { return 'Klasör adı boş olamaz.' }
    if ($Ad.Length -gt 80) { return 'Klasör adı en fazla 80 karakter olabilir.' }
    if ($Ad -match '[\\/:*?"<>|\x00-\x1F]') { return 'Klasör adında şu karakterler kullanılamaz: \ / : * ? " < > |' }
    if ($Ad -match '^\s|[\s.]$') { return 'Klasör adı boşlukla başlayamaz, nokta ya da boşlukla bitemez.' }
    $govde = ($Ad -split '\.')[0].Trim()
    if ($govde -match '^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[0-9]|LPT[0-9])$') { return "'$Ad' Windows'ta ayrılmış bir addır; başka bir ad seçin." }
    return $null
}

# Tam klasör yolu geçerli mi? (sürücü harfiyle başlamalı; her parça geçerli bir klasör adı olmalı)
function YolHatasi {
    param([string]$Yol)
    if ([string]::IsNullOrWhiteSpace($Yol)) { return 'Bir klasör yolu yazın.' }
    if ($Yol -notmatch '^[A-Za-z]:\\') { return "Sürücü harfiyle başlayan tam bir yol yazın (ör. D:\$VarsayilanKlasorAdi). Ağ klasörleri desteklenmez." }
    $parcalar = @($Yol.Substring(3).Split('\') | Where-Object { $_ -ne '' })
    if ($parcalar.Count -eq 0) { return "Sürücünün köküne kurulamaz; bir klasör adı ekleyin (ör. D:\$VarsayilanKlasorAdi)." }
    foreach ($p in $parcalar) {
        $h = KlasorAdiHatasi $p
        if ($h) { return "'$p': $h" }
    }
    return $null
}

function AsciiDisiVar { param([string]$s) return ($s -match '[^\x20-\x7E]') }
# Türkçe harfleri İngilizce karşılığına çevirir (Türkçe klavyede Shift+i "İ" yazar; "AİStudyo" -> "AIStudyo")
function AsciiYap {
    param([string]$s)
    $kaynak = 'çÇğĞıİöÖşŞüÜâÂîÎûÛ'
    $hedef  = 'cCgGiIoOsSuUaAiIuU'
    $b = New-Object Text.StringBuilder
    foreach ($ch in $s.ToCharArray()) { $i = $kaynak.IndexOf($ch); if ($i -ge 0) { [void]$b.Append($hedef[$i]) } elseif ([int]$ch -ge 0x20 -and [int]$ch -le 0x7E) { [void]$b.Append($ch) } else { [void]$b.Append('_') } }
    return $b.ToString()
}

# Seçilen konumun altına klasör adı sorar (alt klasör de yazılabilir). Hayır denirse yeni ad sorar.
# Sorun konumun kendisindeyse boş döner (menüye dönülür).
function KonumSor {
    param([string]$Kok)
    if (AsciiDisiVar $Kok) {
        Yaz ''
        Uyari "Seçtiğiniz konumun yolunda Türkçe ya da İngilizce dışı karakter var: $Kok"
        Uyari 'Bazı yapay zekâ motorları böyle yollardaki dosyaları açamayabilir. Klasör adı İngilizce olsa da yol bu konumdan geçer.'
        if (-not (EvetMi 'Yine de bu konum kullanılsın mı? (Hayır: başka bir yer seçersiniz, ör. [2] D:\)' $false)) { return '' }
    }
    Yaz "  Klasör $Kok içinde oluşturulur. Alt klasör de yazabilirsiniz (ör. Uygulamalar\$VarsayilanKlasorAdi)."
    for ($deneme = 1; $deneme -le 5; $deneme++) {
        $ad = (Sor 'Klasör adı (yoksa oluşturulur)' $VarsayilanKlasorAdi).Trim('"').Trim().Trim('\')
        $parcalar = @($ad.Split('\') | Where-Object { $_ -ne '' })
        $h = $null
        if ($parcalar.Count -eq 0) { $h = 'Klasör adı boş olamaz.' }
        foreach ($p in $parcalar) { if (-not $h) { $ph = KlasorAdiHatasi $p; if ($ph) { $h = "'$p': $ph" } } }
        if ($h) { Hata $h; continue }
        $yol = [IO.Path]::GetFullPath([IO.Path]::Combine($Kok, ($parcalar -join '\')))
        if (AsciiDisiVar ($parcalar -join '\')) {
            Uyari "Klasör adında Türkçe ya da İngilizce dışı karakter var (ç, ğ, ı, İ, ö, ş, ü...): $yol"
            Uyari 'Bazı yapay zekâ motorları böyle yollardaki dosyaları açamayabilir. (Türkçe klavyede Shift+i büyük "İ" yazar.)'
            $oneri = AsciiYap ($parcalar -join '\')
            if (-not (KlasorAdiHatasi (Split-Path -Leaf $oneri)) -and (EvetMi "Bunun yerine '$oneri' kullanılsın mı? (Hayır: başka bir ad yazarsınız)" $true)) {
                return [IO.Path]::GetFullPath([IO.Path]::Combine($Kok, $oneri))
            }
            if (-not (EvetMi 'Yazdığınız adla kurulsun mu? (Hayır: başka bir ad yazarsınız)' $false)) { continue }
        }
        return $yol
    }
    return ''
}

function TamYolSor {
    for ($deneme = 1; $deneme -le 5; $deneme++) {
        $c = (Sor "Tam klasör yolu (ör. D:\$VarsayilanKlasorAdi)" '').Trim('"').Trim()
        $h = YolHatasi $c
        if ($h) { Hata $h; continue }
        $yol = [IO.Path]::GetFullPath($c)
        if (AsciiDisiVar $yol) {
            Uyari 'Bu yolda Türkçe ya da İngilizce dışı karakter var (ç, ğ, ı, İ, ö, ş, ü...). Bazı yapay zekâ motorları böyle yollardaki dosyaları açamayabilir.'
            if (-not (EvetMi 'Yine de bu yola kurulsun mu? (Hayır: başka bir yol yazarsınız)' $false)) { continue }
        }
        return $yol
    }
    return ''
}

# Sürücü seçtirir. $Tasinabilir: yalnızca USB / harici; değilse Windows sürücüsü dışındaki yerel sürücüler.
function SurucuSec {
    param([bool]$Tasinabilir)
    $sistem = $env:SystemDrive.TrimEnd('\').ToUpper()
    $liste = @()
    foreach ($d in (Get-CimInstance Win32_LogicalDisk -ErrorAction SilentlyContinue)) {
        $harf = ([string]$d.DeviceID).ToUpper()
        if (-not $d.Size) { continue }
        $usbMu = ($d.DriveType -eq 2)
        if ($d.DriveType -eq 3) {
            # Harici USB diskler Windows'ta "sabit disk" görünür; veri yolu USB ise taşınabilir say
            try {
                $bolum = Get-Partition -DriveLetter $harf.TrimEnd(':') -ErrorAction Stop
                $disk = $bolum | Get-Disk -ErrorAction Stop
                if ([string]$disk.BusType -eq 'USB') { $usbMu = $true }
            } catch {}
        }
        if ($Tasinabilir) { if ($usbMu -and $harf -ne $sistem) { $liste += $d } }
        elseif ($d.DriveType -eq 3 -and -not $usbMu -and $harf -ne $sistem) { $liste += $d }
    }
    if ($liste.Count -eq 0) {
        if ($Tasinabilir) { Hata 'Takılı bir USB bellek ya da harici disk bulunamadı. Sürücüyü takın ve yeniden seçin.' }
        else { Hata 'Windows sürücüsü dışında yerel bir sürücü bulunamadı. [1] ya da [4] ile seçin.' }
        return $null
    }
    Yaz ''
    if ($Tasinabilir) { Yaz '  Bulunan taşınabilir sürücüler:' White } else { Yaz '  Bulunan sürücüler:' White }
    $i = 0
    $onerilen = '1'
    foreach ($d in $liste) {
        $i++
        $etiket = [string]$d.VolumeName
        if (-not $etiket) { $etiket = '(adsız)' }
        $not = ''
        if ($batKlasoru -and $batKlasoru.ToUpper().StartsWith(([string]$d.DeviceID).ToUpper())) { $not = '  <- kurulum dosyası bu sürücüde'; $onerilen = "$i" }
        Yaz ("    [{0}] {1}  {2,-14} {3,-6}  boş {4} / {5}{6}" -f $i, $d.DeviceID, $etiket, $d.FileSystem, (GBYaz $d.FreeSpace), (GBYaz $d.Size), $not)
    }
    $s = Sor 'Hangi sürücü?' $onerilen
    $n = 0
    if (-not [int]::TryParse($s, [ref]$n) -or $n -lt 1 -or $n -gt $liste.Count) { Hata "Geçersiz seçim: $s"; return $null }
    return $liste[$n - 1]
}

function Indir {
    param([string]$Url, [string]$Hedef, [string]$Etiket)
    Bilgi "İndiriliyor: $Etiket"
    for ($deneme = 1; $deneme -le 3; $deneme++) {
        $yanit = $null; $akis = $null; $cikis = $null
        try {
            $istek = [Net.HttpWebRequest]::Create($Url)
            $istek.UserAgent = 'YerelAIStudyosu-Kurulum'
            $istek.Timeout = 300000
            $istek.ReadWriteTimeout = 300000
            $yanit = $istek.GetResponse()
            $toplam = [long]$yanit.ContentLength
            $akis = $yanit.GetResponseStream()
            $cikis = [IO.File]::Create($Hedef)
            $tampon = New-Object byte[] 65536
            $inen = [long]0
            $son = [DateTime]::Now
            while ($true) {
                $n = $akis.Read($tampon, 0, $tampon.Length)
                if ($n -le 0) { break }
                $cikis.Write($tampon, 0, $n)
                $inen += $n
                if (([DateTime]::Now - $son).TotalMilliseconds -ge 400) {
                    $son = [DateTime]::Now
                    if ($toplam -gt 0) {
                        $yuzde = [int](($inen / $toplam) * 100)
                        Write-Host -NoNewline ("`r      %{0,3}  {1:N1} / {2:N1} MB      " -f $yuzde, ($inen / 1MB), ($toplam / 1MB))
                    } else {
                        Write-Host -NoNewline ("`r      {0:N1} MB      " -f ($inen / 1MB))
                    }
                }
            }
            if ($toplam -gt 0 -and $inen -ne $toplam) { throw "İndirme yarıda kesildi ($inen / $toplam bayt)." }
            Write-Host ("`r      Tamamlandı: {0:N1} MB                    " -f ($inen / 1MB)) -ForegroundColor Green
            return
        } catch {
            Write-Host ''
            if ($deneme -lt 3) { Uyari "Deneme $deneme başarısız: $($_.Exception.Message). Yeniden deneniyor..."; Start-Sleep -Seconds (2 * $deneme) }
            else { throw "İndirilemedi: $($_.Exception.Message)" }
        } finally {
            if ($cikis) { $cikis.Close() }
            if ($akis) { $akis.Close() }
            if ($yanit) { $yanit.Close() }
        }
    }
}

function OzetBul {
    # SHA256SUMS.txt biçimi: "<64 hex>  <dosya adı>" (sha256sum çıktısı); tek satırlık .sha256 dosyaları da kabul edilir
    param([string]$Metin, [string]$DosyaAdi)
    foreach ($satir in ($Metin -split "`r?`n")) {
        $s = $satir.Trim()
        if ($s -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
            if ($Matches[2].Trim() -eq $DosyaAdi) { return $Matches[1].ToLower() }
        } elseif ($s -match '^([0-9a-fA-F]{64})$') {
            return $Matches[1].ToLower()
        }
    }
    return $null
}

# Klasördeki sürüm paketini bulur: SHA256SUMS.txt'de adı geçen en yeni zip, yoksa en yeni zip
function PaketAra {
    param([string]$Klasor)
    $zipler = @(Get-ChildItem -LiteralPath $Klasor -Filter "$PaketOneki*.zip" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($zipler.Count -eq 0) { return $null }
    $sums = Join-Path $Klasor 'SHA256SUMS.txt'
    if (Test-Path -LiteralPath $sums -PathType Leaf) {
        $metin = [IO.File]::ReadAllText($sums)
        foreach ($z in $zipler) {
            foreach ($satir in ($metin -split "`r?`n")) {
                if ($satir.Trim() -match '^[0-9a-fA-F]{64}\s+\*?(.+)$' -and $Matches[1].Trim() -eq $z.Name) { return $z }
            }
        }
    }
    return $zipler[0]
}

# SHA256SUMS.txt imzası gömülü açık anahtarla geçerli mi?
function ImzaGecerliMi {
    param([string]$OzetDosyasi, [string]$ImzaDosyasi)
    $p = New-Object System.Security.Cryptography.RSAParameters
    $p.Modulus = [Convert]::FromBase64String($ImzaModulus)
    $p.Exponent = [Convert]::FromBase64String($ImzaUs)
    $rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
    try {
        $rsa.ImportParameters($p)
        $veri = [IO.File]::ReadAllBytes($OzetDosyasi)
        $imza = [Convert]::FromBase64String(([IO.File]::ReadAllText($ImzaDosyasi)).Trim())
        return $rsa.VerifyData($veri, 'SHA256', $imza)
    } catch { return $false } finally { $rsa.Dispose() }
}
# İmzayı denetler: geçersizse kurulum durur; imza yoksa kullanıcıya sorulur (varsayılan: Hayır)
function ImzaDenetle {
    param([string]$OzetDosyasi, [string]$ImzaDosyasi)
    if (-not $ImzaModulus) { return }
    if (-not $ImzaDosyasi -or -not (Test-Path -LiteralPath $ImzaDosyasi -PathType Leaf)) {
        Uyari 'Bu sürüm İMZALI DEĞİL (SHA256SUMS.txt.sig yok). İmza, paketin gerçekten geliştiriciden geldiğini kanıtlar.'
        Uyari 'İmzasız bir paket, GitHub hesabı ele geçirilmiş birinin yüklediği sahte bir sürüm olabilir.'
        if (-not (EvetMi 'İmzasız paketle devam edilsin mi?' $false)) { throw 'Kurulum iptal edildi.' }
        return
    }
    if (-not (ImzaGecerliMi $OzetDosyasi $ImzaDosyasi)) {
        throw "Sürüm imzası GEÇERSİZ! Paket geliştiricinin anahtarıyla imzalanmamış ya da özet dosyası değiştirilmiş. Kurulum durduruldu; bu paketi kullanmayın."
    }
    Tamam "Sürüm imzası doğrulandı (anahtar parmak izi: $ImzaParmakIzi)."
}

# Paketin SHA256 özetini doğrular. Özet yoksa kullanıcıya sorar (varsayılan: Hayır).
function PaketDogrula {
    param([string]$ZipYolu, [string]$Beklenen, [string]$Kaynak)
    $gercek = (Get-FileHash -LiteralPath $ZipYolu -Algorithm SHA256).Hash.ToLower()
    if ($Beklenen) {
        if ($gercek -ne $Beklenen) {
            Remove-Item -LiteralPath $ZipYolu -Force -ErrorAction SilentlyContinue
            throw "Paketin özeti uyuşmuyor! Beklenen $Beklenen, paketin özeti $gercek. Dosya bozuk ya da değiştirilmiş olabilir; kurulum durduruldu."
        }
        Tamam "SHA256 doğrulandı ($Kaynak)."
    } else {
        Uyari "Doğrulama özeti bulunamadı; paket doğrulanmadan kurulacak. SHA256: $gercek"
        Uyari 'Doğrulanmamış bir paket bilgisayarınızda program çalıştırabilir. Emin değilseniz Enter''a basıp iptal edin ve paketi yalnızca resmî sürüm sayfasından indirin.'
        if (-not (EvetMi 'Doğrulanmamış paketle devam edilsin mi?' $false)) { throw 'Kurulum iptal edildi.' }
    }
}

# Paketin içindeki VERSION dosyasını okur (yoksa boş döner)
function ZipSurumu {
    param([string]$ZipYolu)
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $z = [IO.Compression.ZipFile]::OpenRead($ZipYolu)
        try {
            foreach ($g in $z.Entries) {
                if ($g.FullName -match '^([^/\\]+[/\\])?VERSION$' -and $g.Length -lt 200) {
                    $okuyucu = New-Object IO.StreamReader($g.Open())
                    try { $s = $okuyucu.ReadToEnd().Trim() } finally { $okuyucu.Close() }
                    if ($s -match '^[0-9A-Za-z][0-9A-Za-z._+-]{0,40}$') { return $s }
                }
            }
        } finally { $z.Dispose() }
    } catch {}
    return ''
}

function Kisayol {
    param([string]$Konum, [string]$Hedef, [string]$Calisma, [string]$Aciklama)
    $kabuk = New-Object -ComObject WScript.Shell
    $k = $kabuk.CreateShortcut($Konum)
    $k.TargetPath = $Hedef
    $k.WorkingDirectory = $Calisma
    $k.Description = $Aciklama
    $k.IconLocation = "$env:SystemRoot\System32\shell32.dll,43"
    $k.Save()
}

function KisayolHedefi {
    param([string]$Konum)
    try { return [string]((New-Object -ComObject WScript.Shell).CreateShortcut($Konum).TargetPath) } catch { return '' }
}

# ============================================================================
Clear-Host
Yaz ''
Yaz '  ============================================================' Cyan
Yaz '    Yerel AI Stüdyosu  |  Kurulum' Cyan
Yaz '    Türkçe öncelikli, tamamen yerel yapay zekâ stüdyosu' DarkCyan
Yaz '    DD:YZ "Sansürsüz Lokal AI Stüdyosu" tabanlı (MIT)' DarkCyan
Yaz '  ============================================================' Cyan
Yaz ''
Yaz '  Bu sihirbaz uygulamanın son sürümünü GitHub''dan (ya da yanındaki yerel paketten)'
Yaz '  alıp seçtiğiniz klasöre kurar. Yönetici izni gerekmez. Modeller şimdi inmez;'
Yaz '  uygulama ilk açıldığında bilgisayarınıza uygun olanları önerir.'
Yaz ''

$tmpKok = $null
try {
    if ([Environment]::OSVersion.Version.Major -lt 10) { throw 'Windows 10 veya 11 gereklidir.' }
    if (-not [Environment]::Is64BitOperatingSystem) { throw '64 bit Windows gereklidir.' }

    $batKonumu = $env:YAS_KURULUM_BAT
    $batKlasoru = ''
    if ($batKonumu) { $batKlasoru = Split-Path -Parent $batKonumu }

    $tmpKok = Join-Path ([IO.Path]::GetTempPath()) ("YerelAIStudyosu-kurulum-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmpKok | Out-Null
    $zipYolu = Join-Path $tmpKok 'paket.zip'
    $zipAdi = ''

    # --- 0) Sorumluluk ve güvenlik bilgisi -------------------------------------------
    Yaz ''
    Yaz '  ============================================================' Yellow
    Yaz '    ÖNEMLİ: Üçüncü taraf modeller ve sorumluluk' Yellow
    Yaz '  ============================================================' Yellow
    Yaz '  Bu uygulama ek yetenekler (sohbet, ses, görsel, müzik, video) için açık kaynaklı,'
    Yaz '  üçüncü taraflarca geliştirilmiş yapay zekâ modelleri ve yazılım paketleri kullanır.'
    Yaz '  Bu modeller ve paketler uygulamanın geliştiricileri tarafından denetlenemez.'
    Yaz '  Olası riskler nedeniyle model ve paket yükleme ile model seçimlerinde sorumluluk'
    Yaz '  kullanıcıya aittir.'
    Yaz ''
    Yaz '  Riskleri azaltmak için uygulama iki koruma kullanır:' White
    Yaz '   - Ağ kalkanı: modelleri çalıştıran motorların internete çıkışını Windows Güvenlik'
    Yaz '     Duvarı ile kapatır (bir kez yönetici izni ister; sonra yeni motorları kendiliğinden korur).'
    Yaz '   - Ağ gözcüsü: internete bağlanmaya çalışan motoru durdurur ve sizi uyarır.'
    Yaz '  Bu korumalar riski azaltır ama tamamen ortadan kaldırmaz.'
    Yaz ''
    if (-not (EvetMi 'Okudum, kabul ediyorum. Devam edilsin mi?' $true)) { throw 'Kurulum iptal edildi.' }

    # --- 1) Paket: yerel mi, GitHub mı? ----------------------------------------
    $yerelPaket = $null
    $argPaket = [string]$env:YAS_YEREL_PAKET
    if ($argPaket.Trim()) {
        # Kurulum.bat'a argüman olarak (ya da sürükle-bırak ile) bir zip ya da klasör verildi
        $argPaket = $argPaket.Trim().Trim('"')
        if (Test-Path -LiteralPath $argPaket -PathType Container) {
            $yerelPaket = PaketAra $argPaket
            if (-not $yerelPaket) { throw "Verilen klasörde $PaketOneki*.zip bulunamadı: $argPaket" }
        } elseif (Test-Path -LiteralPath $argPaket -PathType Leaf) {
            if ($argPaket -notmatch '\.zip$') { throw "Verilen dosya bir .zip paketi değil: $argPaket" }
            $yerelPaket = Get-Item -LiteralPath $argPaket
        } else {
            throw "Verilen paket bulunamadı: $argPaket"
        }
    } elseif ($batKlasoru) {
        $aday = PaketAra $batKlasoru
        if ($aday) {
            Bilgi "Kurulum dosyasının yanında bir sürüm paketi bulundu: $($aday.Name)"
            if (EvetMi 'İnternetten indirmek yerine bu yerel paket kullanılsın mı?' $true) { $yerelPaket = $aday }
            Yaz ''
        }
    }

    if ($yerelPaket) {
        Yaz '  ------------------------------------------------------------' Magenta
        Yaz '    Yerel paketten kuruluyor (internetten indirme yapılmaz)' Magenta
        Yaz "    Paket: $($yerelPaket.FullName)" Magenta
        Yaz '  ------------------------------------------------------------' Magenta
        $zipAdi = $yerelPaket.Name
        # Doğrulama ve açma kopyadan yapılır: doğrulandıktan sonra asıl dosya değişse bile kurulan, doğrulanan olur
        Copy-Item -LiteralPath $yerelPaket.FullName -Destination $zipYolu -Force
        $beklenenOzet = $null
        $ozetKaynagi = ''
        $sums = Join-Path $yerelPaket.DirectoryName 'SHA256SUMS.txt'
        $tekOzet = "$($yerelPaket.FullName).sha256"
        if (Test-Path -LiteralPath $sums -PathType Leaf) {
            ImzaDenetle $sums "$sums.sig"
            $beklenenOzet = OzetBul ([IO.File]::ReadAllText($sums)) $zipAdi
            $ozetKaynagi = 'yanındaki SHA256SUMS.txt'
            if (-not $beklenenOzet) { Uyari "SHA256SUMS.txt dosyasında $zipAdi için satır yok." }
        }
        if (-not $beklenenOzet -and (Test-Path -LiteralPath $tekOzet -PathType Leaf)) {
            ImzaDenetle $tekOzet ''
            $beklenenOzet = OzetBul ([IO.File]::ReadAllText($tekOzet)) $zipAdi
            $ozetKaynagi = "yanındaki $zipAdi.sha256"
        }
        PaketDogrula $zipYolu $beklenenOzet $ozetKaynagi
    } else {
        if ($RepoYerTutucu -and -not $RepoDegisti) {
            throw "Bu kurulum dosyası yerel deneme sürümüdür: GitHub deposu henüz tanımlı değil (internetten kurulum yapılamaz). Sürüm paketini (YerelAIStudyosu-<sürüm>.zip) ve SHA256SUMS.txt'yi bu dosyanın yanına koyup yeniden çalıştırın."
        }
        if ($RepoDegisti) {
            Uyari "DİKKAT: YAS_REPO ortam değişkeni nedeniyle paket varsayılan depodan değil github.com/$Repo deposundan indirilecek."
            if (-not (EvetMi 'Bu depoya güveniyor musunuz?' $false)) { throw 'Kurulum iptal edildi.' }
        }
        Bilgi "Son sürüm soruluyor: github.com/$Repo"
        $api = "https://api.github.com/repos/$Repo/releases/latest"
        try {
            $surum = Invoke-RestMethod -Uri $api -Headers @{ 'User-Agent' = 'YerelAIStudyosu-Kurulum'; 'Accept' = 'application/vnd.github+json' } -UseBasicParsing
        } catch {
            throw "GitHub'dan sürüm bilgisi alınamadı ($($_.Exception.Message)). İnternet bağlantınızı kontrol edin ya da depoda yayımlanmış bir sürüm (release) olduğundan emin olun. İnternetsiz kurulum için sürüm zip'ini ve SHA256SUMS.txt'yi bu dosyanın yanına koyun."
        }
        Tamam "Sürüm: $($surum.tag_name)  $($surum.name)"
        $beklenenOzet = $null
        $ozetKaynagi = ''
        $varlik = $surum.assets | Where-Object { $_.name -match "^$PaketOneki.*\.zip$" } | Select-Object -First 1
        if ($varlik) {
            $zipAdi = $varlik.name
            Indir $varlik.browser_download_url $zipYolu $zipAdi
            $ozetVarligi = $surum.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' -or $_.name -eq "$zipAdi.sha256" } | Select-Object -First 1
            if ($ozetVarligi) {
                $ozetDosyasi = Join-Path $tmpKok 'ozet.txt'
                Indir $ozetVarligi.browser_download_url $ozetDosyasi $ozetVarligi.name
                $imzaVarligi = $null
                if ($ozetVarligi.name -eq 'SHA256SUMS.txt') { $imzaVarligi = $surum.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt.sig' } | Select-Object -First 1 }
                $imzaDosyasi = ''
                if ($imzaVarligi) { $imzaDosyasi = Join-Path $tmpKok 'ozet.txt.sig'; Indir $imzaVarligi.browser_download_url $imzaDosyasi $imzaVarligi.name }
                ImzaDenetle $ozetDosyasi $imzaDosyasi
                # Sürüme düşürme koruması: imzalı sürümde paket adı etiketle aynı olmalı (eski imzalı paket yeni etiketle kurulamaz)
                $etiketSurum = ([string]$surum.tag_name) -replace '^[vV]', ''
                if ($ImzaModulus -and $imzaDosyasi -and $zipAdi -ne "$PaketOneki-$etiketSurum.zip") {
                    throw "Paket adı ($zipAdi) sürüm etiketiyle ($($surum.tag_name)) uyuşmuyor; kurulum durduruldu (eski bir sürüme düşürme denemesi olabilir)."
                }
                $beklenenOzet = OzetBul ([IO.File]::ReadAllText($ozetDosyasi)) $zipAdi
                $ozetKaynagi = $ozetVarligi.name
            }
        } else {
            Uyari 'Sürümde hazır paket bulunamadı; GitHub''ın kaynak kodu arşivi indirilecek (özet doğrulaması yapılamaz).'
            $zipAdi = "$PaketOneki-$($surum.tag_name).zip"
            Indir $surum.zipball_url $zipYolu 'Kaynak kodu arşivi'
        }
        PaketDogrula $zipYolu $beklenenOzet $ozetKaynagi
    }
    $yeniSurum = ZipSurumu $zipYolu
    if ($yeniSurum) { Bilgi "Paket sürümü: $yeniSurum" }

    # --- 2) Nereye? ----------------------------------------------------------
    $profil = [Environment]::GetFolderPath('UserProfile')
    if (-not $profil) { $profil = $env:USERPROFILE }
    $eskiKonum = ''
    if ($env:LOCALAPPDATA) {
        $aday = Join-Path $env:LOCALAPPDATA $VarsayilanKlasorAdi
        if (Test-Path -LiteralPath (Join-Path $aday 'windows.bat')) { $eskiKonum = $aday }
    }
    $usb = $false
    $klasorAdi = $VarsayilanKlasorAdi
    if ($env:YAS_GUNCELLE_HEDEF) {
        # Uygulama içinden güncelleme: hedef sorulmaz, yalnızca var olan bir kurulum güncellenir
        $hedef = [IO.Path]::GetFullPath($env:YAS_GUNCELLE_HEDEF.Trim('"'))
        if (-not (Test-Path -LiteralPath (Join-Path $hedef 'windows.bat'))) { throw "Güncellenecek kurulum bulunamadı: $hedef" }
        $klasorAdi = Split-Path -Leaf $hedef
        Bilgi "Güncellenecek kurulum: $hedef"
    } else {
    Yaz ''
    Yaz '  Nereye kurulsun?' White
    Yaz "    [1] Kullanıcı klasörünüze:  $profil\<klasör adı>"
    Yaz '    [2] Başka bir sürücüye (D:, E: ...) — Windows sürücüsü dolmasın diye önerilir'
    Yaz '    [3] USB bellek / harici diske (taşınabilir: başka bir Windows bilgisayarda da çalışır)'
    Yaz '    [4] Tam klasör yolunu yazarak'
    if ($eskiKonum) { Yaz "    [5] Önceki kurulumu güncelle: $eskiKonum" }
    $hedef = ''
    $surucu = $null
    $onaylandi = $false
    for ($tur = 1; $tur -le 6 -and -not $onaylandi; $tur++) {
        $hedef = ''
        $surucu = $null
        $usb = $false
        $secim = Sor 'Seçiminiz' '1'
        if ($secim -eq '5' -and $eskiKonum) {
            $hedef = $eskiKonum
        } elseif ($secim -eq '4') {
            $hedef = TamYolSor
        } elseif ($secim -eq '1') {
            if (-not $profil) { Hata 'Kullanıcı klasörü bulunamadı; [2] ya da [4] ile bir yer seçin.'; continue }
            $hedef = KonumSor $profil
        } elseif ($secim -eq '2' -or $secim -eq '3') {
            $usb = ($secim -eq '3')
            $surucu = SurucuSec $usb
            if ($surucu) { $hedef = KonumSor ([string]$surucu.DeviceID + '\') }
        } else {
            Hata "Geçersiz seçim: $secim"
            continue
        }
        if (-not $hedef) { Yaz '  Yeniden seçin:' White; continue }
        Yaz ''
        Bilgi "Kurulum yeri: $hedef"
        if (EvetMi 'Bu konuma kurulsun mu? (Hayır derseniz yeniden seçersiniz)' $true) { $onaylandi = $true }
        else { Yaz '  Yeniden seçin:' White }
    }
    if (-not $onaylandi) { throw 'Kurulum yeri seçilmedi.' }
    $klasorAdi = Split-Path -Leaf $hedef

    if ($surucu -and [string]$surucu.FileSystem -eq 'FAT32') {
        Yaz ''
        Uyari 'Bu sürücü FAT32 biçimli. FAT32 tek dosyada 4 GB sınırına sahiptir:'
        Uyari 'Gemma 4 E4B (~5 GB) ve SDXL görsel modelleri (~7 GB) bu sürücüye inemez.'
        Uyari 'Öneri: sürücüyü exFAT (ya da NTFS) olarak biçimlendirin. DİKKAT: biçimlendirme sürücüdeki her şeyi siler.'
        if (-not (EvetMi 'Yine de FAT32 sürücüye kurulsun mu? (küçük modellerle çalışır)' $false)) { throw 'Kurulum iptal edildi. Sürücüyü exFAT/NTFS yapıp yeniden deneyin.' }
    }
    if ($usb) {
        Bilgi 'USB 3 bellek ya da harici SSD önerilir; yavaş bellekte modellerin açılması uzun sürer.'
        Bilgi 'Ağ kalkanı Windows Güvenlik Duvarı''na kurulur ve bu bilgisayara ve bu sürücü harfine bağlıdır.'
        Bilgi 'USB başka bir bilgisayarda ya da başka bir harfle açılırsa, uygulama kalkanı orada yeniden kurmayı önerir (bir kez yönetici izni).'
    }
    }

    # --- 3) Alan ve klasör denetimi ---------------------------------------------
    $surucuBilgi = BosAlan $hedef
    if ($surucuBilgi) {
        $bos = [double]$surucuBilgi.AvailableFreeSpace
        if ($bos -lt ($EnAzBosGB * 1GB)) { throw ("Yetersiz boş alan: {0}. En az {1} GB gerekir (modeller hariç)." -f (GBYaz $bos), $EnAzBosGB) }
        if ($bos -lt ($OnerilenBosGB * 1GB)) { Uyari ("Boş alan {0}. Başlangıç modelleriyle rahat kullanım için {1} GB önerilir." -f (GBYaz $bos), $OnerilenBosGB) }
    }

    $guncelleme = $false
    if (Test-Path -LiteralPath $hedef -PathType Leaf) { throw "Bu adla bir dosya var, klasör oluşturulamaz: $hedef" }
    if (Test-Path -LiteralPath $hedef) {
        $icerik = @(Get-ChildItem -LiteralPath $hedef -Force -ErrorAction SilentlyContinue)
        if ($icerik.Count -gt 0) {
            if (Test-Path -LiteralPath (Join-Path $hedef 'windows.bat')) {
                Yaz ''
                Uyari "Bu klasörde zaten bir Yerel AI Stüdyosu var: $hedef"
                $kuruluSurum = ''
                $surumDosyasi = Join-Path $hedef 'VERSION'
                if (Test-Path -LiteralPath $surumDosyasi -PathType Leaf) { try { $kuruluSurum = ([IO.File]::ReadAllText($surumDosyasi)).Trim() } catch {} }
                if ($kuruluSurum -or $yeniSurum) {
                    $eski = $kuruluSurum; if (-not $eski) { $eski = 'bilinmiyor' }
                    $yeni = $yeniSurum; if (-not $yeni) { $yeni = 'bilinmiyor' }
                    Yaz "  Kurulu sürüm: $eski  ->  yeni sürüm: $yeni"
                }
                Yaz '  Güncellenirse program dosyaları yenilenir; modelleriniz, sohbet geçmişiniz ve ayarlarınız korunur.'
                Yaz '  Uygulama açıksa önce kapatın (açık komut penceresini kapatmanız yeterli).'
                if (-not (EvetMi 'Güncellensin mi?' $true)) { throw 'Kurulum iptal edildi.' }
                $guncelleme = $true
            } else {
                throw "Hedef klasör boş değil ve bir Yerel AI Stüdyosu kurulumu değil: $hedef. Başka bir klasör adı seçin."
            }
        }
    }
    # Klasörü oluştur ve yazılabildiğini dene (ör. Program Files gibi yönetici izni isteyen yerler)
    try {
        New-Item -ItemType Directory -Force -Path $hedef | Out-Null
        $yazmaDenemesi = Join-Path $hedef ('.yazma-denemesi-' + [Guid]::NewGuid().ToString('N').Substring(0, 6))
        [IO.File]::WriteAllText($yazmaDenemesi, 'ok')
        Remove-Item -LiteralPath $yazmaDenemesi -Force
    } catch {
        throw "Bu klasöre yazılamıyor: $hedef ($($_.Exception.Message)). Yönetici izni gerektirmeyen bir yer seçin (ör. kullanıcı klasörünüz ya da D:\$VarsayilanKlasorAdi)."
    }
    Yaz ''
    Bilgi "Kurulum yeri: $hedef"

    # Uygulama içinden güncellemede: uygulamanın tamamen kapanması beklenir
    if ($env:YAS_BEKLE_PID) {
        Bilgi 'Uygulamanın kapanması bekleniyor...'
        try { Wait-Process -Id ([int]$env:YAS_BEKLE_PID) -Timeout 120 -ErrorAction SilentlyContinue } catch {}
        Start-Sleep -Seconds 2
    }

    # --- 4) Aç ve yerleştir -----------------------------------------------
    Bilgi 'Paket açılıyor...'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $acik = Join-Path $tmpKok 'acik'
    New-Item -ItemType Directory -Force -Path $acik | Out-Null
    $acikTam = [IO.Path]::GetFullPath($acik).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    $zip = [IO.Compression.ZipFile]::OpenRead($zipYolu)
    try {
        foreach ($g in $zip.Entries) {
            $yol = [IO.Path]::GetFullPath((Join-Path $acik $g.FullName))
            # Zip içinden klasör dışına yazmaya çalışan girdileri reddet (zip-slip)
            if (-not $yol.StartsWith($acikTam, [StringComparison]::OrdinalIgnoreCase)) { throw "Güvensiz zip girdisi: $($g.FullName)" }
            if ($g.FullName.EndsWith('/') -or $g.FullName.EndsWith('\')) { New-Item -ItemType Directory -Force -Path $yol | Out-Null; continue }
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $yol) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($g, $yol, $true)
        }
    } finally { $zip.Dispose() }

    # Paket tek bir üst klasör içeriyorsa (YerelAIStudyosu/ ya da GitHub'ın sahip-depo-sürüm/ klasörü) onun içi kullanılır
    $kaynak = $acik
    $ustler = @(Get-ChildItem -LiteralPath $acik -Force)
    if ($ustler.Count -eq 1 -and $ustler[0].PSIsContainer) { $kaynak = $ustler[0].FullName }
    if (-not (Test-Path -LiteralPath (Join-Path $kaynak 'windows.bat'))) { throw 'Paket beklenen yapıda değil (windows.bat bulunamadı).' }

    if ($guncelleme) {
        # Eski arayüz derlemesi silinir: windows.bat ilk açılışta bağımlılıkları tazeleyip arayüzü yeniden derler
        $eskiDist = Join-Path (Join-Path $hedef 'app') 'dist'
        if (Test-Path -LiteralPath $eskiDist) { Remove-Item -LiteralPath $eskiDist -Recurse -Force -ErrorAction SilentlyContinue }
    }
    Bilgi 'Dosyalar yerleştiriliyor...'
    # Paket modelleri, sohbet geçmişini ve ayarları (app/config) içermez; güncellemede bunlar olduğu gibi kalır
    foreach ($o in (Get-ChildItem -LiteralPath $kaynak -Force)) {
        Copy-Item -LiteralPath $o.FullName -Destination $hedef -Recurse -Force
    }
    Remove-Item -LiteralPath $tmpKok -Recurse -Force -ErrorAction SilentlyContinue
    Tamam 'Dosyalar hazır.'

    # --- 4b) Ağ kalkanı (Windows Güvenlik Duvarı; bir kez yönetici izni) ------------
    $kalkanBetigi = Join-Path $hedef 'scripts\setup\ag-kalkani.ps1'
    if (Test-Path -LiteralPath $kalkanBetigi) {
        $kalkanVar = $false
        try {
            $sha = [Security.Cryptography.SHA256]::Create()
            $baytlar = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes(([IO.Path]::GetFullPath($hedef).TrimEnd('\')).ToLowerInvariant()))
            $kimlik = (($baytlar | ForEach-Object { $_.ToString('x2') }) -join '').Substring(0, 8)
            $kalkanVar = (Test-Path -LiteralPath (Join-Path $env:ProgramData "YerelAIStudyosu\kalkan-$kimlik.json")) -or [bool](Get-ScheduledTask -TaskName "YerelAIStudyosu Ag Kalkani $kimlik" -ErrorAction SilentlyContinue)
        } catch {}
        if ($kalkanVar) {
            Tamam 'Ağ kalkanı zaten etkin (yeni motorlar kendiliğinden korunur).'
        } elseif ($Sessiz) {
            Bilgi 'Ağ kalkanı kurulu değil; uygulama açılınca Ayarlar ve üst bilgi çubuğu kurulumu önerecek.'
        } else {
            Yaz ''
            Yaz '  Ağ kalkanı kuruluyor: Windows yönetici izni (UAC) penceresinde "Evet" deyin.' White
            Yaz '  (Motorların internete çıkışı kapatılır; web araması, model indirme ve güncelleme etkilenmez.)'
            $kalkanSonuc = Join-Path ([IO.Path]::GetTempPath()) ('yas-kalkan-' + [Guid]::NewGuid().ToString('N').Substring(0, 8) + '.txt')
            try {
                Start-Process powershell -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$kalkanBetigi`"", '-Islem', 'Kur', '-Kok', "`"$hedef`"", '-Sonuc', "`"$kalkanSonuc`""
            } catch {}
            $ks = ''
            if (Test-Path -LiteralPath $kalkanSonuc) { $ks = ([IO.File]::ReadAllText($kalkanSonuc)).Trim(); Remove-Item -LiteralPath $kalkanSonuc -Force -ErrorAction SilentlyContinue }
            if ($ks -like 'tamam*') { Tamam 'Ağ kalkanı kuruldu; yeni inen motorlar da kendiliğinden korunacak.' }
            else {
                Uyari 'Ağ kalkanı kurulamadı (izin verilmedi ya da hata). Ağ gözcüsü yine çalışır;'
                Uyari 'kalkanı sonra Ayarlar > Ağ kalkanı bölümünden kurabilirsiniz.'
            }
        }
    }

    # --- 5) Kısayol (yalnızca bu bilgisayara kurulumda) -------------------------
    $bat = Join-Path $hedef 'windows.bat'
    if ($env:YAS_GUNCELLE_HEDEF) {
        Bilgi 'Uygulama içinden güncelleme: kısayollara dokunulmadı.'
    } elseif (-not $usb) {
        try {
            $masaustu = [Environment]::GetFolderPath('Desktop')
            $kisayolYolu = Join-Path $masaustu 'Yerel AI Stüdyosu.lnk'
            if (Test-Path -LiteralPath $kisayolYolu) {
                $mevcutHedef = KisayolHedefi $kisayolYolu
                if ($mevcutHedef -and ($mevcutHedef -ne $bat)) {
                    # Başka bir kurulumu açan kısayolun üzerine yazılmaz; bu kurulum klasör adıyla ayrı kısayol alır
                    $kisayolYolu = Join-Path $masaustu "Yerel AI Stüdyosu ($klasorAdi).lnk"
                }
            }
            Kisayol $kisayolYolu $bat $hedef 'Yerel AI Stüdyosu'
            Tamam "Masaüstüne kısayol eklendi: $([IO.Path]::GetFileNameWithoutExtension($kisayolYolu))"
        } catch { Uyari "Masaüstü kısayolu oluşturulamadı: $($_.Exception.Message)" }
    } else {
        Bilgi "Taşınabilir kurulum: başka bir bilgisayarda sürücüdeki $klasorAdi\windows.bat dosyasını çift tıklayın."
        Bilgi 'Her yeni bilgisayarda ilk açılışta o bilgisayara uygun motorlar kısa bir onarımla eklenebilir.'
    }

    # --- 6) Başlat ---------------------------------------------------------
    Yaz ''
    Yaz '  ============================================================' Green
    if ($guncelleme) { Yaz '    Güncelleme tamamlandı.' Green } else { Yaz '    Kurulum tamamlandı.' Green }
    Yaz "    Yer: $hedef" Green
    if ($yerelPaket) { Yaz "    Kaynak: yerel paket ($zipAdi)" Green }
    if ($yeniSurum) { Yaz "    Sürüm: $yeniSurum" Green }
    Yaz '  ============================================================' Green
    Yaz ''
    Yaz '  İlk açılışta windows.bat taşınabilir Node.js ve yapay zekâ motorlarını indirir'
    Yaz '  (~1-1,5 GB, bir kerelik). Ardından tarayıcıda uygulama ve ilk kurulum sihirbazı açılır.'
    Yaz ''
    if (EvetMi 'Şimdi başlatılsın mı?' $true) {
        Start-Process -FilePath "$env:ComSpec" -ArgumentList '/c', "`"$bat`"" -WorkingDirectory $hedef
    }
    exit 0
} catch {
    Yaz ''
    Hata $_.Exception.Message
    Yaz ''
    if ($tmpKok -and (Test-Path -LiteralPath $tmpKok)) { Remove-Item -LiteralPath $tmpKok -Recurse -Force -ErrorAction SilentlyContinue }
    exit 1
}
