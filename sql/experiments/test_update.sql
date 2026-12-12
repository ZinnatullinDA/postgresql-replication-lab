
UPDATE employees
SET salary = 120000
WHERE full_name = 'Replication Test Employee'
RETURNING *;
