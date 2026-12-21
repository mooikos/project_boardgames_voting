(() => {
  document.addEventListener("input", (event) => {
    const field = event.target;
    if (field?.dataset?.syncTarget) {
      const target = document.getElementById(field.dataset.syncTarget);
      if (target) {
        target.value = field.value;
      }
      return;
    }

    if (field?.id) {
      const slider = document.querySelector(`input[type="range"][data-sync-target="${field.id}"]`);
      if (slider && field.value.trim() !== "") {
        slider.value = field.value;
      }
    }
  });

  document.addEventListener("submit", (event) => {
    const form = event.target;
    if (!form?.hasAttribute("data-clean-query") || form.method.toLowerCase() !== "get") {
      return;
    }

    event.preventDefault();
    const params = new URLSearchParams();

    const participants = Array.from(form.querySelectorAll('input[name="participant_ids[]"]'));
    if (participants.length > 0) {
      const checked = participants.filter((input) => input.checked);
      if (checked.length === 0) {
        params.set("participants", "none");
      } else if (checked.length < participants.length) {
        checked.forEach((input) => params.append("participant_ids[]", input.value));
      }
    }

    const ownedOnly = form.querySelector("#recommender-owned-only");
    if (ownedOnly && !ownedOnly.checked) {
      params.set("owned_only", "0");
    }

    Array.from(form.elements).forEach((field) => {
      if (!field.name || field.disabled) {
        return;
      }
      if (field.name === "submitted" || field.name === "participant_ids[]" || field.id === "recommender-owned-only") {
        return;
      }
      if ((field.type === "checkbox" || field.type === "radio") && !field.checked) {
        return;
      }

      const trimmed = field.value.trim();
      if (trimmed === "") {
        return;
      }
      if (field.hasAttribute("data-default-value") && Number(trimmed) === Number(field.dataset.defaultValue)) {
        return;
      }

      params.append(field.name, trimmed);
    });

    const query = params.toString();
    const rawAction = form.getAttribute("action") || window.location.pathname;
    const [baseAction, hash] = rawAction.split("#");
    const querySuffix = query ? `?${query}` : "";
    const hashSuffix = hash ? `#${hash}` : "";
    window.location.assign(`${baseAction}${querySuffix}${hashSuffix}`);
  });
})();
