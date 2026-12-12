-- 1 Триггер (изменение даты у встречи)

-- Позитивный тест (изменение даты у приема статуса SCHEDULED (дата позже, чем текущая))
UPDATE appointments
SET appointment_date = '2027-02-06'
WHERE appointment_id = 53;

-- Негативный тест (изменение даты у приема статуса SCHEDULED (дата раньше, чем текущая))
UPDATE appointments
SET appointment_date = '2025-02-02'
WHERE appointment_id = 58;

-- 2 Триггер (Добавление дефолтной записи в таблицу встреч)

-- Позитивный тест
INSERT INTO appointments (pet_id, veterinarian_id, appointment_date, status, notes)
VALUES (1, 1, '2027-02-01', 'SCHEDULED', NULL)

--3 Триггер (Лог добавления нового овнера)
INSERT INTO owners (full_name, phone, email, address)
VALUES ('Фомин Никита Александрович', '+77777777777', 'nikitadopka@gmail.com', 'Канаш')