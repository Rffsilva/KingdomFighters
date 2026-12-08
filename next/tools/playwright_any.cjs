// Playwright from next/'s own packages, else from the tools folder the cloud sessions keep (/opt/node-tools).
try { module.exports = require("playwright"); } catch { module.exports = require("node:module").createRequire("/opt/node-tools/")("playwright"); }
