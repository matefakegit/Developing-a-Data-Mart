-- =====================================================================
-- File: 03_Fact_Tables_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script creates the fact tables for supplier, product,
--   customer, and sales analysis.
-- =====================================================================

SET search_path TO northwind_dm, public;

-- ---------------------------------------------------------------------
-- Procurement fact: one row per order detail line, focused on suppliers.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS FactSupplierProcurement (
    FactSupplierProcurementID SERIAL PRIMARY KEY,
    OrderID        INT NOT NULL,
    DateID         INT NOT NULL REFERENCES DimDate (DateID),
    SupplierID     INT NOT NULL REFERENCES DimSupplier (SupplierID),
    ProductID      INT NOT NULL REFERENCES DimProduct (ProductID),
    Quantity       INT NOT NULL,
    UnitCost       NUMERIC(12,2) NOT NULL,
    DiscountPct    NUMERIC(5,2) NOT NULL,
    ExtendedCost   NUMERIC(14,2) NOT NULL,
    FreightShare   NUMERIC(14,2) NOT NULL,
    CreatedAt      TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (OrderID, ProductID)
);

CREATE INDEX IF NOT EXISTS IX_FactSupplierProcurement_Supplier_Date
    ON FactSupplierProcurement (SupplierID, DateID);

-- ---------------------------------------------------------------------
-- Core sales fact: keeps every order line for wide analysis.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS FactSales (
    FactSalesID     SERIAL PRIMARY KEY,
    OrderID         INT NOT NULL,
    OrderLine       INT NOT NULL,
    DateID          INT NOT NULL REFERENCES DimDate (DateID),
    CustomerID      VARCHAR(5) NOT NULL REFERENCES DimCustomer (CustomerID),
    ProductID       INT NOT NULL REFERENCES DimProduct (ProductID),
    SupplierID      INT NOT NULL REFERENCES DimSupplier (SupplierID),
    EmployeeID      INT NOT NULL REFERENCES DimEmployee (EmployeeID),
    ShipperID       INT REFERENCES DimShipper (ShipperID),
    QuantitySold    INT NOT NULL,
    UnitPrice       NUMERIC(12,2) NOT NULL,
    DiscountPct     NUMERIC(5,2) NOT NULL,
    ExtendedAmount  NUMERIC(14,2) NOT NULL,
    GrossAmount     NUMERIC(14,2) NOT NULL,
    NetAmount       NUMERIC(14,2) NOT NULL,
    FreightShare    NUMERIC(14,2) NOT NULL,
    MarginAmount    NUMERIC(14,2),
    CreatedAt       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (OrderID, OrderLine)
);

CREATE INDEX IF NOT EXISTS IX_FactSales_Date_Product
    ON FactSales (DateID, ProductID);

CREATE INDEX IF NOT EXISTS IX_FactSales_Customer
    ON FactSales (CustomerID);

-- ---------------------------------------------------------------------
-- Customer fact: daily totals per customer for quick reports.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS FactCustomerSales (
    FactCustomerSalesID SERIAL PRIMARY KEY,
    DateID             INT NOT NULL REFERENCES DimDate (DateID),
    CustomerID         VARCHAR(5) NOT NULL REFERENCES DimCustomer (CustomerID),
    TotalAmount        NUMERIC(14,2) NOT NULL,
    TotalQuantity      INT NOT NULL,
    NumberOfOrders     INT NOT NULL,
    AverageDiscountPct NUMERIC(5,2) NOT NULL,
    UniqueProducts     INT NOT NULL,
    CreatedAt          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (DateID, CustomerID)
);

CREATE INDEX IF NOT EXISTS IX_FactCustomerSales_Customer
    ON FactCustomerSales (CustomerID, DateID);

-- =====================================================================
-- End of file.
-- =====================================================================


