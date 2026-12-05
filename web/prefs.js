// The page's language and theme: the thin JS around I18n.bend, which holds
// every Spanish word (the page's own text, by its data-t keys, and the
// sentences the page makes as it goes) and decides how a sentence is said.
// This only applies it: index.html's marked pieces (data-t: their inside;
// data-ta: their aria-label), the title, the two buttons in the corner, and
// whoever listens (App.bend through the host's "lang", own.js, colors.js,
// the 3D cube's colors). The choices are kept in localStorage; the first
// ones (index.html's head script) are the device's.
import I from "./I18n.bend";

const LANG = "elcubo.lang";
const THEME = "elcubo.theme";
const root = document.documentElement;
const keep = (k, v) => {
  try {
    localStorage.setItem(k, v);
  } catch {}
};

let lang = root.lang === "es" ? "es" : "en";
const langHooks = [];
const themeHooks = [];

// s, a sentence the page made in English, in the page's language
export const T = (s) => (lang === "en" || !s ? s : I["i18n.tr"](lang, String(s)));

// index.html's pieces: as the page has them in English (kept the first time),
// or I18n.bend's Spanish
const first = new Map();
const firstAria = new Map();
const firstHead = { title: document.title, desc: document.querySelector('meta[name="description"]')?.content ?? "" };
const es = (k) => (lang === "es" ? I["i18n.html"](k) : "");
const page = () => {
  for (const el of document.querySelectorAll("[data-t]")) {
    if (!first.has(el)) first.set(el, el.innerHTML);
    const html = es(el.dataset.t) || first.get(el);
    if (el.innerHTML !== html) el.innerHTML = html;
  }
  for (const el of document.querySelectorAll("[data-ta]")) {
    if (!firstAria.has(el)) firstAria.set(el, el.getAttribute("aria-label") ?? "");
    el.setAttribute("aria-label", es(el.dataset.ta) || firstAria.get(el));
  }
  document.title = es("title") || firstHead.title;
  document.querySelector('meta[name="description"]')?.setAttribute("content", es("desc") || firstHead.desc);
  root.style.setProperty("--t-yours", JSON.stringify(es("yours") || "yours"));
  root.lang = lang;
  // the button says the other language, in that language
  const b = document.getElementById("lang-btn");
  if (b) {
    b.textContent = lang === "es" ? "EN" : "ES";
    b.lang = lang === "es" ? "en" : "es";
    b.setAttribute("aria-label", lang === "es" ? "Read in English" : "Leer en español");
    b.title = b.getAttribute("aria-label");
  }
  themeButton();
};

const dark = () => root.dataset.theme === "dark";
const themeButton = () => {
  const b = document.getElementById("theme-btn");
  if (!b) return;
  b.setAttribute("aria-pressed", String(dark()));
  b.setAttribute("aria-label", T("Dark mode"));
  b.title = T(dark() ? "Light mode" : "Dark mode");
  document.querySelector('meta[name="theme-color"]')?.setAttribute("content", getComputedStyle(root).getPropertyValue("--paper").trim() || "#efe7d6");
};

const setLang = (l) => {
  lang = l === "es" ? "es" : "en";
  keep(LANG, lang);
  page();
  langHooks.forEach((h) => h(lang));
};
const setTheme = (t) => {
  root.dataset.theme = t === "dark" ? "dark" : "light";
  keep(THEME, root.dataset.theme);
  themeButton();
  themeHooks.forEach((h) => h(dark()));
};

export const prefs = {
  lang: () => lang,
  dark,
  // h(lang) after each change of language (the page's pieces already in it)
  onLang: (h) => langHooks.push(h),
  // h(dark) after each change of theme
  onTheme: (h) => themeHooks.push(h),
  // Spanish text in the colors of a scheme's faces (Scheme.bend's sc.faces.of)
  sayEs: (faces, t) => I["i18n.say"](faces, t),
};

document.getElementById("lang-btn")?.addEventListener("click", () => setLang(lang === "es" ? "en" : "es"));
document.getElementById("theme-btn")?.addEventListener("click", () => setTheme(dark() ? "light" : "dark"));
// a choice made in another tab of the page is this one's too
addEventListener("storage", (e) => {
  if (e.key === LANG && (e.newValue === "es" || e.newValue === "en") && e.newValue !== lang) setLang(e.newValue);
  if (e.key === THEME && (e.newValue === "dark" || e.newValue === "light") && e.newValue !== root.dataset.theme) setTheme(e.newValue);
});
// the device's theme, followed while the visitor has not picked one
matchMedia("(prefers-color-scheme: dark)").addEventListener?.("change", (m) => {
  let k = null;
  try {
    k = localStorage.getItem(THEME);
  } catch {}
  if (k !== "dark" && k !== "light") {
    root.dataset.theme = m.matches ? "dark" : "light";
    themeButton();
    themeHooks.forEach((h) => h(dark()));
  }
});

page();
root.classList.remove("i18n-wait");
