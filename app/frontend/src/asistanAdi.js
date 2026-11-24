// Arayüzde görünen asistan adı: kurulumu yapanın verdiği ad (Ayarlar / ilk kurulum sihirbazı). "Vega" yalnızca varsayılandır.
import { useEffect, useState } from "react";

let ad = "Vega";
export const asistanAdiAl = () => ad;
export function asistanAdiAyarla(yeni) {
  const a = String(yeni || "").replace(/\s+/g, " ").trim() || "Vega";
  if (a === ad) return;
  ad = a;
  try { window.dispatchEvent(new CustomEvent("yas-asistan-adi", { detail: a })); } catch (_) {}
}
export function useAsistanAdi() {
  const [a, setA] = useState(ad);
  useEffect(() => {
    const f = (e) => setA(e.detail);
    window.addEventListener("yas-asistan-adi", f);
    setA(ad);
    return () => window.removeEventListener("yas-asistan-adi", f);
  }, []);
  return a;
}
// Türkçe ilgi eki: Vega'nın, Zeus'un, Ali'nin, Gül'ün
export function ilgiEki(isim) {
  const s = String(isim || "").toLocaleLowerCase("tr");
  const unluler = s.match(/[aeıioöuüâîû]/g);
  const son = unluler ? unluler[unluler.length - 1] : "i";
  const ek = { a: "ın", ı: "ın", â: "ın", e: "in", i: "in", î: "in", o: "un", u: "un", û: "un", ö: "ün", ü: "ün" }[son] || "in";
  return /[aeıioöuüâîû]$/.test(s) ? "n" + ek : ek;
}
export const asistanIn = (isim = ad) => `${isim}'${ilgiEki(isim)}`;
