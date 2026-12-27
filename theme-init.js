// thème sombre par défaut ; le choix « clair » du visiteur est respecté. Le mode photo (?vignette) reste en lumière claire.
document.body.classList.toggle("dark", localStorage.getItem("theme") !== "clair" && location.search !== "?vignette");
