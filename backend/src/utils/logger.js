const { createLogger, transports, format } = require("winston");
const path = require("path");
const logsDir = path.join(process.cwd(), "logs");
const fs = require("fs");
if (!fs.existsSync(logsDir)) fs.mkdirSync(logsDir);
const logger = createLogger({
  level: process.env.LOG_LEVEL || "info",
  format: format.combine(format.timestamp(), format.json()),
  transports: [
    new transports.Console(),
    new transports.File({ filename: path.join(logsDir, "combined.log") })
  ]
});
module.exports = logger;
