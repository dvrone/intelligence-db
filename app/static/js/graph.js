(async () => {
  const box = document.getElementById("graph");
  const data = await (await fetch(box.dataset.url)).json();
  if (!data.edges.length) {
    box.textContent = "No connections to show. Add a connection between two records.";
    return;
  }
  const colors = {person: "#c8a75f", organization: "#6fa8dc", location: "#7fbf8e", digital_account: "#b79bd6"};
  const css = name => getComputedStyle(document.documentElement).getPropertyValue(name).trim();
  document.addEventListener("themechange", () => location.reload());
  const cy = cytoscape({
    container: box,
    elements: data,
    style: [
      {selector: "node", style: {label: "data(label)", color: css("--text"), "font-size": 11, "text-valign": "bottom", "text-margin-y": 4,
        "background-color": node => colors[node.data("type")]}},
      {selector: "node[type='organization']", style: {shape: "rectangle"}},
      {selector: "node[type='location']", style: {shape: "triangle"}},
      {selector: "node[type='digital_account']", style: {shape: "diamond"}},
      {selector: "edge", style: {label: "data(label)", color: css("--muted"), "font-size": 10, "text-rotation": "autorotate",
        width: 1.5, "line-color": css("--muted"), "line-style": "dashed", "curve-style": "bezier", "target-arrow-color": css("--muted")}},
      {selector: "edge[status='confirmed']", style: {"line-style": "solid"}},
      {selector: "edge[directed=1]", style: {"target-arrow-shape": "triangle"}}
    ],
    layout: {name: "cose", animate: false, padding: 40, nodeRepulsion: 12000, idealEdgeLength: 120}
  });
  cy.on("tap", "node", event => {
    const slug = {person: "persons", organization: "organizations", location: "locations", digital_account: "digital-accounts"};
    location.assign(`/r/${slug[event.target.data("type")]}/${event.target.id().slice(1)}`);
  });
  cy.on("tap", "edge", event => location.assign(`/r/connections/${event.target.id().slice(1)}`));
})();
