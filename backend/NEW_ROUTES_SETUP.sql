-- ================================================
-- BookMyCar - Route Setup
-- ================================================
-- This script sets up two main routes with detailed stops
-- Route 1: Mumbai → Kalamboli with 40 pickup/drop points
-- Route 2: Sunbur → Satara with 23 pickup/drop points

-- Step 1: Clean up - Remove old/unused routes
DELETE FROM Routes WHERE from_location IN ('Satara', 'Kolhapur', 'Pune');
DELETE FROM Routes WHERE to_location IN ('Pune');

-- Step 2: Insert Main Route - Mumbai to Kalamboli
INSERT INTO Routes (
  from_location, 
  to_location, 
  price, 
  duration, 
  timings, 
  stops
) VALUES (
  'Mumbai',
  'Kalamboli',
  350,
  '2.5 hours',
  '6:00 AM,8:00 AM,10:00 AM,2:00 PM,5:00 PM,8:00 PM',
  'चारकोप(सह्याद्री नगर)|गणेश चौक|महावीर नगर|बीबीसी|बोरिवली स्टेशन|बोरिवली टाटा पावर|महेंद्र गेट|समता नगर|मालाड|शांताराम तलाव|गोरेगाव (विरवाणी)|गोरेगाव (चेक नाका)|गोरेगाव (महानंदा)|जोगेश्वरी|रामवाडी|शामनगर|दुर्गानगर|मातोश्री|सीप्झ|मिलिंदनगर|पवई तलाव|पवई रामबाग|पवई IIT|विक्रोळी गांधी नगर|विक्रोळी सूर्य नगर|विक्रोळी स्टेशन|घाटकोपर श्रेयस|रमाबाई|छेडा नगर|अमर महाल|मैत्रीपार्क|मानखुर्द स्टेशन|मानखुर्द|वाशी|सानपाडा|नेरूळ|बेलापूर|खारगर|कामोठे|कळंबोली'
);

-- Step 2B: Insert Second Route - Sunbur to Satara
INSERT INTO Routes (
  from_location, 
  to_location, 
  price, 
  duration, 
  timings, 
  stops
) VALUES (
  'Sunbur',
  'Satara',
  450,
  '3 hours',
  '7:00 AM,9:00 AM,12:00 PM,3:00 PM,6:00 PM',
  'सनबुर|बनपुरी|ढेबेवाडी|गुढे|तळमावले|मानेगाव|काढणे|तारूख|कुसूर|कोळेवाडी|कोळे|घारेवाडी|शिंदेवाडी|विंग|चचेगाव|आगाशिव नगर|कराड कृष्णा हॉस्पिटल|कराड कोल्हापूर नाका|उंब्रज|काशीळ|अतिथ|नागठाणे|सातारा'
);

-- Step 3: Update Bookings table to add pickup/drop columns (if not exists)
ALTER TABLE Bookings 
ADD COLUMN IF NOT EXISTS pickup_point VARCHAR(255) AFTER seats,
ADD COLUMN IF NOT EXISTS drop_point VARCHAR(255) AFTER pickup_point;

-- Step 4: Verify both routes
SELECT * FROM Routes WHERE from_location IN ('Mumbai', 'Sunbur');

-- Show stops count for verification
SELECT 
  id,
  from_location,
  to_location,
  price,
  duration,
  timings,
  LENGTH(stops) - LENGTH(REPLACE(stops, '|', '')) + 1 as total_stops
FROM Routes 
WHERE from_location IN ('Mumbai', 'Sunbur')
ORDER BY id;

-- List all routes summary
SELECT 
  id,
  CONCAT(from_location, ' → ', to_location) as route,
  price as price_inr,
  duration,
  LENGTH(stops) - LENGTH(REPLACE(stops, '|', '')) + 1 as stops
FROM Routes
ORDER BY id;

