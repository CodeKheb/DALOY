import { access, readFile } from "node:fs/promises";
import { spawn } from "node:child_process";
import { fileURLToPath } from "node:url";
import path from "node:path";

const projectRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const rulesFile = path.join(projectRoot, "rules", "database.rules.json");

try {
  await access(rulesFile);
} catch {
  console.error(`\nMissing exact rules file: ${rulesFile}`);
  console.error("Copy the complete currently published RTDB rules JSON from Firebase Console → Realtime Database → Rules.");
  console.error("Do not substitute guessed or sample rules. See rules/README.md for the safe local setup.\n");
  process.exit(2);
}

try {
  const rules = JSON.parse(await readFile(rulesFile, "utf8"));
  if (!rules || typeof rules !== "object" || Array.isArray(rules)) {
    throw new Error("the file must contain a JSON object");
  }
} catch (error) {
  console.error(`Invalid rules JSON in ${rulesFile}: ${error.message}`);
  process.exit(2);
}

const projectId = "demo-daloy-rtdb-rules-tests";
if (!projectId.startsWith("demo-")) {
  throw new Error("Safety guard: emulator project ID must start with demo-.");
}

const firebaseCli = path.join(projectRoot, "node_modules", "firebase-tools", "lib", "bin", "firebase.js");
const vitestCli = path.join(projectRoot, "node_modules", "vitest", "vitest.mjs");
const testCommand = `"${process.execPath}" "${vitestCli}" run`;
const child = spawn(process.execPath, [
  firebaseCli, "emulators:exec", "--only", "database",
  "--project", projectId, "--config", path.join(projectRoot, "firebase.json"), testCommand,
], {
  cwd: projectRoot,
  stdio: "inherit",
  env: {
    ...process.env,
    GCLOUD_PROJECT: projectId,
    FIREBASE_DATABASE_EMULATOR_HOST: "127.0.0.1:9000",
  },
});

child.on("error", (error) => {
  console.error(`Could not start the local Firebase emulator: ${error.message}`);
  console.error("Run npm install first, then retry npm test.");
  process.exitCode = 1;
});

child.on("exit", (code, signal) => {
  if (signal) {
    console.error(`Emulator test process stopped by ${signal}.`);
    process.exitCode = 1;
  } else {
    process.exitCode = code ?? 1;
  }
});
