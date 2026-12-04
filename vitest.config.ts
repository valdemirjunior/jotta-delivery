import { fileURLToPath } from "node:url";
import { defineConfig } from "vitest/config";

export default defineConfig({
  resolve: {
    alias: { "@": fileURLToPath(new URL("./src", import.meta.url)) },
  },
  test: {
    include: ["src/**/*.test.ts"],
    globalSetup: ["./test/supabase-local.ts"],
    // Os testes usam o mesmo banco local: um arquivo por vez.
    fileParallelism: false,
  },
});
