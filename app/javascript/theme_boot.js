(function () {
  try {
    var pref = localStorage.getItem("edusentrix-theme") || "light";
    var dark = pref === "dark" || (pref === "system" && window.matchMedia("(prefers-color-scheme: dark)").matches);
    document.documentElement.classList.toggle("dark", dark);
    document.documentElement.dataset.theme = pref;
  } catch (e) {}
})();
