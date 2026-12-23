select
    EmployeeId                as employee_id,
    FirstName                 as first_name,
    LastName                  as last_name,
    Title                     as title,
    ReportsTo                 as reports_to_employee_id,
    cast(BirthDate as date)   as birth_date,
    cast(HireDate as date)    as hire_date,
    City                      as city,
    Country                   as country,
    Email                     as email
from {{ source('raw', 'Employee') }}
