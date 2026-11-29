-- Phase 2C.8: revoke pre-existing JWTs after changing an account password.
-- Run ONCE against your local nutriwise database, AFTER taking a backup.
-- Existing accounts start at version 0, preserving previously issued tokens
-- until the account password is next changed.
USE nutriwise;
ALTER TABLE users
    ADD COLUMN token_version INT NOT NULL DEFAULT 0;
