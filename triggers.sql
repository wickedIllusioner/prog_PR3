-- Триггер аудита при добавлении и редактировании
CREATE OR REPLACE FUNCTION audit_task_changes_func()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO Task_Log(task_id, old_status, new_status, changed_by, action_type)
        VALUES (NEW.id, NULL, NEW.status, NEW.created_by_id, 'INSERT');
        RETURN NEW;
    ELSIF (TG_OP = 'UPDATE') THEN
        IF NEW.status IS DISTINCT FROM OLD.status THEN
            INSERT INTO Task_Log(task_id, old_status, new_status, changed_by, action_type)
            VALUES (NEW.id, OLD.status, NEW.status, NEW.created_by_id, 'UPDATE');
        END IF;
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;


-- Триггер проверки корректности приоритета
CREATE OR REPLACE FUNCTION fix_plan_priority_func()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.priority = 'CRITICAL' AND NEW.interval_value <= 0 THEN
        NEW.priority := 'MEDIUM';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- Триггер, предотвращающий удаление важных данных
CREATE OR REPLACE FUNCTION prevent_open_task_deletion_func()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.status NOT IN ('COMPLETED', 'CANCELLED') THEN
        RAISE EXCEPTION 'Удаление запрещено. Завершите или отмените задачу';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;


-- Триггер автоматического заполнения last_modified
CREATE OR REPLACE FUNCTION auto_update_last_modified_func()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_modified := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- Триггер контроля связи с регламентами
CREATE OR REPLACE FUNCTION control_recurring_plan_func()
RETURNS TRIGGER AS $$
DECLARE
    v_is_recurring BOOLEAN;
    v_completed_count INT;
BEGIN
    SELECT is_recurring INTO v_is_recurring
    FROM Maintenance_Plans WHERE id = NEW.plan_id;

    IF NOT v_is_recurring THEN
        SELECT COUNT(*) INTO v_completed_count
        FROM Maintenance_Tasks
        WHERE plan_id = NEW.plan_id AND status = 'COMPLETED';

        IF v_completed_count > 0 THEN
            RAISE EXCEPTION 'Для разового регламента уже проведено ТО';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;



-- Триггер аудита
CREATE TRIGGER trg_audit_task_changes
AFTER INSERT OR UPDATE ON Maintenance_Tasks
FOR EACH ROW EXECUTE FUNCTION audit_task_changes_func();


-- Триггер проверки корректности приоритета
CREATE TRIGGER trg_fix_plan_priority
BEFORE INSERT OR UPDATE ON Maintenance_Plans
FOR EACH ROW EXECUTE FUNCTION fix_plan_priority_func();


-- Триггер предотвращения удаления незавершенных ТО
CREATE TRIGGER trg_prevent_open_task_deletion
BEFORE DELETE ON Maintenance_Tasks
FOR EACH ROW EXECUTE FUNCTION prevent_open_task_deletion_func();


-- Триггеры автоматического обновления last_modified
CREATE TRIGGER trg_auto_update_last_modified
BEFORE UPDATE ON Users
FOR EACH ROW EXECUTE FUNCTION auto_update_last_modified_func();

CREATE TRIGGER trg_auto_update_last_modified
BEFORE UPDATE ON Vehicles
FOR EACH ROW EXECUTE FUNCTION auto_update_last_modified_func();

CREATE TRIGGER trg_auto_update_last_modified
BEFORE UPDATE ON Maintenance_Tasks
FOR EACH ROW EXECUTE FUNCTION auto_update_last_modified_func();


-- Триггер контроля связи с регламентами
CREATE TRIGGER trg_control_recurring_plan
BEFORE INSERT ON Maintenance_Tasks
FOR EACH ROW EXECUTE FUNCTION control_recurring_plan_func();