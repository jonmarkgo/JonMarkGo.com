// The homepage prompt. Progressive enhancement only: every command's output already
// exists as a <template id="cmd-NAME"> rendered at build time from the same includes
// as the list pages, so this file just picks a template and appends it.

export const ALIASES = {
  ls: "help", man: "help", "?": "help",
  whoami: "about", bio: "about", links: "contact",
};

const PROMPT_HTML =
  '<span class="p">jon@nyc<span class="dim">:</span><span class="path">~</span>$</span> ';

// Accepts what the page shows ("ls -t talks/ | head -5", "cat press.log", "ls ~/links"),
// plain names ("talks"), and a known command followed by junk ("help me").
export function resolveCommand(input, available) {
  const cmd = input.trim().toLowerCase().replace(/\s+/g, " ");
  if (!cmd) return { kind: "empty" };
  if (cmd === "clear") return { kind: "clear" };
  if (/^sudo( |$)/.test(cmd)) return available.includes("sudo") ? { kind: "template", id: "sudo" } : { kind: "notfound", name: "sudo" };

  const known = (name) => {
    const id = ALIASES[name] ?? name;
    return available.includes(id) ? id : null;
  };
  const words = cmd.split("|")[0].trim().split(" ");
  const [first] = words;
  const last = words[words.length - 1].replace(/^~\//, "").replace(/\/$/, "").replace(/\.(txt|log|md)$/, "");

  const id = known(words.join(" ")) ??
    ((first === "ls" || first === "cat") && words.length > 1 ? known(last) : null) ??
    known(first);
  return id ? { kind: "template", id } : { kind: "notfound", name: first };
}

const escapeHtml = (s) =>
  s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);

export function notFoundHtml(name) {
  return `<div class="blk"><span class="pk">${escapeHtml(name)}: command not found.</span> ` +
    `<span class="dim">try</span> <button class="cmd" data-run="help">help</button></div>`;
}

export function initTerminal(doc) {
  const log = doc.getElementById("log");
  const input = doc.getElementById("prompt-input");
  if (!log || !input) return;
  const available = [...doc.querySelectorAll('template[id^="cmd-"]')].map((t) => t.id.slice(4));

  function run(raw) {
    const r = resolveCommand(raw, available);
    if (r.kind === "empty") return;
    if (r.kind === "clear") { log.replaceChildren(); return; }

    const echo = doc.createElement("p");
    echo.className = "line";
    echo.innerHTML = PROMPT_HTML;            // static markup only
    echo.append(raw.trim());                 // user input goes in as text, never HTML
    log.append(echo);

    if (r.kind === "template") log.append(doc.getElementById("cmd-" + r.id).content.cloneNode(true));
    else log.insertAdjacentHTML("beforeend", notFoundHtml(r.name));
    input.scrollIntoView({ block: "center" });
  }

  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter") { run(input.value); input.value = ""; }
  });
  doc.addEventListener("click", (e) => {
    const chip = e.target.closest("[data-run]");
    if (!chip) return;
    run(chip.dataset.run);
    // Don't pop the on-screen keyboard over the output on phones.
    if (doc.defaultView.matchMedia("(pointer: fine)").matches) input.focus({ preventScroll: true });
  });
  doc.querySelectorAll("[data-js]").forEach((el) => { el.hidden = false; });
}
