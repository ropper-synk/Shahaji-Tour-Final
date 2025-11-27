-- Quick check to verify seater_price and sleeper_price columns exist
-- Run this to diagnose if migration was applied

USE shahaji_tours;

-- Check if columns exist
SELECT 
    COLUMN_NAME,
    DATA_TYPE,
    COLUMN_DEFAULT,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'shahaji_tours'
  AND TABLE_NAME = 'Routes'
  AND COLUMN_NAME IN ('seater_price', 'sleeper_price');

-- Show current route prices
SELECT 
    id,
    from_location,
    to_location,
    price,
    seater_price,
    sleeper_price
FROM Routes
LIMIT 10;


