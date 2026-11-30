COPY Users FROM '/mock_data/users.csv' WITH (FORMAT csv, HEADER true);
COPY Vehicles FROM '/mock_data/vehicles.csv' WITH (FORMAT csv, HEADER true);
COPY Maintenance_Plans FROM '/mock_data/plans.csv' WITH (FORMAT csv, HEADER true);
COPY Work_Orders FROM '/mock_data/work_orders.csv' WITH (FORMAT csv, HEADER true);
COPY Maintenance_Tasks FROM '/mock_data/tasks.csv' WITH (FORMAT csv, HEADER true);