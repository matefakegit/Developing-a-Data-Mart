-- =====================================================================
-- File: 05_Load_Facts_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script fills the fact tables with data from staging and dimensions.
--   Use it after scripts 01-04 are complete.
-- =====================================================================

SET search_path TO northwind_dm, public;

-- Build a helper temp table with order line data.
DROP TABLE IF EXISTS order_context;

CREATE TEMP TABLE order_context
ON COMMIT DROP
AS
SELECT
    od.order_id,
    od.product_id,
    od.unit_price,
    od.quantity,
    od.discount,
    o.customer_id,
    o.employee_id,
    o.ship_via AS shipper_id,
    o.order_date,
    COALESCE(o.order_date, o.required_date, o.shipped_date) AS fact_date,
    p.supplier_id,
    COALESCE(o.freight, 0) AS freight,
    SUM(od.quantity) OVER (PARTITION BY od.order_id) AS order_total_qty,
    ROW_NUMBER() OVER (PARTITION BY od.order_id ORDER BY od.product_id) AS line_number
FROM staging_order_details od
JOIN staging_orders o ON o.order_id = od.order_id
JOIN staging_products p ON p.product_id = od.product_id;

-- ---------------------------------------------------------------------
-- Load supplier procurement fact.
-- ---------------------------------------------------------------------
TRUNCATE TABLE FactSupplierProcurement RESTART IDENTITY CASCADE;

INSERT INTO FactSupplierProcurement (
    OrderID, DateID, SupplierID, ProductID,
    Quantity, UnitCost, DiscountPct, ExtendedCost, FreightShare
)
SELECT
    oc.order_id,
    dd.DateID,
    oc.supplier_id,
    oc.product_id,
    oc.quantity,
    oc.unit_price,
    oc.discount,
    ROUND(oc.unit_price * oc.quantity * (1 - oc.discount::NUMERIC), 2),
    ROUND(
        CASE
            WHEN oc.order_total_qty = 0 THEN 0
            ELSE oc.freight * oc.quantity::NUMERIC / oc.order_total_qty
        END,
        2
    )
FROM order_context oc
JOIN DimDate dd ON dd.FullDate = oc.fact_date;

-- ---------------------------------------------------------------------
-- Load detailed sales fact.
-- ---------------------------------------------------------------------
TRUNCATE TABLE FactSales RESTART IDENTITY CASCADE;

INSERT INTO FactSales (
    OrderID, OrderLine, DateID, CustomerID, ProductID,
    SupplierID, EmployeeID, ShipperID, QuantitySold, UnitPrice,
    DiscountPct, ExtendedAmount, GrossAmount, NetAmount,
    FreightShare, MarginAmount
)
SELECT
    oc.order_id,
    oc.line_number,
    dd.DateID,
    oc.customer_id,
    oc.product_id,
    oc.supplier_id,
    oc.employee_id,
    oc.shipper_id,
    oc.quantity,
    oc.unit_price,
    oc.discount::NUMERIC AS discount,
    ROUND(oc.unit_price * oc.quantity * (1 - oc.discount::NUMERIC), 2) AS extended_amount,
    ROUND(oc.unit_price * oc.quantity, 2) AS gross_amount,
    ROUND(oc.unit_price * oc.quantity * (1 - oc.discount::NUMERIC), 2) AS net_amount_before_freight,
    ROUND(
        CASE
            WHEN oc.order_total_qty = 0 THEN 0
            ELSE oc.freight * oc.quantity::NUMERIC / oc.order_total_qty
        END,
        2
    ) AS freight_share,
    NULL::NUMERIC(14,2) AS margin_amount
FROM order_context oc
JOIN DimDate dd ON dd.FullDate = oc.fact_date;

-- Add freight to the net amount.
UPDATE FactSales
SET NetAmount = ExtendedAmount + FreightShare;

-- ---------------------------------------------------------------------
-- Load daily customer totals.
-- ---------------------------------------------------------------------
TRUNCATE TABLE FactCustomerSales RESTART IDENTITY CASCADE;

INSERT INTO FactCustomerSales (
    DateID, CustomerID, TotalAmount, TotalQuantity,
    NumberOfOrders, AverageDiscountPct, UniqueProducts
)
SELECT
    fs.DateID,
    fs.CustomerID,
    SUM(fs.NetAmount) AS total_amount,
    SUM(fs.QuantitySold) AS total_quantity,
    COUNT(DISTINCT fs.OrderID) AS number_of_orders,
    ROUND(AVG(fs.DiscountPct), 4) AS average_discount_pct,
    COUNT(DISTINCT fs.ProductID) AS unique_products
FROM FactSales fs
GROUP BY fs.DateID, fs.CustomerID;

-- =====================================================================
-- End of file.
-- =====================================================================

