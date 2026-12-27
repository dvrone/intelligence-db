// Loaded in <head> so the page never flashes the wrong theme.
(() => {
  const root = document.documentElement;
  const system = matchMedia("(prefers-color-scheme: light)");
  const saved = () => { try { return localStorage.getItem("theme"); } catch { return null; } };
  const apply = theme => root.dataset.theme = theme || (system.matches ? "light" : "dark");
  apply(saved());
  system.addEventListener("change", () => apply(saved()));
  document.addEventListener("click", event => {
    if (event.target.closest("#theme")) {
      apply(root.dataset.theme === "dark" ? "light" : "dark");
      try { localStorage.setItem("theme", root.dataset.theme); } catch {}
      document.dispatchEvent(new Event("themechange"));
    }
    const menu = event.target.closest("#menu");
    if (menu) menu.setAttribute("aria-expanded", menu.closest("nav").classList.toggle("open"));
  });
})();
