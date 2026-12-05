import { defineConfig } from 'vitest/config';
export default defineConfig({
  test: { coverage: { provider: 'v8', include: ['src/sim/**/*.ts', 'src/gd/**/*.ts'], reporter: ['text-summary', 'json-summary'], reportsDirectory: '/tmp/cov' } },
});
