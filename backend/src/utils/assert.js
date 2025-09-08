function assertPresent(value, message) {
  if (value === undefined || value === null) {
    const err = new Error(message || "Required value missing");
    err.name = "AssertionError";
    throw err;
  }
  return value;
}
module.exports = { assertPresent };
