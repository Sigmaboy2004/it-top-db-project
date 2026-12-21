BEGIN;
SET LOCAL search_path=club,public;
CREATE INDEX IF NOT EXISTS due_items ON booking_items(start_at) WHERE item_status='reserved';
CREATE INDEX IF NOT EXISTS items_parent ON booking_items(booking_id);
CREATE OR REPLACE VIEW booking_details AS
SELECT b.booking_id, b.client_id, b.employee_id, i.booking_item_id, c.computer_code, i.start_at, i.end_at,
       CASE WHEN i.item_status='reserved' AND i.start_at+interval '15 minutes'<=statement_timestamp() THEN 'no_show'
            WHEN i.item_status='arrived' AND i.end_at<=statement_timestamp() THEN 'completed'
            ELSE i.item_status END AS status,
       i.arrived_at, i.cancellation_reason
FROM bookings b JOIN booking_items i USING (booking_id) JOIN computers c USING (computer_id);
CREATE OR REPLACE VIEW room_now AS
WITH states AS (
    SELECT c.computer_id, c.room_id,
           CASE WHEN c.computer_status='maintenance' THEN 'maintenance'
                WHEN EXISTS (SELECT FROM gaming_sessions g WHERE g.computer_id=c.computer_id
                             AND g.session_status='active' AND g.ended_at IS NULL
                             AND g.started_at <= statement_timestamp()) THEN 'occupied'
                WHEN EXISTS (SELECT FROM booking_items i WHERE i.computer_id=c.computer_id
                             AND i.item_status='reserved' AND i.start_at <= statement_timestamp()
                             AND i.start_at + interval '15 minutes' > statement_timestamp()) THEN 'waiting'
                ELSE 'available' END AS status
    FROM computers c
)
SELECT r.room_id,r.room_name,count(s.computer_id) AS pcs,
       count(*) FILTER(WHERE s.status='available') AS free_now,
       count(*) FILTER(WHERE s.status='occupied') AS playing,
       count(*) FILTER(WHERE s.status='waiting') AS waiting,
       count(*) FILTER(WHERE s.status='maintenance') AS maintenance,
       round(100.0*count(*) FILTER(WHERE s.status='occupied')/nullif(count(s.computer_id),0),2) AS busy_pct
FROM rooms r LEFT JOIN states s USING(room_id) GROUP BY r.room_id;
COMMIT;
