(() => {
  const form = document.getElementById("bgg-search-form");
  const queryInput = document.getElementById("bgg-query");
  const minYearInput = document.getElementById("bgg-min-year");
  const maxYearInput = document.getElementById("bgg-max-year");
  const excludeExpansionsInput = document.getElementById("bgg-exclude-expansions");
  const statusEl = document.getElementById("bgg-search-status");
  const resultsEl = document.getElementById("bgg-search-results");

  if (!form || !queryInput || !statusEl || !resultsEl) {
    return;
  }

  function buildSearchUrl(query) {
    const params = new URLSearchParams({ query });
    if (excludeExpansionsInput) {
      params.set("exclude_expansions", String(excludeExpansionsInput.checked));
    }
    if (minYearInput && minYearInput.value.trim().length > 0) {
      params.set("min_year", minYearInput.value.trim());
    }
    if (maxYearInput && maxYearInput.value.trim().length > 0) {
      params.set("max_year", maxYearInput.value.trim());
    }
    return `/bgg/search?${params.toString()}`;
  }

  function buildAddForm(bggId) {
    const addForm = document.createElement("form");
    addForm.className = "inline-form";
    addForm.method = "post";
    addForm.action = "/boardgames";

    const csrfMeta = document.querySelector('meta[name="csrf-token"]');
    if (csrfMeta && csrfMeta.content) {
      const csrfInput = document.createElement("input");
      csrfInput.type = "hidden";
      csrfInput.name = "authenticity_token";
      csrfInput.value = csrfMeta.content;
      addForm.appendChild(csrfInput);
    }

    const hiddenInput = document.createElement("input");
    hiddenInput.type = "hidden";
    hiddenInput.name = "bgg_id";
    hiddenInput.value = String(bggId);

    const submitButton = document.createElement("button");
    submitButton.className = "btn-small";
    submitButton.type = "submit";
    submitButton.textContent = "Add";

    addForm.appendChild(hiddenInput);
    addForm.appendChild(submitButton);
    return addForm;
  }

  function buildBggLink(url) {
    const link = document.createElement("a");
    link.href = url;
    link.target = "_blank";
    link.rel = "noopener noreferrer";
    link.textContent = "View on BGG";
    return link;
  }

  function buildResultItem(game) {
    const item = document.createElement("li");
    item.className = "item-row";

    const details = document.createElement("div");

    const title = document.createElement("div");
    title.className = "item-name";
    title.textContent = game.year_published ? `${game.name} (${game.year_published})` : game.name;
    details.appendChild(title);

    if (game.bgg_url) {
      const meta = document.createElement("div");
      meta.className = "item-meta";
      meta.appendChild(buildBggLink(game.bgg_url));
      details.appendChild(meta);
    }

    item.appendChild(details);

    if (game.in_catalog) {
      const badge = document.createElement("span");
      badge.className = "badge";
      badge.textContent = "Already added";
      item.appendChild(badge);
    } else {
      item.appendChild(buildAddForm(game.bgg_id));
    }

    return item;
  }

  function renderResults(results) {
    resultsEl.replaceChildren();

    if (results.length === 0) {
      statusEl.textContent = "No boardgames found.";
      return;
    }

    statusEl.textContent = "";
    results.forEach((game) => {
      resultsEl.appendChild(buildResultItem(game));
    });
  }

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const query = queryInput.value.trim();
    if (query.length === 0) {
      resultsEl.replaceChildren();
      statusEl.textContent = "";
      return;
    }

    statusEl.textContent = "Searching BoardGameGeek...";
    resultsEl.replaceChildren();

    try {
      const response = await fetch(buildSearchUrl(query));
      const payload = await response.json();
      if (!response.ok) {
        statusEl.textContent = payload.error || "Could not search BoardGameGeek right now. Please try again.";
        return;
      }

      renderResults(payload.results || []);
    } catch (_error) {
      statusEl.textContent = "Could not search BoardGameGeek right now. Please try again.";
    }
  });
})();
