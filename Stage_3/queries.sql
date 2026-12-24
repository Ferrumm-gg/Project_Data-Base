SET client_encoding = 'UTF8';

SELECT r.room_number, r.floor, rt.capacity, rt.price_per_day
FROM room r
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE rt.name = 'Комфорт'
  AND r.status = 'Доступен'
  AND NOT EXISTS (
      SELECT 1
      FROM booking b
      WHERE b.room_id = r.room_id
        AND b.status IN ('Новая', 'Активна')
        AND b.check_in < DATE '2026-12-27'
        AND b.check_out > DATE '2026-12-24'
  )
ORDER BY r.room_number;

SELECT b.booking_id,
       c.last_name || ' ' || c.first_name AS client,
       r.room_number,
       rt.name AS room_type,
       b.check_in,
       b.check_out,
       b.status,
       e.last_name AS employee
FROM booking b
JOIN client c     ON c.client_id = b.client_id
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
LEFT JOIN employee e ON e.employee_id = b.employee_id
ORDER BY b.check_in, b.booking_id;

SELECT b.booking_id, r.room_number, b.check_in, b.check_out, b.status
FROM booking b
JOIN room r ON r.room_id = b.room_id
WHERE b.client_id = 1
ORDER BY b.check_in DESC;

SELECT b.check_in, r.room_number, c.last_name, c.first_name, c.phone
FROM booking b
JOIN client c ON c.client_id = b.client_id
JOIN room r   ON r.room_id = b.room_id
WHERE b.status = 'Новая'
  AND b.check_in BETWEEN DATE '2026-12-25' AND DATE '2026-12-31'
ORDER BY b.check_in;

SELECT s.name, bs.quantity, bs.price, bs.quantity * bs.price AS amount
FROM booking_service bs
JOIN service s ON s.service_id = bs.service_id
WHERE bs.booking_id = 8
ORDER BY s.name;

SELECT b.booking_id,
       b.check_out - b.check_in AS nights,
       b.price_per_day * (b.check_out - b.check_in) AS room_cost,
       COALESCE(SUM(bs.quantity * bs.price), 0) AS services_cost,
       b.price_per_day * (b.check_out - b.check_in)
           + COALESCE(SUM(bs.quantity * bs.price), 0) AS total
FROM booking b
LEFT JOIN booking_service bs ON bs.booking_id = b.booking_id
WHERE b.status <> 'Отменена'
GROUP BY b.booking_id
ORDER BY b.booking_id;

SELECT to_char(t.check_out, 'YYYY-MM') AS month,
       COUNT(*) AS bookings,
       SUM(t.total) AS income
FROM (
    SELECT b.booking_id,
           b.check_out,
           b.price_per_day * (b.check_out - b.check_in)
               + COALESCE(SUM(bs.quantity * bs.price), 0) AS total
    FROM booking b
    LEFT JOIN booking_service bs ON bs.booking_id = b.booking_id
    WHERE b.status = 'Завершена'
    GROUP BY b.booking_id
) t
GROUP BY to_char(t.check_out, 'YYYY-MM')
ORDER BY month;

SELECT r.room_number,
       COALESCE(t.nights, 0) AS nights,
       ROUND(COALESCE(t.nights, 0) * 100.0 / 31, 1) AS load_percent
FROM room r
LEFT JOIN (
    SELECT room_id,
           SUM(LEAST(check_out, DATE '2027-01-01')
             - GREATEST(check_in, DATE '2026-12-01')) AS nights
    FROM booking
    WHERE status <> 'Отменена'
      AND check_in < DATE '2027-01-01'
      AND check_out > DATE '2026-12-01'
    GROUP BY room_id
) t ON t.room_id = r.room_id
ORDER BY nights DESC, r.room_number;

SELECT s.name,
       COUNT(bs.booking_id) AS bookings,
       COALESCE(SUM(bs.quantity), 0) AS quantity,
       COALESCE(SUM(bs.quantity * bs.price), 0) AS amount
FROM service s
LEFT JOIN booking_service bs ON bs.service_id = s.service_id
GROUP BY s.service_id
ORDER BY quantity DESC, s.name;

SELECT c.last_name, c.first_name, COUNT(*) AS bookings
FROM client c
JOIN booking b ON b.client_id = c.client_id
WHERE b.status <> 'Отменена'
GROUP BY c.client_id
HAVING COUNT(*) >= 2
ORDER BY bookings DESC, c.last_name;

SELECT c.last_name, c.first_name, c.phone
FROM client c
LEFT JOIN booking b ON b.client_id = c.client_id
WHERE b.booking_id IS NULL;

SELECT b.booking_id, rt.name AS room_type,
       b.price_per_day AS booking_price,
       rt.price_per_day AS current_price
FROM booking b
JOIN room r       ON r.room_id = b.room_id
JOIN room_type rt ON rt.room_type_id = r.room_type_id
WHERE b.price_per_day <> rt.price_per_day
ORDER BY b.booking_id;
