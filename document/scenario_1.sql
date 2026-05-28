CREATE TABLE idempotency_keys
(
    id              VARCHAR(64) PRIMARY KEY,
    request_hash    VARCHAR(64) NOT NULL,
    status          VARCHAR(20) NOT NULL, -- 'IN_PROGRESS' | 'COMPLETED'
    response_status INT,
    response_body   TEXT,
    created_at      TIMESTAMP   NOT NULL,
    expires_at      TIMESTAMP   NOT NULL
);
CREATE INDEX idx_expires ON idempotency_keys (expires_at);

