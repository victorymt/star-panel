#!/usr/bin/env node
const fs = require("fs");
const path = require("path");
const args = process.argv.slice(2);
if (args[0] === "--json") args.shift();
const [type, action, id] = args;
let text = args.includes("--title") ? args[args.indexOf("--title") + 1]
  : args.includes("-c") ? args[args.indexOf("-c") + 1] : args[args.length - 1];
if (type === "pipe") text = fs.readFileSync(0, "utf8").trim();
fs.appendFileSync(process.env.TEST_COMMAND_LOG, JSON.stringify({ args, text }) + "\n");
const item = (entryId) => ({ id: entryId, title: "Title " + entryId,
  content: "Historical content", description: "Original description", priority: "P2",
  tags: [], images: [], created_at: "2020-01-01T10:00:00Z" });
const delay = String(id).includes("slow") || String(text).includes("TIMEOUT") ? 1500 : 180;
setTimeout(() => {
  const mode = path.basename(process.argv[1]);
  if (id === "empty" || mode === "empty-starcatch") return;
  if (id === "invalid" || mode === "invalid-starcatch") {
    console.log("not JSON");
    return;
  }
  if (String(text).includes("FAIL") || id === "fail" || mode === "fail-starcatch") {
    process.stderr.write("simulated failure\n");
    process.exit(2);
  }
  if (type === "export") {
    console.log(JSON.stringify({ todos: [], ideas: [item("historical")], logs: [] }));
  } else if (action === "show") {
    console.log(JSON.stringify(item(id === "mismatch" ? "wrong" : id)));
  } else if (action === "list") {
    console.log(JSON.stringify(type === "idea" ? [item("days-" + args.at(-1))] : []));
  } else {
    console.log("ok");
  }
}, delay);
