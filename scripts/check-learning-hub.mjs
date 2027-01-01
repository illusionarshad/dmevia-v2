import fs from "node:fs";
import vm from "node:vm";

const file = "learning-hub.html";
const html = fs.readFileSync(file, "utf8");
const scripts = [...html.matchAll(/<script(?![^>]*\\bsrc=)[^>]*>([\\s\\S]*?)<\\/script>/gi)];
if (!scripts.length) throw new Error("No inline scripts found in Learning Hub page.");
for (let i = 0; i < scripts.length; i++) {
  const source = scripts[i][1];
  if (!source.trim()) continue;
  new vm.Script(source, { filename: file + "#inline-script-" + (i + 1) });
}
console.log("Learning Hub inline JavaScript syntax passed (" + scripts.length + " script blocks).");
