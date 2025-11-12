-- =====================================================================
-- File: 02_Dimension_Tables_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script builds the dimension tables for suppliers, products,
--   customers, dates, employees, and shippers.
--   Run it after you refresh the staging data.
-- =====================================================================

SET search_path TO northwind_dm, public;

-- ---------------------------------------------------------------------
-- Supplier dimension: stores supplier details.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimSupplier (
    SupplierID      INT PRIMARY KEY,
    CompanyName     VARCHAR(40) NOT NULL,
    ContactName     VARCHAR(30),
    ContactTitle    VARCHAR(30),
    Address         VARCHAR(60),
    City            VARCHAR(15),
    Region          VARCHAR(15),
    PostalCode      VARCHAR(10),
    Country         VARCHAR(15),
    Phone           VARCHAR(24),
    Fax             VARCHAR(24),
    HomePage        TEXT
);

-- Index to help filter by country and city.
CREATE INDEX IF NOT EXISTS IX_DimSupplier_Country_City
    ON DimSupplier (Country, City);

-- ---------------------------------------------------------------------
-- Category dimension: groups products by category.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimCategory (
    CategoryID      INT PRIMARY KEY,
    CategoryName    VARCHAR(15) NOT NULL,
    Description     TEXT
);

-- ---------------------------------------------------------------------
-- Product dimension: links to category and supplier and keeps stock info.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimProduct (
    ProductID        INT PRIMARY KEY,
    ProductName      VARCHAR(40) NOT NULL,
    SupplierID       INT REFERENCES DimSupplier (SupplierID),
    CategoryID       INT REFERENCES DimCategory (CategoryID),
    QuantityPerUnit  VARCHAR(20),
    UnitPrice        NUMERIC(12,2),
    UnitsInStock     SMALLINT,
    UnitsOnOrder     SMALLINT,
    ReorderLevel     SMALLINT,
    IsDiscontinued   BOOLEAN DEFAULT FALSE
);

CREATE INDEX IF NOT EXISTS IX_DimProduct_Category
    ON DimProduct (CategoryID);

-- ---------------------------------------------------------------------
-- Customer dimension: adds simple segment and market flags.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimCustomer (
    CustomerID        VARCHAR(5) PRIMARY KEY,
    CompanyName       VARCHAR(40) NOT NULL,
    ContactName       VARCHAR(30),
    ContactTitle      VARCHAR(30),
    Address           VARCHAR(60),
    City              VARCHAR(15),
    Region            VARCHAR(15),
    PostalCode        VARCHAR(10),
    Country           VARCHAR(15),
    Phone             VARCHAR(24),
    Fax               VARCHAR(24),
    CustomerSegment   VARCHAR(20),
    Market            VARCHAR(15)
);

CREATE INDEX IF NOT EXISTS IX_DimCustomer_Segment
    ON DimCustomer (CustomerSegment, Market);

-- ---------------------------------------------------------------------
-- Date dimension: shared calendar table.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimDate (
    DateID        SERIAL PRIMARY KEY,
    FullDate      DATE NOT NULL UNIQUE,
    Day           INT NOT NULL,
    DayName       VARCHAR(9) NOT NULL,
    Month         INT NOT NULL,
    MonthName     VARCHAR(9) NOT NULL,
    Quarter       INT NOT NULL,
    Year          INT NOT NULL,
    WeekOfYear    INT NOT NULL,
    IsWeekend     BOOLEAN NOT NULL
);

-- ---------------------------------------------------------------------
-- Employee dimension: keeps sales staff data.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimEmployee (
    EmployeeID       INT PRIMARY KEY,
    FirstName        VARCHAR(10) NOT NULL,
    LastName         VARCHAR(20) NOT NULL,
    Title            VARCHAR(30),
    TitleOfCourtesy  VARCHAR(25),
    BirthDate        DATE,
    HireDate         DATE,
    City             VARCHAR(15),
    Region           VARCHAR(15),
    Country          VARCHAR(15),
    ManagerID        INT,
    TenureYears      NUMERIC(5,2)
);

CREATE INDEX IF NOT EXISTS IX_DimEmployee_Manager
    ON DimEmployee (ManagerID);

-- ---------------------------------------------------------------------
-- Shipper dimension: reference for delivery companies.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS DimShipper (
    ShipperID     INT PRIMARY KEY,
    CompanyName   VARCHAR(40) NOT NULL,
    Phone         VARCHAR(24)
);

-- =====================================================================
-- End of file.
-- =====================================================================


