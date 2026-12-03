-- ============================================================================
-- Keepoo Migration V2: NLP Transaction Entry, Receipt OCR & Auto-Allocation
-- Target DB: MySQL 8 (Aiven) — Additive migration, preserves all existing data
-- ============================================================================

-- 1. Upgrade `transactions` table for Receipt OCR, AI Source tracking & Metadata
ALTER TABLE transactions
  ADD COLUMN receipt_image_url VARCHAR(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL AFTER description,
  ADD COLUMN source ENUM('MANUAL', 'NLP', 'OCR', 'AUTO_RULE') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'MANUAL' AFTER receipt_image_url,
  ADD COLUMN metadata JSON DEFAULT NULL AFTER source;

-- 2. Auto-Allocation Rules header (source_wallet_id = NULL applies to any incoming personal wallet)
CREATE TABLE IF NOT EXISTS allocation_rules (
  rule_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  rule_name VARCHAR(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  source_wallet_id BIGINT UNSIGNED DEFAULT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (rule_id),
  KEY idx_alloc_rule_user_wallet (user_id, source_wallet_id, is_active),
  CONSTRAINT fk_alloc_rule_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE,
  CONSTRAINT fk_alloc_rule_source_wallet FOREIGN KEY (source_wallet_id) REFERENCES wallets (wallet_id) ON DELETE CASCADE
);

-- 3. Auto-Allocation Rule target items (target wallets / funds + percentage)
CREATE TABLE IF NOT EXISTS allocation_rule_items (
  item_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  rule_id BIGINT UNSIGNED NOT NULL,
  target_wallet_id BIGINT UNSIGNED NOT NULL,
  percentage DECIMAL(5,2) NOT NULL,
  PRIMARY KEY (item_id),
  UNIQUE KEY uq_rule_target (rule_id, target_wallet_id),
  CONSTRAINT fk_alloc_item_rule FOREIGN KEY (rule_id) REFERENCES allocation_rules (rule_id) ON DELETE CASCADE,
  CONSTRAINT fk_alloc_item_target_wallet FOREIGN KEY (target_wallet_id) REFERENCES wallets (wallet_id) ON DELETE CASCADE,
  CONSTRAINT chk_alloc_percentage CHECK (percentage > 0 AND percentage <= 100)
);

-- 4. Auto-Allocation Logs (audit trail + ACID rollback when source income is deleted)
CREATE TABLE IF NOT EXISTS allocation_logs (
  log_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id BIGINT UNSIGNED NOT NULL,
  rule_id BIGINT UNSIGNED DEFAULT NULL,
  source_transaction_id BIGINT UNSIGNED NOT NULL,
  generated_transaction_id BIGINT UNSIGNED NOT NULL,
  source_wallet_id BIGINT UNSIGNED NOT NULL,
  target_wallet_id BIGINT UNSIGNED NOT NULL,
  percentage DECIMAL(5,2) NOT NULL,
  allocated_amount DECIMAL(18,2) NOT NULL,
  status ENUM('APPLIED', 'REVERSED') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'APPLIED',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  reversed_at DATETIME DEFAULT NULL,
  PRIMARY KEY (log_id),
  KEY idx_alloc_log_source_tx (source_transaction_id, status),
  KEY idx_alloc_log_user_time (user_id, created_at),
  CONSTRAINT fk_alloc_log_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE CASCADE,
  CONSTRAINT fk_alloc_log_rule FOREIGN KEY (rule_id) REFERENCES allocation_rules (rule_id) ON DELETE SET NULL,
  CONSTRAINT fk_alloc_log_source_tx FOREIGN KEY (source_transaction_id) REFERENCES transactions (transaction_id) ON DELETE CASCADE,
  CONSTRAINT fk_alloc_log_gen_tx FOREIGN KEY (generated_transaction_id) REFERENCES transactions (transaction_id) ON DELETE CASCADE,
  CONSTRAINT fk_alloc_log_source_wallet FOREIGN KEY (source_wallet_id) REFERENCES wallets (wallet_id),
  CONSTRAINT fk_alloc_log_target_wallet FOREIGN KEY (target_wallet_id) REFERENCES wallets (wallet_id)
);
