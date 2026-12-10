(() => {
  const form = document.getElementById("bgg-search-form");
  const queryInput = document.getElementById("bgg-query");
  const statusEl = document.getElementById("bgg-search-status");
  const resultsEl = document.getElementById("bgg-search-results");

  if (!form || !queryInput || !statusEl || !resultsEl) {
    return;
  }

  function buildAddForm(bggId) {
    const addForm = document.createElement("form");
    addForm.method = "post";
    addForm.action = "/catalog";

    const hiddenInput = document.createElement("input");
    hiddenInput.type = "hidden";
    hiddenInput.name = "bgg_id";
    hiddenInput.value = String(bggId);

    const submitButton = document.createElement("button");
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
    const label = document.createElement("span");
    if (game.year_published) {
      label.textContent = `${game.name} (${game.year_published}) `;
    } else {
      label.textContent = `${game.name} `;
    }
    item.appendChild(label);

    if (game.bgg_url) {
      item.appendChild(buildBggLink(game.bgg_url));
      item.appendChild(document.createTextNode(" "));
    }

    if (game.in_catalog) {
      const badge = document.createElement("span");
      badge.textContent = "Already in catalog";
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
      const response = await fetch(`/bgg/search?query=${encodeURIComponent(query)}`);
      if (!response.ok) {
        throw new Error(`Search failed with status ${response.status}`);
      }

      const payload = await response.json();
      renderResults(payload.results || []);
    } catch (_error) {
      statusEl.textContent = "Could not search BoardGameGeek right now. Please try again.";
    }
  });
})();
