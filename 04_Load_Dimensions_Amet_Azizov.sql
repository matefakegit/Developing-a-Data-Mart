-- =====================================================================
-- File: 04_Load_Dimensions_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script fills every dimension table with data from staging.
--   Run it after script 01 (staging load) and 02 (dimension tables).
-- =====================================================================

SET search_path TO northwind_dm, public;

-- ---------------------------------------------------------------------
-- Reload supplier dimension.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimSupplier CASCADE;

INSERT INTO DimSupplier (
    SupplierID, CompanyName, ContactName, ContactTitle, Address, City,
    Region, PostalCode, Country, Phone, Fax, HomePage
)
SELECT
    supplier_id,
    company_name,
    contact_name,
    contact_title,
    address,
    city,
    region,
    postal_code,
    country,
    phone,
    fax,
    home_page
FROM staging_suppliers;

-- ---------------------------------------------------------------------
-- Reload category dimension.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimCategory CASCADE;

INSERT INTO DimCategory (CategoryID, CategoryName, Description)
SELECT category_id, category_name, description
FROM staging_categories;

-- ---------------------------------------------------------------------
-- Reload product dimension.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimProduct CASCADE;

INSERT INTO DimProduct (
    ProductID, ProductName, SupplierID, CategoryID, QuantityPerUnit,
    UnitPrice, UnitsInStock, UnitsOnOrder, ReorderLevel, IsDiscontinued
)
SELECT
    p.product_id,
    p.product_name,
    p.supplier_id,
    p.category_id,
    p.quantity_per_unit,
    p.unit_price,
    p.units_in_stock,
    p.units_on_order,
    p.reorder_level,
    p.discontinued
FROM staging_products p;

-- ---------------------------------------------------------------------
-- Reload customer dimension and add simple segment flags.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimCustomer CASCADE;

WITH customer_metrics AS (
    SELECT
        o.customer_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(od.unit_price * od.quantity * (1 - od.discount)) AS revenue
    FROM staging_orders o
    JOIN staging_order_details od ON od.order_id = o.order_id
    GROUP BY o.customer_id
)
INSERT INTO DimCustomer (
    CustomerID, CompanyName, ContactName, ContactTitle, Address, City,
    Region, PostalCode, Country, Phone, Fax, CustomerSegment, Market
)
SELECT
    c.customer_id,
    c.company_name,
    c.contact_name,
    c.contact_title,
    c.address,
    c.city,
    c.region,
    c.postal_code,
    c.country,
    c.phone,
    c.fax,
    CASE
        WHEN cm.order_count >= 20 OR cm.revenue >= 75000 THEN 'Strategic'
        WHEN cm.order_count BETWEEN 10 AND 19 OR cm.revenue >= 30000 THEN 'Core'
        WHEN cm.order_count BETWEEN 5 AND 9 THEN 'Growth'
        ELSE 'Transactional'
    END AS customer_segment,
    CASE
        WHEN c.country IN ('USA', 'Canada', 'Mexico') THEN 'North America'
        WHEN c.country IN ('UK', 'France', 'Germany', 'Spain', 'Sweden',
                           'Finland', 'Italy', 'Norway', 'Portugal', 'Denmark',
                           'Ireland', 'Belgium', 'Switzerland', 'Austria')
            THEN 'Europe'
        WHEN c.country IN ('Brazil', 'Argentina', 'Venezuela') THEN 'LATAM'
        WHEN c.country IN ('Australia', 'New Zealand') THEN 'Oceania'
        WHEN c.country IN ('Japan', 'Singapore', 'Philippines') THEN 'APAC'
        ELSE 'Other'
    END AS market
FROM staging_customers c
LEFT JOIN customer_metrics cm ON cm.customer_id = c.customer_id;

-- ---------------------------------------------------------------------
-- Reload employee dimension and calculate years in company.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimEmployee CASCADE;

INSERT INTO DimEmployee (
    EmployeeID, FirstName, LastName, Title, TitleOfCourtesy, BirthDate,
    HireDate, City, Region, Country, ManagerID, TenureYears
)
SELECT
    e.employee_id,
    e.first_name,
    e.last_name,
    e.title,
    e.title_of_courtesy,
    e.birth_date,
    e.hire_date,
    e.city,
    e.region,
    e.country,
    e.reports_to,
    ROUND((current_date - e.hire_date)::NUMERIC / 365.25, 2)
FROM staging_employees e;

-- ---------------------------------------------------------------------
-- Reload shipper dimension.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimShipper CASCADE;

INSERT INTO DimShipper (ShipperID, CompanyName, Phone)
SELECT shipper_id, company_name, phone
FROM staging_shippers;

-- ---------------------------------------------------------------------
-- Reload date dimension.
-- ---------------------------------------------------------------------
TRUNCATE TABLE DimDate RESTART IDENTITY CASCADE;

WITH all_dates AS (
    SELECT order_date AS d FROM staging_orders WHERE order_date IS NOT NULL
    UNION
    SELECT required_date AS d FROM staging_orders WHERE required_date IS NOT NULL
    UNION
    SELECT shipped_date AS d FROM staging_orders WHERE shipped_date IS NOT NULL
),
calendar AS (
    SELECT DISTINCT d::date AS calendar_date
    FROM all_dates
)
INSERT INTO DimDate (
    FullDate, Day, DayName, Month, MonthName, Quarter, Year, WeekOfYear, IsWeekend
)
SELECT
    calendar_date,
    EXTRACT(DAY FROM calendar_date)::INT,
    TO_CHAR(calendar_date, 'FMDay'),
    EXTRACT(MONTH FROM calendar_date)::INT,
    TO_CHAR(calendar_date, 'FMMONTH'),
    EXTRACT(QUARTER FROM calendar_date)::INT,
    EXTRACT(YEAR FROM calendar_date)::INT,
    EXTRACT(WEEK FROM calendar_date)::INT,
    CASE WHEN EXTRACT(ISODOW FROM calendar_date) IN (6, 7) THEN TRUE ELSE FALSE END
FROM calendar
ORDER BY calendar_date;

-- =====================================================================
-- End of file.
-- =====================================================================

