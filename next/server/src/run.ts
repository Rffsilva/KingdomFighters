import { start } from "./main.js";

start().catch((e) => {
  console.error(e);
  process.exit(1);
});
