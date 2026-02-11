/*
Hotel Booking Analytics (SQL practice)

Focus:
- Filtering and pattern matching
- Joins
- Aggregations (GROUP BY / HAVING)
- Subqueries
- Date functions + formatting
- Basic string cleaning

Assumed tables:
- hotel_reservations, room_type, client, check_in, check_out, staff, hotel_info
*/

-- =========================================================
-- A) Reservation insights (filters, channels, room types)
-- =========================================================

-- Long stays that are currently booked
SELECT
  reservation_id,
  hotel_id,
  client_id,
  nights,
  reservation_date
FROM hotel_reservations
WHERE reservation_status = 'Booked'
  AND nights >= 5;

-- Reservations created/mentioned via MobileApp channel (based on notes)
SELECT
  reservation_id,
  notes
FROM hotel_reservations
WHERE notes LIKE '%MobileApp%';

-- Suite vs Deluxe reservations with pricing details
SELECT
  hr.reservation_id,
  rt.name AS room_type_name,
  hr.nights,
  hr.guests,
  hr.rate_applied
FROM hotel_reservations hr
JOIN room_type rt ON hr.room_type_id = rt.room_type_id
WHERE rt.name IN ('Suite', 'Deluxe')
ORDER BY rt.name ASC, hr.rate_applied DESC;


-- =========================================================
-- B) Customer value (spend + last activity)
-- =========================================================

-- High-value customers by total applied rate
SELECT
  c.client_id,
  c.first_name,
  c.last_name,
  c.country
FROM hotel_reservations hr
JOIN client c ON hr.client_id = c.client_id
GROUP BY c.client_id, c.first_name, c.last_name, c.country
HAVING SUM(hr.rate_applied) >= 200;

-- Last check-in per customer (include customers with no check-ins)
SELECT
  c.client_id,
  c.first_name,
  c.last_name,
  MAX(ci.checkin_datetime) AS last_checkin_datetime
FROM client c
LEFT JOIN check_in ci ON ci.client_id = c.client_id
GROUP BY c.client_id, c.first_name, c.last_name;


-- =========================================================
-- C) Hotel performance (top pricing, averages, late checkout rate)
-- =========================================================

-- Most expensive reservation(s) in a specific hotel (ties included)
SELECT
  hi.name AS hotel_name,
  hr.reservation_id,
  hr.rate_applied
FROM hotel_reservations hr
JOIN hotel_info hi ON hr.hotel_id = hi.hotel_id
WHERE hi.name = 'Quasar Seaside Family'
  AND hr.rate_applied = (
    SELECT MAX(hr2.rate_applied)
    FROM hotel_reservations hr2
    JOIN hotel_info hi2 ON hr2.hotel_id = hi2.hotel_id
    WHERE hi2.name = 'Quasar Seaside Family'
  );

-- Top 3 hotels by average applied rate
SELECT
  hi.name AS hotel_name,
  ROUND(AVG(hr.rate_applied), 2) AS avg_rate_applied
FROM hotel_reservations hr
JOIN hotel_info hi ON hr.hotel_id = hi.hotel_id
GROUP BY hi.name
ORDER BY avg_rate_applied DESC
LIMIT 3;

-- Late checkout share (%) per hotel
-- Assumption: check_out.late_checkout is 0/1
SELECT
  hi.name AS hotel_name,
  ROUND(SUM(co.late_checkout) / COUNT(*) * 100) AS late_percentage
FROM check_out co
JOIN hotel_info hi ON co.hotel_id = hi.hotel_id
GROUP BY hi.hotel_id, hi.name;


-- =========================================================
-- D) Operations (staff activity + date-based slicing)
-- =========================================================

-- January check-ins (any year) with responsible staff details
SELECT
  ci.checkin_id,
  DATE_FORMAT(ci.checkin_datetime, '%d %M %Y') AS checkin_datetime,
  st.full_name,
  st.role
FROM check_in ci
JOIN staff st ON ci.staff_id = st.staff_id
WHERE MONTH(ci.checkin_datetime) = 1;

-- Staff members who handled both check-in and check-out (at least once)
SELECT DISTINCT
  st.full_name
FROM staff st
JOIN check_in ci ON st.staff_id = ci.staff_id
JOIN check_out co ON st.staff_id = co.staff_id;


-- =========================================================
-- E) Data cleaning (strings)
-- =========================================================

-- Customer fields: full name, email prefix, normalized phone
SELECT
  CONCAT(c.first_name, ' ', c.last_name) AS full_name,
  SUBSTRING_INDEX(c.email, '@', 1) AS email_no_domain,
  REPLACE(REPLACE(c.phone, '+', ''), '-', '') AS phone_clean
FROM client c;
