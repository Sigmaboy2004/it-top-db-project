-- 1. ПК клуба с названием зала. computer_code уникален, поэтому LIMIT воспроизводим.
SELECT c.computer_code, r.room_name, c.computer_status
FROM club.computers AS c
JOIN club.rooms AS r ON r.room_id = c.room_id
ORDER BY r.room_name, c.computer_code
LIMIT 10;

-- 2. Два набора параметров: ПК Comfort любого статуса и свободные ПК VIP1.
WITH params(set_no, code_pattern, required_status) AS (
    VALUES (1, 'pc-c-%', NULL::text), (2, 'pc-v1-%', 'available')
)
SELECT p.set_no, c.computer_code, c.computer_status
FROM params AS p
JOIN club.computers AS c
  ON c.computer_code ILIKE p.code_pattern
 AND (p.required_status IS NULL OR c.computer_status = p.required_status)
ORDER BY p.set_no, c.computer_code;

-- 3. Карточка брони: используется в части 7 для экрана деталей.
SELECT i.booking_item_id, c.computer_code, i.item_status,
       CASE
         WHEN i.cancelled_at IS NOT NULL THEN 'Закрыта без игры'
         WHEN i.arrived_at IS NULL THEN 'Приход не отмечен'
         ELSE 'Приход отмечен'
       END AS visit_state,
       COALESCE(i.cancellation_reason, 'Причина не указана') AS reason,
       i.end_at - i.start_at AS planned_duration
FROM club.booking_items AS i
JOIN club.computers AS c ON c.computer_id = i.computer_id
ORDER BY i.booking_item_id;