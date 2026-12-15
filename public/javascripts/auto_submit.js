(() => {
  document.addEventListener("change", (event) => {
    const control = event.target;
    if (control?.hasAttribute("data-auto-submit")) {
      control.form?.requestSubmit();
    }
  });
})();
