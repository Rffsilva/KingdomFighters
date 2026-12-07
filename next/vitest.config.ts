import { defineConfig } from 'vitest/config';
export default defineConfig({
  // next/server has its own packages and test run (`npm test` in next/server, the Node server workflow): not part of this suite.
  test: { exclude: ['**/node_modules/**', 'server/**', 'dist/**', 'site/**'], coverage: { provider: 'v8', include: ['src/sim/**/*.ts', 'src/gd/**/*.ts'], reporter: ['text-summary', 'json-summary'], reportsDirectory: '/tmp/cov' } },
});
