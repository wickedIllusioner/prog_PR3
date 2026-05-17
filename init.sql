CREATE TYPE role_enum AS ENUM ('ADMIN', 'MANAGER', 'OPERATOR', 'DRIVER');
CREATE TYPE interval_enum AS ENUM ('MILEAGE', 'TIME');
CREATE TYPE priority_enum AS ENUM ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL');
CREATE TYPE task_status_enum AS ENUM ('PENDING', 'OVERDUE', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED');
CREATE TYPE wo_status_enum AS ENUM ('OPEN', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED');
CREATE TYPE action_type_enum AS ENUM ('INSERT', 'UPDATE');

-- Таблица Пользователи / Сотрудники
CREATE TABLE Users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    role role_enum DEFAULT 'OPERATOR',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_modified TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица Транспортных средств
CREATE TABLE Vehicles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID REFERENCES Users(id) ON DELETE SET NULL,
    license_plate VARCHAR(50) UNIQUE NOT NULL,
    brand VARCHAR(100) NOT NULL,
    model VARCHAR(100) NOT NULL,
    year INT NOT NULL,
    vin VARCHAR(18) UNIQUE,
    current_mileage INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_modified TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица Регламентов ТО
CREATE TABLE Maintenance_Plans (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    vehicle_id UUID REFERENCES Vehicles(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    interval_type interval_enum NOT NULL,
    interval_value INT NOT NULL,
    priority priority_enum DEFAULT 'MEDIUM',
    estimated_cost NUMERIC(10, 2),
    is_recurring BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица Заказов-нарядов
CREATE TABLE Work_Orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    executor_id UUID REFERENCES Users(id) ON DELETE SET NULL,
    number VARCHAR(100) UNIQUE NOT NULL,
    status wo_status_enum DEFAULT 'OPEN',
    total_cost NUMERIC(10, 2),
    performed_at TIMESTAMP,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица Задач на ТО
CREATE TABLE Maintenance_Tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID REFERENCES Maintenance_Plans(id) ON DELETE CASCADE,
    created_by_id UUID REFERENCES Users(id) ON DELETE SET NULL,
    work_order_id UUID REFERENCES Work_Orders(id) ON DELETE SET NULL,
    scheduled_date TIMESTAMP,
    scheduled_mileage INT,
    status task_status_enum DEFAULT 'PENDING',
    completed_at TIMESTAMP,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        last_modified TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Таблица Журнала аудита
CREATE TABLE Task_Log (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL,
    old_status task_status_enum,
    new_status task_status_enum,
    changed_by UUID REFERENCES Users(id) ON DELETE SET NULL,
    action_type action_type_enum NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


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