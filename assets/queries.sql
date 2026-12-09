-- 1. Simple queries

-- Запланированные приемы
SELECT
appointment_id,
pet_id,
veterinarian_id,
appointment_date,
status,
notes
FROM appointments
WHERE status = 'SCHEDULED'
ORDER BY appointment_date
LIMIT 10;


-- 2. INNER JOIN queries

-- Список приёмов с питомцем, владельцем и ветеринаром
SELECT
a.appointment_id,
p.monickier AS pet_name,
p.species,
o.full_name AS owner_full_name,
v.full_name AS veterinarian_full_name,
a.appointment_date,
a.status
FROM appointments AS a
INNER JOIN pets AS p
ON a.pet_id = p.pet_id
INNER JOIN owners AS o
ON o.owner_id = p.owner_id
INNER JOIN veterinarians AS v
ON v.veterinarian_id = a.veterinarian_id
ORDER BY a.appointment_date
LIMIT 20;

-- Какие услуги были оказаны на каждом приёме и кому
SELECT
    a.appointment_id,
    a.appointment_date,
    p.monickier AS pet_name,
    o.full_name AS owner_name,
    s.name AS service_name,
    aps.quantity,
    aps.price_at_time,
    aps.quantity * aps.price_at_time AS line_total
FROM appointment_services AS aps
INNER JOIN appointments AS a
    ON a.appointment_id = aps.appointment_id
INNER JOIN pets AS p
    ON p.pet_id = a.pet_id
INNER JOIN owners AS o
    ON o.owner_id = p.owner_id
INNER JOIN services AS s
    ON s.service_id = aps.service_id
ORDER BY a.appointment_id;


-- 3. LEFT JOIN queries

-- Владельцы, у которых пока нет зарегистрированных питомцев
SELECT
    o.owner_id,
    o.full_name,
    o.phone,
    o.email
FROM owners AS o
LEFT JOIN pets AS p
    ON p.owner_id = o.owner_id
WHERE p.pet_id IS NULL
ORDER BY o.full_name;

-- 4. GROUP BY, AGREGATE, HAVING queries

-- Ветеринары, у которых есть больше 9 завершённых приёмов
SELECT
    v.veterinarian_id,
    v.full_name,
    v.specialization,
    COUNT(a.appointment_id) AS completed_appointments
FROM veterinarians AS v
LEFT JOIN appointments AS a
    ON a.veterinarian_id = v.veterinarian_id
WHERE a.status = 'COMPLETED'
GROUP BY v.veterinarian_id, v.full_name, v.specialization
HAVING COUNT(a.appointment_id) >= 10
ORDER BY completed_appointments DESC;

-- Услуги с общей выручкой по фактической цене на момент приёма
SELECT
    s.service_id,
    s.name AS service_name,
    SUM(aps.quantity) AS total_quantity,
    SUM(aps.quantity * aps.price_at_time) AS total_revenue,
    ROUND(AVG(aps.price_at_time), 2) AS average_price_at_time
FROM services AS s
INNER JOIN appointment_services AS aps
    ON aps.service_id = s.service_id
GROUP BY s.service_id, s.name
HAVING SUM(aps.quantity * aps.price_at_time) > 0
ORDER BY total_revenue DESC;

-- 5. SUBQUERY (IN, EXISTS)

-- Питомцы, у которых были завершенные приемы
SELECT
    p.pet_id,
    p.monickier AS pet_name,
    p.species,
    p.breed
FROM pets AS p
WHERE p.pet_id IN (
    SELECT a.pet_id
    FROM appointments AS a
    WHERE a.status = 'COMPLETED'
)
ORDER BY p.monickier;


-- Ветеринары, у которых ещё нет ни одного приёма
SELECT
    v.veterinarian_id,
    v.full_name,
    v.specialization
FROM veterinarians AS v
WHERE NOT EXISTS (
    SELECT 1
    FROM appointments AS a
    WHERE a.veterinarian_id = v.veterinarian_id
)
ORDER BY v.full_name;


-- Услуги, цена которых выше средней цены всех услуг
SELECT
    service_id,
    name,
    price
FROM services
WHERE price > (
    SELECT AVG(price)
    FROM services
)
ORDER BY price DESC;

-- Владельцы, питомцы которых имеют хотя бы один диагноз
SELECT
    o.owner_id,
    o.full_name,
    o.phone
FROM owners AS o
WHERE EXISTS (
    SELECT 1
    FROM pets AS p
    INNER JOIN appointments AS a
        ON a.pet_id = p.pet_id
    INNER JOIN diagnoses AS d
        ON d.appointment_id = a.appointment_id
    WHERE p.owner_id = o.owner_id
)
ORDER BY o.full_name;

-- 6. CTE (WITH)

-- Количество приёмов по месяцам и доля завершённых приёмов
WITH monthly_stats AS (
    SELECT
        DATE_TRUNC('month', appointment_date)::date AS month_start,
        COUNT(*) AS total_appointments,
        COUNT(*) FILTER (WHERE status = 'COMPLETED') AS completed_appointments
    FROM appointments
    GROUP BY DATE_TRUNC('month', appointment_date)::date
)
SELECT
    month_start,
    total_appointments,
    completed_appointments,
    ROUND(
        100.0 * completed_appointments / total_appointments,
        2
    ) AS completed_percent
FROM monthly_stats
ORDER BY month_start;

-- 7. Windows functions (ROW_NUMBER, RANK, SUM)

-- Нумерация приёмов каждого ветеринара от новых к старым
SELECT
    appointment_id,
    veterinarian_id,
    appointment_date,
    status,
    ROW_NUMBER() OVER (
        PARTITION BY veterinarian_id
        ORDER BY appointment_date DESC, appointment_id DESC
    ) AS appointment_number
FROM appointments
ORDER BY veterinarian_id, appointment_number;

-- 8. Set operations (UNION, EXCEPT, INTERSECT)

-- Единый список названий видов животных и ветеринарных услуг
SELECT
    species AS item_name,
    'Вид животного' AS item_type
FROM pets
WHERE species IS NOT NULL

UNION

SELECT
    name AS item_name,
    'Услуга клиники' AS item_type
FROM services
WHERE name IS NOT NULL
ORDER BY item_type, item_name;


-- 9. CASE queries

-- Русская локализация статуса NO ENGLISH STATUS
SELECT
appointment_id,
pet_id,
veterinarian_id,
appointment_date,
CASE 
WHEN status = 'SCHEDULED' THEN 'Запланирован'
WHEN status = 'COMPLETED' THEN 'Завершен'
WHEN status = 'CANCELLED' THEN 'Отменён'
WHEN status = 'NO_SHOW' THEN 'Неявка'
ELSE 'Неизвестный статус'
END AS status_ru,
notes
FROM appointments;


-- 10. VIEWS

-- Сводная информация о приёмах: питомец, владелец, ветеринар
CREATE OR REPLACE VIEW v_appointment_details AS
SELECT
    a.appointment_id,
    a.appointment_date,
    a.status,
    p.pet_id,
    p.monickier AS pet_name,
    p.species,
    p.breed,
    o.owner_id,
    o.full_name AS owner_name,
    o.phone AS owner_phone,
    v.veterinarian_id,
    v.full_name AS veterinarian_name,
    v.specialization
FROM appointments AS a
INNER JOIN pets AS p
    ON p.pet_id = a.pet_id
INNER JOIN owners AS o
    ON o.owner_id = p.owner_id
INNER JOIN veterinarians AS v
    ON v.veterinarian_id = a.veterinarian_id;
