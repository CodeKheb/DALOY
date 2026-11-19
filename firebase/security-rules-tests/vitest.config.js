import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    include: ["tests/**/*.test.js"],
    testTimeout: 15_000,
    hookTimeout: 15_000,
    reporters: ["verbose", ["json", { outputFile: "reports/results.json" }]],
  },
});
