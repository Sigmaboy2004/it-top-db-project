BEGIN;
SET LOCAL search_path=club,public;

INSERT INTO rooms(room_code,room_name,room_type,capacity) VALUES
 ('COMFORT','Comfort Zone','standard',20), ('VIP1','Squad','vip',10),
 ('VIP2','Trio','vip',6), ('VIP3','Duo','vip',2), ('VIP4','VIP 4','premium',5),
 ('VIP5','VIP 5','premium',5);
INSERT INTO hardware_profiles(profile_name,ram_gb,ram_type) VALUES
 ('Comfort Standard',32,'DDR5'),('VIP',32,'DDR5'),('Premium',64,'DDR5');
INSERT INTO computers(computer_code,room_id,profile_id,computer_status)
SELECT 'PC-' || x.prefix || '-' || lpad(g.n::text,2,'0'),r.room_id,x.profile_id,
       CASE WHEN g.n=r.capacity AND r.room_code='VIP1' THEN 'maintenance' ELSE 'available' END
FROM rooms r JOIN (VALUES ('COMFORT','C',1),('VIP1','V1',2),('VIP2','V2',2),
 ('VIP3','V3',2),('VIP4','V4',3),('VIP5','V5',3)) x(code,prefix,profile_id) ON r.room_code=x.code
CROSS JOIN LATERAL generate_series(1,r.capacity) AS g(n)
ORDER BY r.room_id,g.n;
INSERT INTO clients(first_name,last_name,phone,email,registered_at)
SELECT (ARRAY['Ирина','Виктор','Олег','Анна','Мария','Илья'])[(n-1)%6+1],
       'Тест-' || n, '+1202555' || lpad((100+n)::text,4,'0'),
       CASE WHEN n%3=0 THEN NULL ELSE 'client'||n||'@example.test' END,
       TIMESTAMPTZ '2026-10-01 09:00+00' + n * interval '1 day'
FROM generate_series(1,24) g(n);
INSERT INTO employees(first_name,last_name,login,role,is_active,created_at)
SELECT (ARRAY['Алексей','Нина','Елена','Денис','Ольга'])[(n-1)%5+1],
       'Тест-' || n, 'demo-employee-' || n,
       CASE WHEN n=1 THEN 'admin' ELSE 'manager' END, n < 20,
       TIMESTAMPTZ '2026-08-01 12:00+00' + n * interval '1 day'
FROM generate_series(1,20) g(n);
INSERT INTO bookings(client_id,employee_id,created_at,booking_status,notes)
SELECT n,CASE WHEN n<=12 THEN 1 WHEN n<=20 THEN 2 ELSE 3 END,
       CASE WHEN n=24 THEN TIMESTAMPTZ '2026-11-30 20:00+00'
       ELSE TIMESTAMPTZ '2026-10-31 13:00+00' + (n-1)*interval '1 day' END,
       CASE WHEN n IN (5,10) THEN 'cancelled' WHEN n=24 THEN 'active' ELSE 'completed' END,
       CASE WHEN n=12 THEN 'Два места рядом' END
FROM generate_series(1,24) g(n);
INSERT INTO booking_items(booking_id,computer_id,start_at,end_at,item_status,arrived_at,cancelled_at,cancellation_reason)
SELECT b.booking_id, CASE WHEN x.place=2 THEN 31 ELSE b.booking_id END, t.s,t.s+interval '2 hours',
       CASE b.booking_status WHEN 'cancelled' THEN 'cancelled' WHEN 'active' THEN 'reserved' ELSE 'completed' END,
       CASE WHEN b.booking_status='completed' THEN t.s+interval '5 minutes' END,
       CASE WHEN b.booking_status='cancelled' THEN t.s-interval '2 hours' END,
       CASE WHEN b.booking_status='cancelled' THEN 'Клиент перенёс визит' END
FROM bookings b CROSS JOIN LATERAL generate_series(1,CASE WHEN b.booking_id=12 THEN 2 ELSE 1 END) x(place)
CROSS JOIN LATERAL (SELECT CASE WHEN b.booking_id=24 THEN TIMESTAMPTZ '2026-12-01 00:00+00'
  ELSE TIMESTAMPTZ '2026-11-01 00:00+00' + (b.booking_id-1)*interval '1 day' END) AS t(s)
ORDER BY b.booking_id,x.place;
INSERT INTO gaming_sessions(computer_id,client_id,booking_item_id,started_at,ended_at,session_status)
SELECT i.computer_id,b.client_id,i.booking_item_id,i.arrived_at,i.end_at,'completed'
FROM booking_items i JOIN bookings b USING (booking_id)
WHERE i.item_status='completed';
COMMIT;
