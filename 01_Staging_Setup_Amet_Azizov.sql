-- =====================================================================
-- File: 01_Staging_Setup_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script creates the schema for the data mart.
--   It also builds the staging tables and loads data from Northwind.
--   Run this script before the others.
-- =====================================================================

-- Create the schema for staging and mart tables.
CREATE SCHEMA IF NOT EXISTS northwind_dm;

-- Set the search path so we can use the schema without prefixes.
SET search_path TO northwind_dm, public;

-- Staging tables: copies of the source tables. IF NOT EXISTS lets us rerun.

CREATE TABLE IF NOT EXISTS staging_suppliers (
    supplier_id       INT PRIMARY KEY,
    company_name      VARCHAR(40),
    contact_name      VARCHAR(30),
    contact_title     VARCHAR(30),
    address           VARCHAR(60),
    city              VARCHAR(15),
    region            VARCHAR(15),
    postal_code       VARCHAR(10),
    country           VARCHAR(15),
    phone             VARCHAR(24),
    fax               VARCHAR(24),
    home_page         TEXT
);

CREATE TABLE IF NOT EXISTS staging_products (
    product_id        INT PRIMARY KEY,
    product_name      VARCHAR(40),
    supplier_id       INT,
    category_id       INT,
    quantity_per_unit VARCHAR(20),
    unit_price        NUMERIC(12,2),
    units_in_stock    SMALLINT,
    units_on_order    SMALLINT,
    reorder_level     SMALLINT,
    discontinued      BOOLEAN
);

CREATE TABLE IF NOT EXISTS staging_categories (
    category_id   INT PRIMARY KEY,
    category_name VARCHAR(15),
    description   TEXT
);

CREATE TABLE IF NOT EXISTS staging_customers (
    customer_id    VARCHAR(5) PRIMARY KEY,
    company_name   VARCHAR(40),
    contact_name   VARCHAR(30),
    contact_title  VARCHAR(30),
    address        VARCHAR(60),
    city           VARCHAR(15),
    region         VARCHAR(15),
    postal_code    VARCHAR(10),
    country        VARCHAR(15),
    phone          VARCHAR(24),
    fax            VARCHAR(24)
);

CREATE TABLE IF NOT EXISTS staging_employees (
    employee_id        INT PRIMARY KEY,
    last_name          VARCHAR(20),
    first_name         VARCHAR(10),
    title              VARCHAR(30),
    title_of_courtesy  VARCHAR(25),
    birth_date         DATE,
    hire_date          DATE,
    address            VARCHAR(60),
    city               VARCHAR(15),
    region             VARCHAR(15),
    postal_code        VARCHAR(10),
    country            VARCHAR(15),
    home_phone         VARCHAR(24),
    extension          VARCHAR(4),
    notes              TEXT,
    reports_to         INT,
    photo_path         VARCHAR(255)
);

CREATE TABLE IF NOT EXISTS staging_shippers (
    shipper_id   INT PRIMARY KEY,
    company_name VARCHAR(40),
    phone        VARCHAR(24)
);

CREATE TABLE IF NOT EXISTS staging_orders (
    order_id        INT PRIMARY KEY,
    customer_id     VARCHAR(5),
    employee_id     INT,
    order_date      DATE,
    required_date   DATE,
    shipped_date    DATE,
    ship_via        INT,
    freight         NUMERIC(12,2),
    ship_name       VARCHAR(40),
    ship_address    VARCHAR(60),
    ship_city       VARCHAR(15),
    ship_region     VARCHAR(15),
    ship_postal_code VARCHAR(10),
    ship_country    VARCHAR(15)
);

CREATE TABLE IF NOT EXISTS staging_order_details (
    order_id   INT,
    product_id INT,
    unit_price NUMERIC(12,2),
    quantity   SMALLINT,
    discount   NUMERIC(5,2),
    PRIMARY KEY (order_id, product_id)
);

-- Copy data from the source schema into the staging tables.

DO
$$
DECLARE
    candidate      TEXT;
    source_schema  TEXT;
    preferred_list TEXT[] := ARRAY['northwind', 'public'];
BEGIN
    -- Try to find the schema that keeps the original Northwind tables.
    FOREACH candidate IN ARRAY preferred_list LOOP
        PERFORM 1
        FROM information_schema.tables
        WHERE table_schema = candidate
          AND table_name = 'orders';

        IF FOUND THEN
            source_schema := candidate;
            EXIT;
        END IF;
    END LOOP;

    IF source_schema IS NULL THEN
        RAISE EXCEPTION
            'Cannot find the source schema with Northwind tables. '
            'Update preferred_list or set the correct name.';
    END IF;

    -- Suppliers
    EXECUTE format('TRUNCATE TABLE %I.staging_suppliers', current_schema);
    EXECUTE format('INSERT INTO %I.staging_suppliers
                    SELECT *
                      FROM %I.suppliers', current_schema, source_schema);

    -- Products
    EXECUTE format('TRUNCATE TABLE %I.staging_products', current_schema);
    EXECUTE format('INSERT INTO %I.staging_products
                    SELECT *
                      FROM %I.products', current_schema, source_schema);

    -- Categories
    EXECUTE format('TRUNCATE TABLE %I.staging_categories', current_schema);
    EXECUTE format('INSERT INTO %I.staging_categories
                    SELECT *
                      FROM %I.categories', current_schema, source_schema);

    -- Customers
    EXECUTE format('TRUNCATE TABLE %I.staging_customers', current_schema);
    EXECUTE format('INSERT INTO %I.staging_customers
                    SELECT *
                      FROM %I.customers', current_schema, source_schema);

    -- Employees
    EXECUTE format('TRUNCATE TABLE %I.staging_employees', current_schema);
    EXECUTE format('INSERT INTO %I.staging_employees
                    SELECT *
                      FROM %I.employees', current_schema, source_schema);

    -- Shippers
    EXECUTE format('TRUNCATE TABLE %I.staging_shippers', current_schema);
    EXECUTE format('INSERT INTO %I.staging_shippers
                    SELECT *
                      FROM %I.shippers', current_schema, source_schema);

    -- Orders
    EXECUTE format('TRUNCATE TABLE %I.staging_orders', current_schema);
    EXECUTE format('INSERT INTO %I.staging_orders
                    SELECT *
                      FROM %I.orders', current_schema, source_schema);

    -- Order details
    EXECUTE format('TRUNCATE TABLE %I.staging_order_details', current_schema);
    EXECUTE format('INSERT INTO %I.staging_order_details
                    SELECT *
                      FROM %I.order_details', current_schema, source_schema);
END;
$$;

-- =====================================================================
-- End of file.
-- =====================================================================


