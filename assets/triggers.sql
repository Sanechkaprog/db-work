-- 1) Проверка, что дата нового приема не является датой в прошлом
CREATE OR REPLACE FUNCTION check_appointment_date()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
	IF NEW.status = 'SCHEDULED' AND NEW.appointment_date < CURRENT_TIMESTAMP
	THEN RAISE EXCEPTION 'Нельзя назначить прием на прошедшую дату';
	END IF;

	RETURN NEW;
END;
$$;


CREATE TRIGGER trg_check_appointment_date
BEFORE INSERT OR UPDATE ON appointments
FOR EACH ROW
EXECUTE FUNCTION check_appointment_date();


-- 2) Добавление дефолтной записи в описание встречи (notes)
CREATE OR REPLACE FUNCTION add_appointment_note()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
	IF NEW.notes IS NULL THEN
    	UPDATE appointments
    	SET notes = 'Пустое описание'
    	WHERE appointment_id = NEW.appointment_id;
	END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_add_appointment_note
AFTER INSERT ON appointments
FOR EACH ROW
EXECUTE FUNCTION add_appointment_note();


-- 3) Добавляет лог добавления нового хозяина
CREATE TABLE owner_audit_log (
	record_id BIGINT GENERATED ALWAYS AS IDENTITY,
	owner_id BIGINT NOT NULL,
	full_name VARCHAR(120) NOT NULL,
	created_at TIMESTAMP NOT NULL,

	CONSTRAINT owner_audit_log_pk PRIMARY KEY (record_id),
	CONSTRAINT owner_id_uq UNIQUE (owner_id)
);

CREATE OR REPLACE FUNCTION audit_owner_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
	BEGIN
	
	INSERT INTO owner_audit_log (owner_id, full_name, created_at)
	VALUES (NEW.owner_id, NEW.full_name, NEW.created_at);
	
	RETURN NEW;
	END;
$$;

CREATE TRIGGER trg_audit_owner_insert
AFTER INSERT ON owners
FOR EACH ROW
EXECUTE FUNCTION audit_owner_insert();

	