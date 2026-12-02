// Ağ kalkanı ve ağ gözcüsü (Yerel AI Stüdyosu, Windows)
//
// Modeller ve onları çalıştıran motorlar (Python, llama.cpp, stable-diffusion.cpp, whisper.cpp, Piper...) internete
// ihtiyaç duymaz. Bir model ya da Python paketi kötü niyetli olsa (bugün ya da aylar sonra gelen bir sürümde) bile
// kullanıcının verisini dışarı gönderemesin diye iki katman vardır:
//
// 1. KALKAN (engelleme): app/ altındaki bütün .exe dosyaları için Windows Güvenlik Duvarı'nda "dışarı çıkış yasak" kuralı.
//    Yalnızca iki program hariç: uygulamanın sunucusu (node.exe; web araması, model indirme, güncelleme bu kontrollü
//    kanaldan yapılır) ve yalnızca paket kurulumunda kullanılan Python kopyası (python-kurulum.exe).
//    Kuralları eklemek bir kez Windows yönetici izni (UAC) ister.
// 2. GÖZCÜ (izleme): birkaç saniyede bir, uygulamanın başlattığı bütün süreçlerin (ve onların alt süreçlerinin) internet
//    bağlantılarına bakar. Sunucu dışında bağlantı kuran süreç durdurulur, günlüğe yazılır ve arayüzde kırmızı uyarı
//    gösterilir. Kalkanı başka bir programla (ör. powershell, curl) aşma denemesi de böyle yakalanır. Kurulum/indirme
//    sürerken yalnızca kurulum araçlarına (python-kurulum.exe, powershell.exe) izin verilir. Yönetici izni gerekmez.
"use strict";

const fs = require("fs");
const os = require("os");
const path = require("path");
const crypto = require("crypto");
const { spawn } = require("child_process");

module.exports = function agKalkani(ctx) {
  const { ROOT, json, readJsonBody, motorGunlugu = () => {}, kurulumSuruyor = () => false } = ctx;
  const WIN = process.platform === "win32";
  const APP = path.join(ROOT, "app");
  const AYAR = path.join(APP, "config", "ag-kalkani.json");
  // Kural grubu ve görev bu kuruluma özel (aynı bilgisayarda birden çok kurulum olabilir); ag-kalkani.ps1 ile aynı hesap
  const KIMLIK = crypto.createHash("sha256").update(path.resolve(ROOT).replace(/[\\/]+$/, "").toLowerCase(), "utf8").digest("hex").slice(0, 8);
  const GRUP = `YerelAIStudyosuKalkani-${KIMLIK}`;
  const GOREV = `YerelAIStudyosu Ag Kalkani ${KIMLIK}`;
  const BETIK = path.join(ROOT, "scripts", "setup", "ag-kalkani.ps1");
  // Kalkan betiğinin korumalı klasöre yazdığı durum işareti (kullanıcılar yalnızca okuyabilir)
  const ISARET = path.join(process.env.ProgramData || "C:\\ProgramData", "YerelAIStudyosu", `kalkan-${KIMLIK}.json`);
  const isaretOku = () => { try { return JSON.parse(fs.readFileSync(ISARET, "utf8").replace(/^\ufeff/, "")) || null; } catch (_) { return null; } };
  const NODE_EXE = path.resolve(process.execPath).toLowerCase();
  const KURULUM_PY = path.join(APP, "tools", "python-win", "python-kurulum.exe").toLowerCase();
  const KURULUM_ARACLARI = new Set(["python-kurulum.exe", "powershell.exe", "pwsh.exe"]);

  const ayarOku = () => { try { return JSON.parse(fs.readFileSync(AYAR, "utf8")) || {}; } catch (_) { return {}; } };
  const ayarYaz = (a) => { try { fs.mkdirSync(path.dirname(AYAR), { recursive: true }); fs.writeFileSync(AYAR, JSON.stringify(a, null, 2), "utf8"); } catch (_) {} };

  function ps(komut, zamanAsimiMs = 60000) {
    return new Promise((resolve) => {
      let cikti = "", p;
      try { p = spawn("powershell", ["-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", komut], { windowsHide: true }); }
      catch (err) { resolve({ kod: -1, cikti: String(err.message || err) }); return; }
      const t = setTimeout(() => { try { p.kill(); } catch (_) {} }, zamanAsimiMs);
      p.stdout.on("data", (d) => { cikti += d; if (cikti.length > 8e6) cikti = cikti.slice(-8e6); });
      p.stderr.on("data", () => {});
      p.on("error", (e) => { clearTimeout(t); resolve({ kod: -1, cikti: String(e.message || e) }); });
      p.on("close", (kod) => { clearTimeout(t); resolve({ kod, cikti }); });
    });
  }

  // Korunacak programlar: app/ altındaki tüm .exe'ler (sunucu ve kurulum kopyası hariç)
  function programlar() {
    const sonuc = [];
    const gez = (d, derinlik) => {
      if (derinlik > 12) return;
      let girdiler = [];
      try { girdiler = fs.readdirSync(d, { withFileTypes: true }); } catch (_) { return; }
      for (const g of girdiler) {
        const tam = path.join(d, g.name);
        if (g.isDirectory()) { if (!/^(node_modules|cache|kullanicilar|outputs|tts-outputs|chat-history|frontend|dist)$/i.test(g.name)) gez(tam, derinlik + 1); }
        else if (/\.exe$/i.test(g.name)) {
          const k = path.resolve(tam).toLowerCase();
          if (k !== NODE_EXE && k !== KURULUM_PY && !/[\\/]tools[\\/]node-win[\\/]/i.test(k)) sonuc.push(path.resolve(tam));
        }
      }
    };
    gez(APP, 0);
    return sonuc;
  }

  // -- Kalkan durumu (yönetici izni gerekmez) ---------------------------------------
  let durum = { denetlendi: 0, korunan: [], korumasiz: [], guvenlikDuvariAcik: null, hata: "" };
  let denetleniyor = null;
  async function kalkanDenetle() {
    if (!WIN) return durum;
    if (denetleniyor) return denetleniyor;
    denetleniyor = (async () => {
      const r = await ps(`$ErrorActionPreference='SilentlyContinue'; $k = @(Get-NetFirewallRule -Group '${GRUP}' | Where-Object { $_.Enabled -eq 'True' -and $_.Direction -eq 'Outbound' -and $_.Action -eq 'Block' } | Get-NetFirewallApplicationFilter | ForEach-Object { $_.Program }); $pr = @(Get-NetFirewallProfile); $a = @($pr | Where-Object { "$($_.Enabled)" -eq 'True' }).Count; $t = $pr.Count; $g = [bool](Get-ScheduledTask -TaskName '${GOREV}' -ErrorAction SilentlyContinue); @{ k = $k; a = $a; t = $t; g = $g } | ConvertTo-Json -Compress`);
      try {
        const v = JSON.parse(String(r.cikti).trim() || "{}");
        const kurallar = new Set((Array.isArray(v.k) ? v.k : v.k ? [v.k] : []).map((x) => String(x).toLowerCase()));
        const liste = programlar();
        durum = {
          denetlendi: Date.now(),
          korunan: liste.filter((p) => kurallar.has(p.toLowerCase())),
          korumasiz: liste.filter((p) => !kurallar.has(p.toLowerCase())),
          // Profiller okunamadıysa (yetki) "bilinmiyor"; kalkan görevinin yazdığı işaret daha güvenilirdir
          guvenlikDuvariAcik: Number(v.t) > 0 ? Number(v.a) > 0 : null,
          gorev: Boolean(v.g),
          hata: "",
        };
      } catch (_) { durum = { ...durum, denetlendi: Date.now(), hata: "Güvenlik duvarı kuralları okunamadı." }; }
      denetleniyor = null;
      return durum;
    })();
    return denetleniyor;
  }

  // -- Kalkanı kur / kaldır (Windows yönetici izni ister: UAC penceresi bu bilgisayarda açılır) ---
  let kuruluyor = false;
  async function kalkaniKur() { return yonetimIslemi("Kur"); }
  async function yonetimIslemi(islem, ek = {}) {
    if (!WIN) throw Object.assign(new Error("Ağ kalkanı yalnızca Windows'ta."), { status: 400 });
    if (kuruluyor) throw Object.assign(new Error("Kalkan zaten kuruluyor."), { status: 409 });
    if (!fs.existsSync(BETIK)) throw Object.assign(new Error("ag-kalkani.ps1 bulunamadı."), { status: 500 });
    kuruluyor = true;
    try {
      const klasor = fs.mkdtempSync(path.join(os.tmpdir(), "yas-kalkan-"));
      const sonucYolu = path.join(klasor, "sonuc.txt");
      const q = (x) => String(x).replace(/'/g, "''");
      // Windows yönetici izni (UAC) penceresi bu bilgisayarda açılır
      const r = await ps(`try { Start-Process powershell -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','"${q(BETIK)}"','-Islem','${islem}','-Kok','"${q(ROOT)}"','-Sonuc','"${q(sonucYolu)}"'${Object.entries(ek).map(([k, v]) => `,'-${k}','"${q(String(v).replace(/"/g, ""))}"'`).join("")}; 'ok' } catch { 'iptal' }`, 10 * 60 * 1000);
      let sonuc = "";
      try { sonuc = fs.readFileSync(sonucYolu, "utf8").replace(/^\ufeff/, "").trim(); } catch (_) {}
      try { fs.rmSync(klasor, { recursive: true, force: true }); } catch (_) {}
      if (!sonuc) throw Object.assign(new Error(/iptal/.test(r.cikti) ? "Yönetici izni verilmedi; kalkan değişmedi." : "Kalkan betiği çalışmadı."), { status: 400 });
      if (sonuc.startsWith("hata")) throw Object.assign(new Error("Kalkan işlemi yapılamadı: " + sonuc.slice(5)), { status: 500 });
      motorGunlugu(islem === "Kapat" ? "[ağ kalkanı] YÖNETİCİ TARAFINDAN KAPATILDI (kurallar devre dışı; gözcü çalışmaya devam ediyor)"
        : islem === "Ac" ? "[ağ kalkanı] yönetici tarafından yeniden açıldı"
        : islem === "Izin" ? `[ağ kalkanı] YÖNETİCİ İZNİ: ${ek.Program} internete çıkabilir (${ek.Aciklama || ""})`
        : islem === "IzinKaldir" ? `[ağ kalkanı] izin kaldırıldı: ${ek.Program}`
        : `[ağ kalkanı] kuruldu (${sonuc.replace("tamam ", "")} yeni kural; otomatik güncelleme görevi etkin)`);
      await kalkanDenetle();
      return durum;
    } finally { kuruluyor = false; }
  }

  // -- Gözcü ----------------------------------------------------------------------------
  const uyarilar = []; // { id, zaman, program, yol, adres, port, durduruldu }
  let gozcuCalisiyor = false;
  // -- Gözcü yardımcıları ----------------------------------------------------------------
  const YEREL_ADRES = /^(127\.|::1$|0\.0\.0\.0$|::$|::ffff:127\.)/;
  const OZEL_AG = /^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|169\.254\.|fe80:|f[cd][0-9a-f]{2}:|::ffff:(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.))/i;
  const adresTuru = (a) => (OZEL_AG.test(String(a)) ? "yerel ağ" : "internet");
  // Motorun adı: programın bulunduğu klasörden ve (Python ise) çalıştırdığı betikten
  const BETIK_ADLARI = {
    "muzik_efekt.py": "Müzik ve ses efekti motoru", "video_uret.py": "Video üretim motoru", "ema_tts_worker.py": "EMA seslendirme motoru",
    "tts_ahenk_omnivoice.py": "OmniVoice (klon ses) motoru", "tts_antalia_supertonic.py": "Antalia seslendirme motoru",
    "kalici_calisan.py": "Python çalışanı", "openvino_npu_worker.py": "OpenVINO motoru", "coreml_server.py": "CoreML motoru",
  };
  const KLASOR_ADLARI = [
    [/[\\/]app[\\/]llm-backend[\\/]/i, "Metin motoru (llama.cpp)"], [/[\\/]app[\\/]backend[\\/]/i, "Görsel motoru (stable-diffusion.cpp)"],
    [/[\\/]app[\\/]speech-backend[\\/]/i, "Konuşma tanıma motoru (whisper.cpp)"], [/[\\/]app[\\/](piper|tts-runtime)[\\/]/i, "Seslendirme motoru"],
    [/[\\/]app[\\/]sd-araclar[\\/]/i, "Görsel araçları"], [/[\\/]app[\\/]tools[\\/]python-win[\\/]/i, "Python"],
  ];
  const MODEL_DESENI = /[\\/]app[\\/](models|llm-models|music-models|video-models|speech-models|tts-models|openvino-models|loras)[\\/]([^"'\s\\/]+)/i;
  function surecTanimi(s, komut) {
    const yol = String(s.ExecutablePath || "");
    const icerde = yol && path.resolve(yol).toLowerCase().startsWith(path.resolve(ROOT).toLowerCase() + path.sep);
    const betik = (/scripts[\\/]workers[\\/]([\w.-]+\.py)/i.exec(komut || "") || [])[1] || "";
    let motor = betik && BETIK_ADLARI[betik.toLowerCase()] ? BETIK_ADLARI[betik.toLowerCase()] : "";
    if (!motor) for (const [d, ad] of KLASOR_ADLARI) if (d.test(yol)) { motor = ad; break; }
    if (!motor) motor = icerde ? "Uygulama klasöründeki bir program" : "Uygulama klasörü dışındaki bir program";
    const model = (MODEL_DESENI.exec(komut || "") || [])[2] || "";
    return { motor, betik, model, icerde };
  }
  // PID → süreç kayıtlarından sunucunun gerçek torunlarını çıkarır ve olayları belirler (yan etkisiz; sınanabilir)
  function analiz(v, { sunucuPid, kurulumda, izinliMi, uzakErisim }) {
    const dizi = (x) => (Array.isArray(x) ? x : x ? [x] : []);
    const surecler = dizi(v.p), baglantilar = dizi(v.c), dinleyiciler = dizi(v.l);
    const cocuklar = new Map();
    for (const s of surecler) { const k = Number(s.ParentProcessId); if (!cocuklar.has(k)) cocuklar.set(k, []); cocuklar.get(k).push(s); }
    // Windows süreç kimliklerini (PID) yeniden kullanır: kapanmış bir sürecin PID'si sunucunun yeni bir alt sürecine
    // verilirse, eski sürecin başlattığı ilgisiz programlar (ör. kullanıcının tarayıcısı) yanlışlıkla "torun" görünür.
    // Bu yüzden bir süreç ancak ebeveyninden SONRA başlatıldıysa onun çocuğu sayılır.
    const baslangic = new Map(surecler.map((s) => [Number(s.ProcessId), Number(s.T) || 0]));
    const soy = new Map();
    const yigin = [sunucuPid];
    while (yigin.length) {
      const pid = yigin.pop();
      const ebeveynT = baslangic.get(pid) || 0;
      for (const s of cocuklar.get(pid) || []) {
        const cocukT = Number(s.T) || 0;
        if (ebeveynT && cocukT && cocukT < ebeveynT) continue;
        if (!soy.has(Number(s.ProcessId))) { soy.set(Number(s.ProcessId), s); yigin.push(Number(s.ProcessId)); }
      }
    }
    const olaylar = [];
    // Dinlenen portlar (gelen bağlantıyı giden bağlantıdan ayırmak için)
    const dinlenen = new Set(dinleyiciler.filter((d) => d.P === "TCP").map((d) => `${Number(d.OwningProcess)}:${Number(d.LocalPort)}`));
    // 1) Açık kapı: uygulamaya ait bir süreç yalnızca bu bilgisayara değil, ağa açık bir TCP portunu dinliyor.
    //    UDP bilinçli olarak denetlenmez: Windows'ta giden istemci UDP soketleri de 0.0.0.0'a bağlı görünür ve gerçek bir
    //    dinleyiciden ayırt edilemez (kurulum araçları yanlışlıkla durdurulurdu).
    for (const d of dinleyiciler) {
      const s = soy.get(Number(d.OwningProcess));
      // Yalnızca bu bilgisayara (127.0.0.1 / ::1) açık dinleme normaldir; 0.0.0.0 / :: ya da ağ adresi ağa açıktır
      if (!s || /^(127\.|::1$|::ffff:127\.)/.test(String(d.LocalAddress))) continue;
      olaylar.push({ tur: "kapi", s, adres: String(d.LocalAddress), port: Number(d.LocalPort) || 0, protokol: d.P || "TCP" });
    }
    for (const b of baglantilar) {
      const pid = Number(b.OwningProcess);
      const gelen = dinlenen.has(`${pid}:${Number(b.LocalPort)}`);
      if (pid === sunucuPid) {
        // Sunucunun kendisi: ağdan erişim (ALLOW_REMOTE, telefon bağlantısı) açıksa yerel ağdan gelen bağlantı beklenir
        if (gelen && !(uzakErisim && OZEL_AG.test(String(b.RemoteAddress)))) olaylar.push({ tur: "giris", s: null, sunucu: true, adres: String(b.RemoteAddress), port: Number(b.LocalPort) || 0 });
        continue;
      }
      const s = soy.get(pid);
      if (!s) continue; // uygulamaya ait değil
      if (gelen) { olaylar.push({ tur: "giris", s, adres: String(b.RemoteAddress), port: Number(b.LocalPort) || 0 }); continue; }
      const ad = String(s.Name || "").toLowerCase();
      if (kurulumda && KURULUM_ARACLARI.has(ad)) continue;
      if (izinliMi(s)) continue;
      // Tanıdık bir ad (chrome.exe, powershell.exe...) güven sebebi değildir: motorun gerçekten başlattığı her süreç izlenir
      olaylar.push({ tur: "cikis", s, adres: String(b.RemoteAddress), port: Number(b.RemotePort) || 0 });
    }
    // Zincir: sunucudan sürece kadar (ör. node → python.exe → chrome.exe)
    for (const o of olaylar) {
      if (!o.s) continue;
      const zincir = [];
      let x = o.s;
      for (let i = 0; x && i < 12; i++) { zincir.unshift(x); x = soy.get(Number(x.ParentProcessId)); }
      o.zincir = zincir;
    }
    return olaylar;
  }

  // -- İzinler: yönetici, uyarıdaki programa "izin ver" diyebilir. Liste korumalı klasörde (yalnızca yönetici izniyle
  // değişir; uygulama klasöründeki bir kod kendini listeye ekleyemez). Program dosyası değişirse (özet) izin geçersizdir.
  const IZINLER = path.join(process.env.ProgramData || "C:\\ProgramData", "YerelAIStudyosu", `izinli-${KIMLIK}.json`);
  const izinOku = () => { try { const v = JSON.parse(fs.readFileSync(IZINLER, "utf8").replace(/^\ufeff/, "")); return Array.isArray(v) ? v : v ? [v] : []; } catch (_) { return []; } };
  const ozetOnbellek = new Map();
  function dosyaOzeti(yol) {
    try {
      const st = fs.statSync(yol);
      const k = ozetOnbellek.get(yol);
      if (k && k.m === st.mtimeMs && k.b === st.size) return k.h;
      const h = crypto.createHash("sha256").update(fs.readFileSync(yol)).digest("hex");
      ozetOnbellek.set(yol, { m: st.mtimeMs, b: st.size, h });
      return h;
    } catch (_) { return ""; }
  }
  function izinliMi(s) {
    const yol = String(s.ExecutablePath || "");
    if (!yol) return false;
    const l = izinOku().filter((i) => String(i.program || "").toLowerCase() === path.resolve(yol).toLowerCase());
    if (!l.length) return false;
    const h = dosyaOzeti(yol);
    return Boolean(h) && l.some((i) => String(i.sha256 || "").toLowerCase() === h);
  }
  async function komutSatirlari(pidler) {
    if (!pidler.length) return new Map();
    const filtre = pidler.map((p) => `ProcessId=${Number(p)}`).join(" OR ");
    const r = await ps(`$ErrorActionPreference='SilentlyContinue'; @(Get-CimInstance Win32_Process -Filter '${filtre}' | Select-Object ProcessId,CommandLine) | ConvertTo-Json -Compress`, 30000);
    const m = new Map();
    try { const v = JSON.parse(String(r.cikti).trim() || "[]"); for (const x of (Array.isArray(v) ? v : [v])) m.set(Number(x.ProcessId), String(x.CommandLine || "").slice(0, 2000)); } catch (_) {}
    return m;
  }
  const durdur = (pid) => new Promise((ok) => { const k = spawn("taskkill", ["/PID", String(pid), "/T", "/F"], { windowsHide: true }); k.on("close", ok); k.on("error", ok); });

  async function gozle() {
    if (!WIN || gozcuCalisiyor) return;
    gozcuCalisiyor = true;
    try {
      const r = await ps("$ErrorActionPreference='SilentlyContinue'; $p = @(Get-CimInstance Win32_Process | Select-Object ProcessId,ParentProcessId,Name,ExecutablePath,@{n='T';e={ if ($_.CreationDate) { [long](($_.CreationDate.ToUniversalTime() - [datetime]'1970-01-01').TotalMilliseconds) } else { 0 } }}); $c = @(Get-NetTCPConnection -State Established,SynSent | Where-Object { $_.RemoteAddress -notmatch '^(127\\.|::1$|0\\.0\\.0\\.0$|::$|::ffff:127\\.)' } | Select-Object OwningProcess,LocalAddress,LocalPort,RemoteAddress,RemotePort); $l = @(Get-NetTCPConnection -State Listen | Select-Object OwningProcess,LocalAddress,LocalPort,@{n='P';e={'TCP'}}); @{ p = $p; c = $c; l = $l } | ConvertTo-Json -Compress -Depth 3", 45000);
      let v;
      try { v = JSON.parse(String(r.cikti).trim()); } catch (_) { return; }
      const kurulumda = (() => { try { return !!kurulumSuruyor(); } catch (_) { return false; } })();
      const olaylar = analiz(v, { sunucuPid: process.pid, kurulumda, izinliMi, uzakErisim: Boolean(ctx.uzakErisim) });
      const yeni = olaylar.filter((o) => !uyarilar.some((u) => u.anahtar === `${o.tur}:${o.s ? o.s.ProcessId : "sunucu"}:${o.adres}:${o.port}`));
      if (!yeni.length) return;
      const komutlar = await komutSatirlari([...new Set(yeni.flatMap((o) => (o.zincir || []).map((x) => Number(x.ProcessId))))]);
      for (const o of yeni) {
        const anahtar = `${o.tur}:${o.s ? o.s.ProcessId : "sunucu"}:${o.adres}:${o.port}`;
        const zincir = (o.zincir || []).map((x) => ({ ...x, komut: komutlar.get(Number(x.ProcessId)) || "" }));
        // Motor/model: zincirdeki en yakın tanınabilir süreçten (ör. python.exe muzik_efekt.py → chrome.exe)
        let tanim = { motor: "", betik: "", model: "", icerde: false };
        for (let i = zincir.length - 1; i >= 0; i--) {
          const t = surecTanimi(zincir[i], zincir[i].komut);
          if (!tanim.motor || tanim.motor.startsWith("Uygulama klasörü")) tanim = { ...t, model: t.model || tanim.model };
          if (!tanim.model && t.model) tanim.model = t.model;
          if (t.betik || /motor|Python/.test(t.motor)) { if (!tanim.betik) tanim.betik = t.betik; if (!tanim.motor || tanim.motor.startsWith("Uygulama")) tanim.motor = t.motor; }
        }
        const s = o.s;
        const yol = s ? String(s.ExecutablePath || "") : process.execPath;
        const icerde = yol && path.resolve(yol).toLowerCase().startsWith(path.resolve(ROOT).toLowerCase());
        const goreli = icerde ? path.relative(ROOT, yol) : yol;
        if (s) await durdur(s.ProcessId);
        const tur = o.tur;
        const program = s ? String(s.Name || "?") : "Uygulama sunucusu";
        const yer = adresTuru(o.adres);
        const baslik = tur === "cikis" ? `Riskli bağlantı engellendi: ${tanim.motor || program} internete bağlanmaya çalıştı`
          : tur === "giris" ? (o.sunucu ? `Dışarıdan uygulamaya bağlantı geldi (${yer})` : `Dışarıdan bağlantı engellendi: ${tanim.motor || program} dışarıdan bağlantı kabul etti`)
          : `Açık kapı engellendi: ${tanim.motor || program} ağa açık bir port dinlemeye başladı`;
        const ayrinti = [
          `Program: ${program}${goreli ? ` (${goreli})` : ""}`,
          tanim.betik ? `Betik: ${tanim.betik}` : "",
          tanim.model ? `Model: ${tanim.model}` : "",
          tur === "cikis" ? `Hedef: ${o.adres}:${o.port} (${yer})` : tur === "giris" ? `Gelen: ${o.adres} → port ${o.port} (${yer})` : `Dinlenen: ${o.adres}:${o.port} ${o.protokol || "TCP"} (ağa açık)`,
          zincir.length > 1 ? `Başlatan zincir: uygulama → ${zincir.map((x) => x.Name).join(" → ")}` : "",
        ].filter(Boolean);
        const u = { id: crypto.randomBytes(5).toString("hex"), anahtar, tur, zaman: new Date().toISOString(), program, yol: goreli, motor: tanim.motor, model: tanim.model, betik: tanim.betik,
          adres: o.adres, port: o.port, yer, baslik, ayrinti, durduruldu: Boolean(s), okundu: false,
          // İzin yalnızca dışarı çıkış için verilebilir; açık kapı ve dışarıdan giriş her zaman engellenir
          izinVerilebilir: tur === "cikis" && Boolean(yol), _tamYol: yol,
          // python.exe gibi ortak yorumlayıcıya izin, o yorumlayıcıyı kullanan TÜM motorları internete açar
          ortakYorumlayici: /^(python|pythonw|python3|node|pwsh|powershell|cmd)\.exe$/i.test(String(program)) };
        uyarilar.push(u);
        if (uyarilar.length > 50) uyarilar.shift();
        motorGunlugu(`[ağ gözcüsü] UYARI: ${baslik} — ${ayrinti.join("; ")}${s ? "; süreç durduruldu" : ""}`);
      }
    } finally { gozcuCalisiyor = false; }
  }
  if (WIN) {
    const z = setInterval(() => { gozle().catch(() => {}); }, 20000);
    if (z.unref) z.unref();
    const d = setTimeout(() => { kalkanDenetle().catch(() => {}); }, 15000);
    if (d.unref) d.unref();
    const d2 = setInterval(() => { kalkanDenetle().catch(() => {}); }, 10 * 60 * 1000);
    if (d2.unref) d2.unref();
  }

  function ozet() {
    return {
      ok: true,
      windows: WIN,
      kuruluyor,
      kalkan: { ...(() => {
          const i = isaretOku();
          const kural = i && i.kapali ? 0 : Math.max(durum.korunan.length, Number(i && i.kural) || 0);
          const son = i && i.sonEsitleme ? Date.parse(i.sonEsitleme) : 0;
          const duvar = i && typeof i.duvarAcik === "boolean" ? i.duvarAcik : durum.guvenlikDuvariAcik;
          return { aktif: Boolean(i && !i.kapali && kural > 0 && duvar !== false), kapali: Boolean(i && i.kapali), guvenlikDuvariAcik: duvar, sonEsitleme: i ? i.sonEsitleme : null,
            gorevGecikti: Boolean(i && son && Date.now() - son > 6 * 60 * 60 * 1000), kuralSayisi: kural };
        })(),
        denetlendi: durum.denetlendi, gorev: Boolean(durum.gorev || (isaretOku() || {}).gorev), korunanSayi: durum.korunan.length, korumasizSayi: durum.korumasiz.length,
        korumasiz: durum.korumasiz.slice(0, 30).map((p) => path.relative(ROOT, p)), hata: durum.hata },
      gozcu: { calisiyor: WIN },
      uyarilar: uyarilar.filter((u) => !u.okundu).map(({ anahtar, _tamYol, ...u }) => u),
      izinler: izinOku().map((i) => ({ program: String(i.program || ""), goreli: (() => { const y = String(i.program || ""); return y.toLowerCase().startsWith(path.resolve(ROOT).toLowerCase()) ? path.relative(ROOT, y) : y; })(), tarih: i.tarih || "", aciklama: i.aciklama || "" })),
    };
  }

  async function handle(req, res) {
    const yol = req.url.split("?")[0];
    if (!yol.startsWith("/api/ag-kalkani")) return false;
    try {
      if (yol === "/api/ag-kalkani" && req.method === "GET") {
        if (/[?&]denetle=1/.test(req.url)) await kalkanDenetle();
        json(res, 200, ozet());
        return true;
      }
      // Tamamen kaldırma yalnızca uygulamayı silerken (yönetici olarak ag-kalkani.ps1 -Islem Kaldir)
      if (yol === "/api/ag-kalkani/kur" && req.method === "POST") { await kalkaniKur(); json(res, 200, ozet()); return true; }
      // Kapatma/açma: yalnızca yönetici (serve.cjs giriş kapısı) ve her seferinde Windows yönetici izni (UAC)
      if (yol === "/api/ag-kalkani/kapat" && req.method === "POST") { await yonetimIslemi("Kapat"); json(res, 200, ozet()); return true; }
      if (yol === "/api/ag-kalkani/ac" && req.method === "POST") { await yonetimIslemi("Ac"); json(res, 200, ozet()); return true; }
      // İzin: yalnızca yönetici (serve.cjs giriş kapısı) ve Windows yönetici izni (UAC); liste korumalı klasörde tutulur
      if (yol === "/api/ag-kalkani/izin-ver" && req.method === "POST") {
        const g = await readJsonBody(req, res); if (!g) return true;
        const u = uyarilar.find((x) => x.id === String(g.id || ""));
        if (!u || !u.izinVerilebilir || !u._tamYol) { json(res, 400, { ok: false, error: "Bu uyarı için izin verilemez (yalnızca dışarı çıkış uyarılarına izin verilebilir)." }); return true; }
        await yonetimIslemi("Izin", { Program: u._tamYol, Aciklama: `${u.motor || u.program}${u.model ? " / " + u.model : ""}` });
        u.okundu = true;
        json(res, 200, ozet());
        return true;
      }
      if (yol === "/api/ag-kalkani/izin-kaldir" && req.method === "POST") {
        const g = await readJsonBody(req, res); if (!g) return true;
        const program = String(g.program || "");
        if (!izinOku().some((i) => String(i.program || "").toLowerCase() === program.toLowerCase())) { json(res, 404, { ok: false, error: "Bu program izin listesinde yok." }); return true; }
        await yonetimIslemi("IzinKaldir", { Program: program });
        json(res, 200, ozet());
        return true;
      }
      if (yol === "/api/ag-kalkani/uyari-kapat" && req.method === "POST") {
        const g = await readJsonBody(req, res); if (!g) return true;
        for (const u of uyarilar) if (!g.id || u.id === g.id) u.okundu = true;
        json(res, 200, ozet());
        return true;
      }
      json(res, 404, { ok: false, error: "Bilinmeyen uç nokta" });
      return true;
    } catch (err) {
      json(res, err.status || 500, { ok: false, error: err.message || String(err) });
      return true;
    }
  }

  return { handle, kalkanDenetle, gozle, programlar, ozet, _analiz: analiz, _surecTanimi: surecTanimi };
};
