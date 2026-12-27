const file = document.getElementById("file"), check = document.getElementById("check");
const save = document.getElementById("save"), result = document.getElementById("result");
let checked = null;

file.addEventListener("change", () => { checked = null; save.disabled = true; result.textContent = ""; });
const summary = counts => Object.entries(counts).map(([name, n]) => `${name}: ${n}`).join(", ");

check.addEventListener("click", async () => {
  result.textContent = "";
  save.disabled = true;
  let body;
  try {
    body = JSON.parse(await file.files[0].text());
  } catch {
    error.textContent = "Choose a file that contains valid JSON.";
    return;
  }
  const data = await send("/api/import?dry_run=1", "POST", body);
  if (!data) return;
  checked = body;
  save.disabled = false;
  result.textContent = "Ready to import. " + summary(data.counts);
});

save.addEventListener("click", async () => {
  save.disabled = true;
  const data = await send("/api/import", "POST", checked);
  if (data) result.textContent = "Imported. " + summary(data.counts);
});
