-- Подсчет средней скорости обслуживания
CREATE OR REPLACE FUNCTION get_avg_maintenance_time(p_mechanic_id UUID)
RETURNS INTERVAL AS $$
DECLARE
    avg_time INTERVAL;
BEGIN
    SELECT AVG(t.completed_at - t.created_at) INTO avg_time
    FROM Maintenance_Tasks t
    JOIN Work_Orders w ON t.work_order_id = w.id
    WHERE w.executor_id = p_mechanic_id AND t.status = 'COMPLETED';

    RETURN avg_time;
END;
$$ LANGUAGE plpgsql; 


-- Проверка корректности приоритета
CREATE OR REPLACE FUNCTION check_priority_validity(p_task_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_priority priority_enum;
    v_scheduled_date TIMESTAMP;
    v_scheduled_mileage INT;
BEGIN
    SELECT p.priority, t.scheduled_date, t.scheduled_mileage 
        INTO v_priority, v_scheduled_date, v_scheduled_mileage
    FROM Maintenance_Tasks t
    JOIN Maintenance_Plans p ON t.plan_id = p.id
    WHERE t.id = p_task_id;

    IF v_priority = 'CRITICAL' AND v_scheduled_date IS NULL AND v_scheduled_mileage IS NULL
        THEN RETURN FALSE;
    END IF;

    RETURN TRUE;

END;
$$ LANGUAGE plpgsql;


-- Статистика завершенных ТО за период
CREATE OR REPLACE FUNCTION count_completed_tasks(p_start_date TIMESTAMP, p_end_date TIMESTAMP)
RETURNS INT AS $$
DECLARE
    task_count INT;
BEGIN
    SELECT COUNT(*) INTO task_count
    FROM Maintenance_Tasks
    WHERE status = 'COMPLETED'
        AND completed_at BETWEEN p_start_date AND p_end_date;

    RETURN COALESCE (task_count, 0);
END;
$$ LANGUAGE plpgsql;


-- ТС с наибольшим кол-вом просроченных задач за указанный период времени
CREATE OR REPLACE FUNCTION analyze_problematic_vehicles(p_start_date TIMESTAMP, p_end_date TIMESTAMP)
RETURNS TABLE(vehicle_id UUID, license_plate VARCHAR, overdue_count BIGINT) AS $$
BEGIN
    RETURN QUERY
    SELECT v.id, v.license_plate, COUNT(t.id) AS overdue_count
    FROM Vehicles v
    JOIN Maintenance_Plans p ON v.id = p.vehicle_id
    JOIN Maintenance_Tasks t ON p.id = t.plan_id
    WHERE t.status = 'OVERDUE' AND t.created_at BETWEEN p_start_date AND p_end_date
    GROUP BY v.id, v.license_plate
    ORDER BY overdue_count DESC;
END;
$$ LANGUAGE plpgsql;