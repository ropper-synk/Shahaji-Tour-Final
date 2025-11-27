-- Migration: Add seater_price and sleeper_price columns to Routes table
-- Run this SQL script to add the new price columns
-- Note: If you get an error saying columns already exist, that's fine - just continue

USE shahaji_tours;

-- Check if seater_price column exists, if not add it
SET @col_exists = 0;
SELECT COUNT(*) INTO @col_exists 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_SCHEMA = 'shahaji_tours' 
  AND TABLE_NAME = 'Routes' 
  AND COLUMN_NAME = 'seater_price';

SET @sql = IF(@col_exists = 0,
  'ALTER TABLE Routes ADD COLUMN seater_price DECIMAL(10, 2) DEFAULT 500.00 AFTER price',
  'SELECT "Column seater_price already exists" AS message');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Check if sleeper_price column exists, if not add it
SET @col_exists = 0;
SELECT COUNT(*) INTO @col_exists 
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_SCHEMA = 'shahaji_tours' 
  AND TABLE_NAME = 'Routes' 
  AND COLUMN_NAME = 'sleeper_price';

SET @sql = IF(@col_exists = 0,
  'ALTER TABLE Routes ADD COLUMN sleeper_price DECIMAL(10, 2) DEFAULT 800.00 AFTER seater_price',
  'SELECT "Column sleeper_price already exists" AS message');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Update existing routes with default prices if they are NULL
UPDATE Routes 
SET seater_price = 500.00 
WHERE seater_price IS NULL;

UPDATE Routes 
SET sleeper_price = 800.00 
WHERE sleeper_price IS NULL;

-- Verify the changes
DESCRIBE Routes;

