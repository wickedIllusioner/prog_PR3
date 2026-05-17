from psycopg2 import errors
import psycopg2
import os

DB_CONFIG = {
  "dbname": "pr3_db",
  "user": "postgres",
  "password": "postgres",
  "host": "localhost",
  "port": "5432"
}

CSV_DIR = "./mock_data"

def load_csv_data(conn):
  tables_to_load = [
    ('users.csv', 'Users'),
    ('vehicles.csv', 'Vehicles'),
    ('plans.csv', 'Maintenance_Plans'),
    ('work_orders.csv', 'Work_Orders'),
    ('tasks.csv', 'Maintenance_Tasks')
  ]

  with conn.cursor() as cur:
    for filename, table_name in tables_to_load:
      filepath = os.path.join(CSV_DIR, filename)
            
      if not os.path.exists(filepath):
        print(f"Файл {filename} не найден в папке {CSV_DIR}!")
        return False

      print(f"Загрузка {filename} в таблицу {table_name}...")
            
      try:
        with open(filepath, 'r', encoding='utf-8') as f:
  
          copy_sql = f"COPY {table_name} FROM STDIN WITH CSV HEADER"
          cur.copy_expert(sql=copy_sql, file=f)
                
          conn.commit()
          print(f"Таблица {table_name} успешно заполнена!")
            
      except Exception as e:
        print(f"Ошибка при загрузке {table_name}: {e}")
        conn.rollback() 
        return False
                
    return True
  

def test_triggers_and_functions(conn):
  with conn.cursor() as cur:
    
    # Функция статистики
    cur.execute("SELECT count_completed_tasks('2020-01-01', '2026-12-31');")
    count = cur.fetchone()[0]
    print(f"Количество завершенных ТО за период: {count}")
    
    # Триггер предотвращения удаления открытой задачи
    try:
      cur.execute("DELETE FROM Maintenance_Tasks WHERE status = 'PENDING';")
      conn.commit()
      print("ПРОВАЛ: Задача со статусом PENDING была удалена")
    except psycopg2.errors.RaiseException as e:
      print(f"УСПЕХ: Триггер заблокировал удаление. Ответ БД: {e}")
      conn.rollback()
      
    # Триггер аудита
    cur.execute("SELECT id FROM Maintenance_Tasks WHERE status = 'PENDING' LIMIT 1;")
    task_record = cur.fetchone()
    
    if task_record:
      task_id = task_record[0]
      cur.execute("UPDATE Maintenance_Tasks SET status = 'IN_PROGRESS' WHERE id = %s;", (task_id,))
      conn.commit()
      
      cur.execute("SELECT old_status, new_status, action_type FROM Task_Log WHERE task_id = %s;", (task_id,))
      log_entry = cur.fetchone()
      
      if log_entry:
        print(f"УСПЕХ: Запись в логе создана. Старый статус: {log_entry[0]}, Новый: {log_entry[1]}, Действие: {log_entry[2]}")
      else:
        print("ПРОВАЛ: Запись в Task_Log не найдена.")
    
    else: 
      print("Нет задач со статусом PENDING для тестирования.")
      

if __name__ == "__main__":
  try:
    connection = psycopg2.connect(**DB_CONFIG)
    is_loaded = load_csv_data(connection)
    
    if is_loaded:
      test_triggers_and_functions(connection)
  
  except Exception as e:
    print(f"Ошибка подключения или выполнения: {e}")
  finally:
    if 'connection' in locals() and connection:
      connection.close()
