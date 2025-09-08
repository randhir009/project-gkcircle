-- Extended error_logs table
CREATE TABLE IF NOT EXISTS error_logs (
  id SERIAL PRIMARY KEY,
  service VARCHAR(100),
  level VARCHAR(20),
  endpoint TEXT,
  method VARCHAR(10),
  payload JSONB,
  error_message TEXT,
  stack_trace TEXT,
  user_id INTEGER,
  tags JSONB,
  occurred_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
