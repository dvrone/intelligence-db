const error = document.getElementById("error");

async function send(url, method, body) {
  error.textContent = "";
  try {
    const res = await fetch(url, {method, headers: {"Content-Type": "application/json"}, body: JSON.stringify(body)});
    const data = res.status === 204 ? null : await res.text();
    if (res.ok) return data ? JSON.parse(data) : {};
    if (res.status === 401 && url !== "/login" && url !== "/recover") location.assign("/login");
    error.textContent = "Not done: " + (JSON.parse(data).error || res.status);
  } catch (e) {
    error.textContent = "Not saved: the server did not respond correctly. Check that it is running.";
  }
  error.scrollIntoView({block: "nearest"});
  return null;
}

document.querySelectorAll("form[data-url]").forEach(form => form.addEventListener("submit", async event => {
  event.preventDefault();
  const body = {};
  for (const el of form.elements) {
    if (!el.name || el.disabled) continue;
    const initial = el.tagName === "SELECT"
      ? ([...el.options].find(o => o.defaultSelected) || el.options[0]).value
      : el.defaultValue;
    // When editing, send only what changed.
    if (form.dataset.method === "PATCH" && el.value === initial) continue;
    if (form.dataset.method === "POST" && el.value === "") continue;
    const numeric = el.type === "number" || "number" in el.dataset;
    body[el.name] = numeric && el.value !== "" ? Number(el.value) : el.value;
  }
  const data = await send(form.dataset.url, form.dataset.method, body);
  if (!data) return;
  if (form.dataset.show) {
    const panel = document.getElementById(form.dataset.show);
    panel.querySelector("strong").textContent = data.recovery_key;
    panel.hidden = false;
    form.hidden = true;
    return;
  }
  if (form.dataset.go) location.assign(form.dataset.go + data.id);
  else location.reload();
}));

document.querySelectorAll("[data-post]").forEach(button => button.addEventListener("click", async () => {
  if (await send(button.dataset.post, "POST", {})) location.reload();
}));

document.getElementById("filter")?.addEventListener("input", event => {
  const term = event.target.value.toLowerCase();
  document.querySelectorAll("#records tbody tr").forEach(row => row.hidden = !row.textContent.toLowerCase().includes(term));
});

document.addEventListener("keydown", event => {
  if (event.key === "/" && !/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) {
    event.preventDefault();
    document.querySelector(".search input")?.focus();
  }
});
