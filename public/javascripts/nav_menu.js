(() => {
  const nav = document.querySelector(".app-nav");
  if (!nav) {
    return;
  }

  const toggle = nav.querySelector(".nav-toggle");
  const accountMenu = nav.querySelector(".nav-account");

  const setDrawerOpen = (open) => {
    nav.classList.toggle("is-open", open);
    if (toggle) {
      toggle.setAttribute("aria-expanded", open ? "true" : "false");
    }
    if (accountMenu) {
      accountMenu.open = open;
    }
  };

  if (toggle) {
    toggle.addEventListener("click", () => {
      setDrawerOpen(!nav.classList.contains("is-open"));
    });
  }

  document.addEventListener("click", (event) => {
    if (accountMenu?.open && !nav.classList.contains("is-open") && !accountMenu.contains(event.target)) {
      accountMenu.open = false;
    }
  });

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") {
      return;
    }
    if (nav.classList.contains("is-open")) {
      setDrawerOpen(false);
    } else if (accountMenu?.open) {
      accountMenu.open = false;
    }
  });
})();
