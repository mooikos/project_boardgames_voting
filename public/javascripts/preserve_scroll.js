(() => {
  const storageKey = `bgv:scroll:${window.location.pathname}`;
  const savedScrollY = window.sessionStorage.getItem(storageKey);

  if (savedScrollY !== null) {
    window.sessionStorage.removeItem(storageKey);
    window.scrollTo(0, Number(savedScrollY));
  }

  document.addEventListener("submit", (event) => {
    const form = event.target;
    if (!event.defaultPrevented && form?.hasAttribute("data-preserve-scroll")) {
      window.sessionStorage.setItem(storageKey, String(window.scrollY));
    }
  });
})();
