-- Запускать только на отдельной учебной копии. Брони и места синтетические.
-- Синтетические отменённые позиции: 30 000 старых и 60 недавних.
WITH samples AS (
    SELECT transaction_timestamp() - interval '100 days' - n * interval '1 minute' AS t
    FROM generate_series(1,30000) AS n
    UNION ALL
    SELECT transaction_timestamp() - interval '2 days' - n * interval '1 minute'
    FROM generate_series(1,60) AS n
), parents AS (
    INSERT INTO club.bookings(client_id, employee_id, created_at, booking_status, notes)
    SELECT (SELECT min(client_id) FROM club.clients),
           (SELECT min(employee_id) FROM club.employees),
           t - interval '1 day', 'cancelled', 'ДЗ 6: синтетические замеры'
    FROM samples
    RETURNING booking_id, created_at
)
INSERT INTO club.booking_items(booking_id, computer_id, start_at, end_at, item_status, cancelled_at, cancellation_reason)
SELECT booking_id, (SELECT min(computer_id) FROM club.computers), created_at + interval '1 day',
       created_at + interval '1 day 30 minutes', 'cancelled', created_at, 'Учебные данные'
FROM parents;
ANALYZE club.booking_items;
ANALYZE club.bookings;
ANALYZE club.computers;
