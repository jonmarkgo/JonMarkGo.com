import { test } from "node:test";
import assert from "node:assert/strict";
import { resolveCommand, notFoundHtml } from "../assets/js/terminal.mjs";

const avail = ["help", "about", "talks", "podcasts", "writing", "press", "awards", "contact", "sudo"];

test("aliases and normalization", () => {
  assert.deepEqual(resolveCommand("  Talks ", avail), { kind: "template", id: "talks" });
  assert.deepEqual(resolveCommand("whoami", avail), { kind: "template", id: "about" });
  assert.deepEqual(resolveCommand("cat   about.txt", avail), { kind: "template", id: "about" });
  assert.deepEqual(resolveCommand("ls", avail), { kind: "template", id: "help" });
});

test("clear, empty, sudo", () => {
  assert.deepEqual(resolveCommand("clear", avail), { kind: "clear" });
  assert.deepEqual(resolveCommand("   ", avail), { kind: "empty" });
  assert.deepEqual(resolveCommand("sudo rm -rf /", avail), { kind: "template", id: "sudo" });
});

test("unknown command", () => {
  assert.deepEqual(resolveCommand("vim notes", avail), { kind: "notfound", name: "vim" });
  assert.deepEqual(resolveCommand("press", ["help"]), { kind: "notfound", name: "press" });
});

test("notFoundHtml escapes input", () => {
  const html = notFoundHtml('<img src=x onerror=alert(1)>');
  assert.ok(!html.includes("<img"));
  assert.ok(html.includes("&lt;img"));
});
