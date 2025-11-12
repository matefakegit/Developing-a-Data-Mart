-- =====================================================================
-- File: 06_BI_Queries_Amet_Azizov.sql
-- Author: Amet Azizov
-- Description:
--   This script contains sample BI queries for the supplier, product,
--   customer, and sales data marts.
--   Run them after all load scripts are finished.
-- =====================================================================

SET search_path TO northwind_dm, public;

-- ---------------------------------------------------------------------
-- SUPPLIERS DATA MART
-- ---------------------------------------------------------------------

-- Q1. Supplier performance: revenue, discount, freight share, average quantity.
SELECT
    s.CompanyName,
    dd.Year,
    SUM(fp.ExtendedCost)                            AS supplier_revenue,
    AVG(fp.DiscountPct)                             AS avg_discount_pct,
    SUM(fp.FreightShare)                            AS freight_cost_allocated,
    AVG(fp.Quantity)                                AS avg_line_quantity,
    COUNT(DISTINCT fp.OrderID)                      AS orders_served
FROM FactSupplierProcurement fp
JOIN DimSupplier s ON s.SupplierID = fp.SupplierID
JOIN DimDate dd ON dd.DateID = fp.DateID
GROUP BY s.CompanyName, dd.Year
ORDER BY supplier_revenue DESC;

-- Q2. Suppliers with high discount but also strong revenue.
WITH supplier_stats AS (
    SELECT
        fp.SupplierID,
        SUM(fp.ExtendedCost) AS total_revenue,
        AVG(fp.DiscountPct) AS avg_discount
    FROM FactSupplierProcurement fp
    GROUP BY fp.SupplierID
)
SELECT
    s.CompanyName,
    ss.total_revenue,
    ss.avg_discount
FROM supplier_stats ss
JOIN DimSupplier s ON s.SupplierID = ss.SupplierID
WHERE ss.total_revenue > (SELECT PERCENTILE_CONT(0.5)
                          WITHIN GROUP (ORDER BY total_revenue)
                          FROM supplier_stats)
ORDER BY ss.avg_discount DESC;

-- ---------------------------------------------------------------------
-- PRODUCTS DATA MART
-- ---------------------------------------------------------------------

-- Q3. Net sales by category and discontinued flag.
SELECT
    c.CategoryName,
    p.IsDiscontinued,
    SUM(fs.NetAmount)   AS net_sales,
    SUM(fs.QuantitySold) AS units_sold,
    COUNT(DISTINCT fs.ProductID) AS distinct_products
FROM FactSales fs
JOIN DimProduct p ON p.ProductID = fs.ProductID
JOIN DimCategory c ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName, p.IsDiscontinued
ORDER BY net_sales DESC;

-- Q4. Top 10 products by revenue growth (last year vs previous year).
WITH sales_by_year AS (
    SELECT
        fs.ProductID,
        dd.Year,
        SUM(fs.NetAmount) AS revenue
    FROM FactSales fs
    JOIN DimDate dd ON dd.DateID = fs.DateID
    GROUP BY fs.ProductID, dd.Year
),
ranked AS (
    SELECT
        p.ProductName,
        sb.current_year,
        sy.revenue AS current_revenue,
        py.revenue AS previous_revenue,
        CASE
            WHEN py.revenue IS NULL OR py.revenue = 0 THEN NULL
            ELSE (sy.revenue - py.revenue) / py.revenue
        END AS growth_ratio
    FROM (
        SELECT DISTINCT Year AS current_year
        FROM sales_by_year
        ORDER BY current_year DESC
        LIMIT 1
    ) sb
    JOIN sales_by_year sy ON sy.Year = sb.current_year
    LEFT JOIN sales_by_year py
           ON py.ProductID = sy.ProductID
          AND py.Year = sb.current_year - 1
    JOIN DimProduct p ON p.ProductID = sy.ProductID
)
SELECT *
FROM ranked
ORDER BY growth_ratio DESC NULLS LAST
LIMIT 10;

-- ---------------------------------------------------------------------
-- CUSTOMERS DATA MART
-- ---------------------------------------------------------------------

-- Q5. Lifetime value summary per customer with segment info.
SELECT
    dc.CompanyName,
    dc.CustomerSegment,
    dc.Market,
    SUM(fcs.TotalAmount)     AS lifetime_value,
    SUM(fcs.NumberOfOrders)  AS total_orders,
    AVG(fcs.AverageDiscountPct) AS avg_discount_pct,
    AVG(fcs.UniqueProducts)  AS avg_unique_products_per_day
FROM FactCustomerSales fcs
JOIN DimCustomer dc ON dc.CustomerID = fcs.CustomerID
GROUP BY dc.CompanyName, dc.CustomerSegment, dc.Market
ORDER BY lifetime_value DESC;

-- Q6. Orders per quarter by customer segment.
SELECT
    dd.Year,
    dd.Quarter,
    dc.CustomerSegment,
    SUM(fcs.NumberOfOrders) AS orders_placed
FROM FactCustomerSales fcs
JOIN DimCustomer dc ON dc.CustomerID = fcs.CustomerID
JOIN DimDate dd ON dd.DateID = fcs.DateID
GROUP BY dd.Year, dd.Quarter, dc.CustomerSegment
ORDER BY dd.Year, dd.Quarter, dc.CustomerSegment;

-- ---------------------------------------------------------------------
-- SALES DATA MART
-- ---------------------------------------------------------------------

-- Q7. Monthly net sales by market (freight included).
SELECT
    dd.Year,
    dd.Month,
    dc.Market,
    SUM(fs.NetAmount) AS net_sales
FROM FactSales fs
JOIN DimCustomer dc ON dc.CustomerID = fs.CustomerID
JOIN DimDate dd ON dd.DateID = fs.DateID
GROUP BY dd.Year, dd.Month, dc.Market
ORDER BY dd.Year, dd.Month, dc.Market;

-- Q8. Net sales by employee and shipper.
SELECT
    de.FirstName || ' ' || de.LastName AS employee_name,
    ds.CompanyName AS shipper,
    SUM(fs.NetAmount) AS net_sales,
    SUM(fs.QuantitySold) AS units_sold,
    AVG(fs.DiscountPct) AS avg_discount_pct
FROM FactSales fs
JOIN DimEmployee de ON de.EmployeeID = fs.EmployeeID
LEFT JOIN DimShipper ds ON ds.ShipperID = fs.ShipperID
GROUP BY employee_name, ds.CompanyName
ORDER BY net_sales DESC;

-- Q9. Share of late orders per month.
SELECT
    dd.Year,
    dd.Month,
    ROUND(
        AVG(
            CASE
                WHEN o.shipped_date IS NOT NULL
                     AND o.required_date IS NOT NULL
                     AND o.shipped_date > o.required_date
                THEN 1 ELSE 0 END
        ) * 100, 2
    ) AS late_shipments_pct
FROM FactSales fs
JOIN staging_orders o ON o.order_id = fs.OrderID
JOIN DimDate dd ON dd.DateID = fs.DateID
GROUP BY dd.Year, dd.Month
ORDER BY dd.Year, dd.Month;

-- =====================================================================
-- End of file.
-- =====================================================================


