const logger = require("../utils/logger");
const pool = require("../../db/pool"); // expects a pg Pool exported

module.exports = async function errorHandler(err, req, res, next) {
  try {
    const userId = req.userId || null;
    const payload = {
      service: "backend",
      level: "error",
      user_id: userId,
      endpoint: req.originalUrl,
      method: req.method,
      request_body: req.body || null,
      message: err.message,
      stack_trace: err.stack
    };
    logger.error(payload);

    if (pool && pool.query) {
      pool.query(
        `INSERT INTO error_logs (service, level, endpoint, method, payload, error_message, stack_trace, user_id, occurred_at)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,NOW())`,
        [payload.service, payload.level, payload.endpoint, payload.method, JSON.stringify(payload.request_body), payload.message, payload.stack_trace, payload.user_id]
      ).catch(e => logger.error({ service: "logger", message: "Failed to write error_log", error: e.message }));
    }
  } catch (internal) {
    console.error("Error in errorHandler:", internal);
  }

  res.status(500).json({ error: "An unexpected error occurred. The issue has been reported." });
};
