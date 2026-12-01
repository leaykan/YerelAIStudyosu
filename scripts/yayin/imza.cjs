#!/usr/bin/env node
// Yerel AI Stüdyosu - sürüm imzası (RSA-3072, SHA-256, PKCS#1 v1.5)
//
// Amaç: GitHub hesabı ele geçirilse bile sahte bir sürüm kurulmasın. Sürümdeki SHA256SUMS.txt, yalnızca geliştiricinin
// bilgisayarında (parolayla şifreli) duran özel anahtarla imzalanır; Kurulum.bat ve uygulama içi güncelleme imzayı
// koda gömülü AÇIK anahtarla doğrular. SHA256SUMS.txt zip'in ve Kurulum.bat'ın özetlerini içerdiği için imza ikisini de kapsar.
//
//   node imza.cjs anahtar <klasör>                 Bir kez: anahtar çifti oluşturur (parola sorar). Özel anahtar ASLA depoya konmaz.
//   node imza.cjs imzala <paket klasörü> <özel.pem>  Her sürümde: SHA256SUMS.txt -> SHA256SUMS.txt.sig (parola sorar)
//   node imza.cjs dogrula <paket klasörü> <açık.pem> İmzayı denetler
//   node imza.cjs bilgi <açık.pem>                  Kurulum.bat'a gömülecek değerleri ve parmak izini yazar
//   node imza.cjs gom <açık.pem>                    Açık anahtarı uygulamaya gömer: scripts/server/surum-imza-acik-anahtari.txt
//                                                   ve Kurulum.bat'taki $ImzaModulus / $ImzaUs / $ImzaParmakIzi
"use strict";
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");

const OZEL_AD = "yerel-ai-imza-OZEL-anahtar.pem";
const ACIK_AD = "yerel-ai-imza-acik-anahtar.pem";

function cik(m) { console.error("\n  HATA: " + m + "\n"); process.exit(1); }

// Gizli parola girişi (yazılanlar ekranda görünmez)
function sifreSor(soru) {
  return new Promise((ok) => {
    const giris = process.stdin;
    process.stdout.write(soru);
    if (!giris.isTTY) { let v = ""; giris.setEncoding("utf8"); giris.on("data", (d) => { v += d; }); giris.on("end", () => ok(v.replace(/\r?\n$/, ""))); return; }
    let v = "";
    giris.setRawMode(true); giris.resume(); giris.setEncoding("utf8");
    const dinle = (ch) => {
      for (const c of ch) {
        if (c === "\r" || c === "\n") { giris.setRawMode(false); giris.pause(); giris.removeListener("data", dinle); process.stdout.write("\n"); ok(v); return; }
        if (c === "\u0003") { process.stdout.write("\n"); process.exit(1); }
        if (c === "\u0008" || c === "\u007f") { v = v.slice(0, -1); continue; }
        v += c;
      }
    };
    giris.on("data", dinle);
  });
}

function parmakIzi(acikPem) {
  const der = crypto.createPublicKey(acikPem).export({ type: "spki", format: "der" });
  const h = crypto.createHash("sha256").update(der).digest("hex").toUpperCase();
  return h.slice(0, 32).match(/.{4}/g).join(" ");
}
function acikBilgi(acikPem) {
  const jwk = crypto.createPublicKey(acikPem).export({ format: "jwk" });
  const b64 = (s) => Buffer.from(s, "base64url").toString("base64");
  return { modulus: b64(jwk.n), us: b64(jwk.e), parmakIzi: parmakIzi(acikPem) };
}

async function anahtar(klasor) {
  if (!klasor) cik("Klasör belirtin.");
  fs.mkdirSync(klasor, { recursive: true });
  const ozelYol = path.join(klasor, OZEL_AD), acikYol = path.join(klasor, ACIK_AD);
  if (fs.existsSync(ozelYol)) cik(`Bu klasörde zaten bir özel anahtar var: ${ozelYol}\n  Var olan anahtarın üzerine yazılmaz (yazılırsa eski sürümler doğrulanamaz).`);
  console.log("\n  Özel anahtar parolayla şifrelenir. Parolayı UNUTMAYIN: unutulursa yeni sürümler imzalanamaz.");
  const p1 = await sifreSor("  Parola (en az 12 karakter): ");
  if (p1.length < 12) cik("Parola en az 12 karakter olmalı.");
  const p2 = await sifreSor("  Parola (tekrar): ");
  if (p1 !== p2) cik("Parolalar aynı değil.");
  const { publicKey, privateKey } = crypto.generateKeyPairSync("rsa", {
    modulusLength: 3072, publicExponent: 0x10001,
    publicKeyEncoding: { type: "spki", format: "pem" },
    privateKeyEncoding: { type: "pkcs8", format: "pem", cipher: "aes-256-cbc", passphrase: p1 },
  });
  fs.writeFileSync(ozelYol, privateKey, { mode: 0o600 });
  fs.writeFileSync(acikYol, publicKey);
  console.log(`\n  Oluşturuldu:\n    ÖZEL (gizli, depoya KOYMAYIN, yedekleyin): ${ozelYol}\n    AÇIK (paylaşılabilir):                    ${acikYol}`);
  console.log(`\n  Parmak izi: ${parmakIzi(publicKey)}\n`);
}

async function imzala(paket, ozelYol) {
  const sums = path.join(paket || "", "SHA256SUMS.txt");
  if (!fs.existsSync(sums)) cik(`SHA256SUMS.txt bulunamadı: ${sums}`);
  if (!ozelYol || !fs.existsSync(ozelYol)) cik(`Özel anahtar bulunamadı: ${ozelYol}`);
  const veri = fs.readFileSync(sums);
  const parola = await sifreSor("  İmza anahtarının parolası: ");
  let ozel;
  try { ozel = crypto.createPrivateKey({ key: fs.readFileSync(ozelYol, "utf8"), passphrase: parola }); }
  catch (_) { cik("Parola yanlış ya da anahtar dosyası bozuk."); }
  const imza = crypto.sign("sha256", veri, { key: ozel, padding: crypto.constants.RSA_PKCS1_PADDING });
  const acikPem = crypto.createPublicKey(ozel).export({ type: "spki", format: "pem" });
  if (!crypto.verify("sha256", veri, { key: acikPem, padding: crypto.constants.RSA_PKCS1_PADDING }, imza)) cik("İmza doğrulanamadı.");
  fs.writeFileSync(path.join(paket, "SHA256SUMS.txt.sig"), imza.toString("base64") + "\n");
  console.log(`\n  İmzalandı: ${path.join(paket, "SHA256SUMS.txt.sig")}\n  Parmak izi: ${parmakIzi(acikPem)}`);
  // Uygulamaya gömülü açık anahtarla da denetle (yanlış anahtarla imzalamayı yakalar)
  const gomulu = path.join(__dirname, "..", "server", "surum-imza-acik-anahtari.txt");
  if (fs.existsSync(gomulu)) {
    const ok = crypto.verify("sha256", veri, { key: fs.readFileSync(gomulu, "utf8"), padding: crypto.constants.RSA_PKCS1_PADDING }, imza);
    console.log(ok ? "  Uygulamadaki açık anahtarla da doğrulandı.\n" : "  UYARI: uygulamadaki açık anahtar (scripts/server/surum-imza-acik-anahtari.txt) bu imzayı DOĞRULAMIYOR!\n");
    if (!ok) process.exit(2);
  }
}

function dogrula(paket, acikYol) {
  const veri = fs.readFileSync(path.join(paket, "SHA256SUMS.txt"));
  const imza = Buffer.from(fs.readFileSync(path.join(paket, "SHA256SUMS.txt.sig"), "utf8").trim(), "base64");
  const ok = crypto.verify("sha256", veri, { key: fs.readFileSync(acikYol, "utf8"), padding: crypto.constants.RSA_PKCS1_PADDING }, imza);
  console.log(ok ? "  İMZA GEÇERLİ" : "  İMZA GEÇERSİZ");
  process.exit(ok ? 0 : 2);
}

function gom(acikYol) {
  if (!acikYol || !fs.existsSync(acikYol)) cik(`Açık anahtar bulunamadı: ${acikYol}`);
  const pem = fs.readFileSync(acikYol, "utf8");
  if (/PRIVATE/.test(pem)) cik("Bu bir ÖZEL anahtar! Yalnızca açık anahtar gömülür.");
  const b = acikBilgi(pem);
  const kok = path.join(__dirname, "..", "..");
  fs.writeFileSync(path.join(kok, "scripts", "server", "surum-imza-acik-anahtari.txt"), pem);
  const bat = path.join(kok, "Kurulum.bat");
  let t = fs.readFileSync(bat, "utf8");
  const yaz = (ad, deger) => {
    const re = new RegExp(`^\\$${ad} = '[^']*'`, "m");
    if (!re.test(t)) cik(`Kurulum.bat içinde $${ad} satırı yok.`);
    t = t.replace(re, `$${ad} = '${deger}'`);
  };
  yaz("ImzaModulus", b.modulus); yaz("ImzaUs", b.us); yaz("ImzaParmakIzi", b.parmakIzi);
  fs.writeFileSync(bat, t);
  console.log(`\n  Açık anahtar gömüldü.\n  Parmak izi: ${b.parmakIzi}\n  (Bu parmak izini README'de ve video açıklamasında yayımlayın.)\n`);
}

(async () => {
  const [, , komut, a, b] = process.argv;
  if (komut === "anahtar") await anahtar(a);
  else if (komut === "imzala") await imzala(a, b);
  else if (komut === "dogrula") dogrula(a, b);
  else if (komut === "gom") gom(a);
  else if (komut === "bilgi") console.log(JSON.stringify(acikBilgi(fs.readFileSync(a, "utf8")), null, 2));
  else { console.log("Kullanım: node imza.cjs anahtar <klasör> | imzala <paket klasörü> <özel.pem> | dogrula <paket klasörü> <açık.pem> | bilgi <açık.pem>"); process.exit(1); }
})();
