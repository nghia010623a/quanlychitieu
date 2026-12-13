-- Keep the transaction source enum in sync with TransactionSource.java.
ALTER TABLE transactions
  MODIFY COLUMN source ENUM(
    'MANUAL', 'NLP', 'OCR', 'AUTO_RULE', 'PAYOS', 'GROUP_WITHDRAWAL'
  ) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'MANUAL';
