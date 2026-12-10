-- 1. Скалярная функция: расчёт стоимости приёма
CREATE OR REPLACE FUNCTION calculate_appointment_cost(
    p_appointment_id BIGINT
)
RETURNS NUMERIC(12,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total NUMERIC(12,2);
BEGIN
    IF p_appointment_id IS NULL THEN
        RAISE EXCEPTION 'Идентификатор приёма не может быть NULL';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM appointments
        WHERE appointment_id = p_appointment_id
    ) THEN
        RAISE EXCEPTION
            'Приём с идентификатором % не найден',
            p_appointment_id;
    END IF;

    SELECT COALESCE(
        SUM(quantity * price_at_time),
        0
    )::NUMERIC(12,2)
    INTO v_total
    FROM appointment_services
    WHERE appointment_id = p_appointment_id;

    RETURN v_total;
END;
$$;

-- Тесты(Позитивные)
--SELECT * FROM calculate_appointment_cost(1);
--SELECT * FROM calculate_appointment_cost(2);
--SELECT * FROM calculate_appointment_cost(3);

-- Тесты(Негативные)
-- SELECT * FROM calculate_appointment_cost(NULL);
-- SELECT * FROM calculate_appointment_cost(0);

-- 2. Table функция, возвращающая отчет посещений

CREATE OR REPLACE FUNCTION get_statistic_by_date (
	date_from DATE,
	date_to DATE
) RETURNS TABLE (
	appointment_id BIGINT,
	monickier VARCHAR(100),
	species VARCHAR(50),
	full_name VARCHAR(150),
	specialization VARCHAR(100),
	status VARCHAR(20),
	appointment_date TIMESTAMP
)
LANGUAGE plpgsql
AS $$
BEGIN
	IF date_from IS NULL OR date_to IS NULL THEN
        RAISE EXCEPTION
            'Границы отчётного периода не должны быть NULL';
    END IF;

	IF date_from > date_to THEN
        RAISE EXCEPTION
            'Начало периода не может быть позже окончания';
    END IF;
	
	RETURN QUERY
	SELECT
	appointments.appointment_id,
	pets.monickier,
	pets.species,
	veterinarians.full_name,
	veterinarians.specialization,
	appointments.status,
	appointments.appointment_date
	FROM
	appointments
	INNER JOIN
	pets
	ON appointments.pet_id = pets.pet_id
	INNER JOIN
	veterinarians
	ON appointments.veterinarian_id = veterinarians.veterinarian_id
	WHERE appointments.appointment_date >= date_from :: TIMESTAMP
	AND appointments.appointment_date < (date_to + 1) :: TIMESTAMP
	ORDER BY appointments.appointment_date;
END;
$$;

-- Тесты(Позитивные)
-- SELECT * FROM get_statistic_by_date('2025-09-08', '2025-09-15')
-- SELECT * FROM get_statistic_by_date('2025-09-08', '2025-10-15')
-- SELECT * FROM get_statistic_by_date('2025-09-08', '2026-09-15')

-- Тесты(Негативные)
-- SELECT * FROM get_statistic_by_date(NULL, '2025-09-15')
-- SELECT * FROM get_statistic_by_date('2025-09-08', NULL)
-- SELECT * FROM get_statistic_by_date('2026-09-08', '2025-09-08')

-- 3. Добавление питомца владельцу
CREATE OR REPLACE FUNCTION add_pet(
	p_owner_id BIGINT,
	monickier VARCHAR,
	species VARCHAR,
	breed VARCHAR,
	birth_date DATE,
	gender VARCHAR
) RETURNS VOID
LANGUAGE plpgsql
AS $$
	BEGIN
	IF p_owner_id IS NULL
	OR monickier IS NULL
	OR species IS NULL
	OR gender IS NULL
	THEN RAISE EXCEPTION 'Параметры за исключением breed и birth_date не могут быть NULL';
	END IF;

	IF gender <> 'MALE' AND gender <> 'FEMALE'
		THEN RAISE EXCEPTION 'Гендер может быть только двух значений: MALE/FEMALE';
	END IF;
	
	 IF NOT EXISTS (
        SELECT 1
        FROM owners
        WHERE owner_id = p_owner_id
    ) THEN
        RAISE EXCEPTION 'Владелец не найден';
    END IF;

	INSERT INTO pets(owner_id, monickier, species, breed, birth_date, gender) 
	VALUES (p_owner_id, monickier, species, breed, birth_date, gender);

END;
$$;

-- Тесты (Позитивные)

--SELECT add_pet(
--	1,
--	'Толик',
--	'Кошка',
--	'Шотландская',
--	'2020-09-08',
--	'FEMALE'
-- )

-- Тесты (Негативные)

--SELECT add_pet(
--	1,
--	'Толик',
--	'Кошка',
--	'Шотландская',
--	'2020-09-08',
--	'UNKNOWN'
-- )

--SELECT add_pet(
--	1,
--	NULL,
--	'Кошка',
--	'Шотландская',
--	'2020-09-08',
--	'FEMALE'
-- )

--SELECT add_pet(
--	0,
--	'Толик',
--	'Кошка',
--	'Шотландская',
--	'2020-09-08',
--	'FEMALE'
-- )