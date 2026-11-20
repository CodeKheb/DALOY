import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["tests/**/*.test.js"],
    // Every file shares one emulator project and clears the database, so files
    // must not run concurrently.
    fileParallelism: false,
    testTimeout: 15_000,
    hookTimeout: 15_000,
    reporters: ["verbose", ["json", { outputFile: "reports/results.json" }]],
  },
});
