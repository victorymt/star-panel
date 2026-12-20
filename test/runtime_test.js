const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

const root = fs.mkdtempSync(path.join(os.tmpdir(), "star-panel-runtime-"));
const visual = process.argv.includes("--visual");
const screenshotDir = path.join(os.tmpdir(), "star-panel-visual");
try {
  if (visual) fs.mkdirSync(screenshotDir, { recursive: true });
  fs.copyFileSync(path.join(__dirname, visual ? "visual.qml" : "runtime.qml"), path.join(root, "shell.qml"));
  fs.cpSync(path.resolve(__dirname, "../src"), path.join(root, "src"), { recursive: true });
  if (!visual) {
    fs.mkdirSync(path.join(root, ".config/star-panel"), { recursive: true });
    const legacy = path.join(root, ".config/hypr/scripts/quickshell");
    fs.mkdirSync(legacy, { recursive: true });
    fs.writeFileSync(path.join(legacy, "qs_colors.json"), JSON.stringify({ blue: "#bbccdd" }));
  }
  const fakeCli = path.join(root, "fake-starcatch");
  fs.copyFileSync(path.join(__dirname, "fake_starcatch.js"), fakeCli);
  fs.chmodSync(fakeCli, 0o700);
  for (const mode of ["empty", "invalid", "fail"]) {
    fs.symlinkSync(fakeCli, path.join(root, mode + "-starcatch"));
  }
  fs.writeFileSync(path.join(root, "src/clipboard-image.sh"), [
    "#!/usr/bin/env bash", "set -eu",
    'if [ "$1" = capture ]; then',
    '  sleep 0.3',
    '  mkdir -p "$2"',
    '  touch "$2/runtime-image.png"',
    '  printf "%s\\n" "$2/runtime-image.png"',
    'elif [ "$1" = cleanup ]; then',
    '  shift 2',
    '  rm -f -- "$@"',
    'fi'
  ].join("\n"), { mode: 0o700 });
  const runtimeDir = path.join(root, "runtime");
  fs.mkdirSync(runtimeDir, { mode: 0o700 });
  const commandLog = path.join(root, "commands.jsonl");
  const env = { ...process.env, HOME: root, XDG_CONFIG_HOME: path.join(root, "config"),
    XDG_CACHE_HOME: path.join(root, "cache"), QT_QPA_PLATFORM: visual ? "wayland" : "offscreen",
    STARCATCH_BIN: fakeCli, TEST_COMMAND_LOG: commandLog, TEST_ROOT: root,
    TEST_SCREENSHOTS: screenshotDir };
  if (!visual) {
    env.XDG_RUNTIME_DIR = runtimeDir;
    delete env.WAYLAND_DISPLAY;
  }
  const result = spawnSync("quickshell", ["-p", path.join(root, "shell.qml")], {
    env,
    encoding: "utf8", timeout: 45000
  });
  process.stdout.write(result.stdout || "");
  process.stderr.write(result.stderr || "");
  if (result.error) throw result.error;
  if (result.status !== 0 || !/"failed":0/.test(result.stdout + result.stderr)) process.exitCode = 1;
  if (/WARN scene:|ERROR:/.test(result.stdout + result.stderr)) process.exitCode = 1;
  const calls = fs.existsSync(commandLog)
    ? fs.readFileSync(commandLog, "utf8").trim().split("\n").map(JSON.parse) : [];
  for (const text of visual ? [] : ["single-capture", "single-save"]) {
    if (calls.filter(call => call.text === text).length !== 1) {
      console.error("Expected exactly one write for", text);
      process.exitCode = 1;
    }
  }
  if (visual) {
    for (const file of ["wide", "wide-edit", "default", "default-edit", "narrow", "narrow-edit"]) {
      const png = fs.readFileSync(path.join(screenshotDir, file + ".png"));
      if (png.length < 1000 || png.readUInt32BE(16) < 200 || png.readUInt32BE(20) < 200)
        throw new Error("Invalid screenshot: " + file);
    }
    console.log("Screenshots: " + screenshotDir);
  }
} finally {
  fs.rmSync(root, { recursive: true, force: true });
}
