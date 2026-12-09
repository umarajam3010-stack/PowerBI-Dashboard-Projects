CREATE DATABASE altasdata;
use altasdata;
select * from order_items;

SELECT VERSION();
SHOW GLOBAL VARIABLES LIKE 'local_infile';
SET GLOBAL local_infile = 1;

CREATE DATABASE project_atlas;
USE project_atlas;

SHOW VARIABLES LIKE 'secure_file_priv';

CREATE DATABASE IF NOT EXISTS project_atlas;
USE project_atlas;

CREATE TABLE IF NOT EXISTS customers (
    customer_id VARCHAR(50),
    customer_code VARCHAR(50),
    segment VARCHAR(100),
    region VARCHAR(100),
    joined_date DATE
);

CREATE TABLE IF NOT EXISTS inventory_snapshots (
    snapshot_date DATE,
    warehouse_id VARCHAR(50),
    product_id VARCHAR(50),
    on_hand_units INT,
    reserved_units INT,
    unit_inventory_cost DECIMAL(12,2)
);

CREATE TABLE IF NOT EXISTS operating_expenses (
    expense_id VARCHAR(50),
    warehouse_id VARCHAR(50),
    expense_date DATE,
    expense_category VARCHAR(100),
    amount DECIMAL(12,2)
);

CREATE TABLE IF NOT EXISTS orders (
    order_id VARCHAR(50),
    customer_id VARCHAR(50),
    warehouse_id VARCHAR(50),
    order_date DATE,
    channel VARCHAR(100),
    payment_terms_days INT
);

CREATE TABLE IF NOT EXISTS order_items (
    order_item_id VARCHAR(50),
    order_id VARCHAR(50),
    product_id VARCHAR(50),
    quantity INT,
    unit_selling_price DECIMAL(12,2),
    discount_pct DECIMAL(7,4),
    actual_unit_cost DECIMAL(12,2)
);

CREATE TABLE IF NOT EXISTS products (
    product_id VARCHAR(50),
    sku VARCHAR(100),
    category VARCHAR(100),
    supplier_id VARCHAR(50),
    standard_unit_cost DECIMAL(12,2),
    list_price DECIMAL(12,2),
    weight_kg DECIMAL(10,3)
);

CREATE TABLE IF NOT EXISTS purchase_orders (
    purchase_order_id VARCHAR(50),
    supplier_id VARCHAR(50),
    product_id VARCHAR(50),
    warehouse_id VARCHAR(50),
    order_date DATE,
    expected_receipt_date DATE,
    actual_receipt_date DATE,
    ordered_quantity INT,
    received_quantity INT,
    unit_purchase_cost DECIMAL(12,2)
);

CREATE TABLE IF NOT EXISTS returns (
    return_id VARCHAR(50),
    order_item_id VARCHAR(50),
    return_date DATE,
    returned_quantity INT,
    refund_amount DECIMAL(12,2),
    recovered_inventory_value DECIMAL(12,2),
    reverse_logistics_cost DECIMAL(12,2),
    reason_code VARCHAR(100)
);

CREATE TABLE IF NOT EXISTS service_complaints (
    complaint_id VARCHAR(50),
    order_id VARCHAR(50),
    opened_date DATE,
    category VARCHAR(100),
    resolution_hours DECIMAL(10,2),
    satisfaction_score DECIMAL(5,2)
);

CREATE TABLE IF NOT EXISTS shipments (
    shipment_id VARCHAR(50),
    order_id VARCHAR(50),
    carrier VARCHAR(100),
    dispatch_date DATE,
    promised_date DATE,
    delivered_date DATE,
    freight_cost DECIMAL(12,2)
);

CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id VARCHAR(50),
    supplier_code VARCHAR(50),
    region VARCHAR(100),
    payment_terms_days INT
);

CREATE TABLE IF NOT EXISTS warehouses (
    warehouse_id VARCHAR(50),
    warehouse_name VARCHAR(150),
    city VARCHAR(100),
    region VARCHAR(100),
    capacity_units INT
);

select * from customers;
select * from order_items;

use project_atlas;

-- Dash board 1 Executive Overview
--  KPI 
--  Net Sales

SELECT
    SUM(oi.quantity * oi.unit_selling_price *
        (1 - oi.discount_pct)) AS Net_Sales
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id;

-- Total Product Cost

SELECT
    SUM(oi.quantity * oi.actual_unit_cost)
        AS Total_Product_Cost
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id;

--  Gross Profit

SELECT
    SUM(
        oi.quantity * oi.unit_selling_price *
        (1 - oi.discount_pct)
        -
        oi.quantity * oi.actual_unit_cost
    ) AS Gross_Profit
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id;

--  Gross Sales

SELECT
    SUM(oi.quantity * oi.unit_selling_price)
        AS Gross_Sales
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id;

--  Total Customers

SELECT
    COUNT(DISTINCT customer_id) AS Total_Customers
FROM customers;

-- Dashboard 2 Sales & Profitability Analysis
--  KPI 

--  Average Selling Price
SELECT
    SUM(quantity * unit_selling_price) /
    NULLIF(SUM(quantity), 0) AS Average_Selling_Price
FROM order_items;

--  Product Profit Contribution
SELECT
    SUM(
        quantity * unit_selling_price *
        (1 - discount_pct)
        -
        quantity * actual_unit_cost
    ) AS Product_Profit_Contribution
FROM order_items;

-- Profit Growth %
WITH YearlyProfit AS (
    SELECT
        YEAR(o.order_date) AS Sales_Year,
        SUM(
            oi.quantity * oi.unit_selling_price *
            (1 - oi.discount_pct)
            -
            oi.quantity * oi.actual_unit_cost
        ) AS Total_Profit
    FROM orders o
    JOIN order_items oi
        ON o.order_id = oi.order_id
    GROUP BY YEAR(o.order_date)
)
SELECT
    Sales_Year,
    Total_Profit,
    LAG(Total_Profit) OVER (
        ORDER BY Sales_Year
    ) AS Previous_Year_Profit,

    (
        (Total_Profit - LAG(Total_Profit) OVER (
            ORDER BY Sales_Year
        ))
        /
        NULLIF(LAG(Total_Profit) OVER (
            ORDER BY Sales_Year
        ), 0)
    ) * 100 AS Profit_Growth_Percentage

FROM YearlyProfit;

-- Profit Previous Year
SELECT
    SUM(
        oi.quantity * oi.unit_selling_price *
        (1 - oi.discount_pct)
        -
        oi.quantity * oi.actual_unit_cost
    ) AS Previous_Year_Profit
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE YEAR(o.order_date) = (
    SELECT MAX(YEAR(order_date)) - 1
    FROM orders
);

-- Discount %
SELECT
    SUM(quantity * unit_selling_price * discount_pct) /
    NULLIF(SUM(quantity * unit_selling_price), 0)
    AS Discount_Percentage
FROM order_items;

-- Profit Margin by Region

SELECT
    c.region,

    SUM(
        oi.quantity * oi.unit_selling_price *
        (1 - oi.discount_pct)
        -
        oi.quantity * oi.actual_unit_cost
    ) /
    NULLIF(
        SUM(
            oi.quantity * oi.unit_selling_price *
            (1 - oi.discount_pct)
        ), 0
    ) * 100 AS Profit_Margin

FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN customers c
    ON o.customer_id = c.customer_id

GROUP BY c.region
ORDER BY Profit_Margin;

--  Net Sales by Customer Segment

SELECT
    c.segment,
    SUM(
        oi.quantity * oi.unit_selling_price *
        (1 - oi.discount_pct)
    ) AS Net_Sales
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
JOIN customers c
    ON o.customer_id = c.customer_id
GROUP BY c.segment
ORDER BY Net_Sales DESC;

-- Dashboard 3  Supply Chain & Inventory Analysis

--  KPI Cards
-- Total On Hand Units
SELECT
    SUM(on_hand_units) AS Total_On_Hand_Units
FROM inventory_snapshots;

--  Reserved Units
SELECT
    SUM(reserved_units) AS Total_Reserved_Units
FROM inventory_snapshots;

--  Available Stock
SELECT
    SUM(on_hand_units - reserved_units)
        AS Available_Stock
FROM inventory_snapshots;

--  Total Inventory Value
SELECT
    SUM(on_hand_units * unit_inventory_cost)
        AS Total_Inventory_Value
FROM inventory_snapshots;

-- On Hand Units by Month

SELECT
    MONTH(snapshot_date) AS Month_Number,
    MONTHNAME(snapshot_date) AS Month_Name,
    SUM(on_hand_units) AS On_Hand_Units
FROM inventory_snapshots
GROUP BY
    MONTH(snapshot_date),
    MONTHNAME(snapshot_date)
ORDER BY Month_Number;

--  Inventory by Warehouse

SELECT
    warehouse_id,
    SUM(on_hand_units) AS On_Hand_Units
FROM inventory_snapshots
GROUP BY warehouse_id
ORDER BY On_Hand_Units DESC;

--  Inventory by Product

SELECT
    product_id,
    SUM(on_hand_units) AS On_Hand_Units,
    SUM(reserved_units) AS Reserved_Units,
    SUM(on_hand_units - reserved_units)
        AS Available_Stock
FROM inventory_snapshots
GROUP BY product_id
ORDER BY Available_Stock DESC;

--  Inventory Value by Month

SELECT
    MONTH(snapshot_date) AS Month_Number,
    MONTHNAME(snapshot_date) AS Month_Name,
    SUM(on_hand_units * unit_inventory_cost)
        AS Inventory_Value
FROM inventory_snapshots
GROUP BY
    MONTH(snapshot_date),
    MONTHNAME(snapshot_date)
ORDER BY Month_Number;



-- Dashboard 4 Delivery & Returns Analysis
-- KPI'S 
#Total Shipments
SELECT COUNT(shipment_id) AS Total_Shipments
FROM shipments; 

#Average Delivery Days
SELECT AVG(DATEDIFF(delivered_date, dispatch_date))
       AS Average_Delivery_Days
FROM shipments
WHERE delivered_date IS NOT NULL;

#Returned Quantity
SELECT SUM(returned_quantity) AS Returned_Quantity
FROM returns;

# Total Returns
SELECT COUNT(return_id) AS Total_Returns
FROM returns;

# Refund Amount
SELECT SUM(refund_amount) AS Total_Refund_Amount
FROM returns;

--  Total Returns by Reason Code

SELECT
    reason_code,
    COUNT(return_id) AS Total_Returns
FROM returns
GROUP BY reason_code
ORDER BY Total_Returns DESC;

--  Total Shipments by Month

SELECT
    MONTH(dispatch_date) AS Month_Number,
    MONTHNAME(dispatch_date) AS Month_Name,
    COUNT(shipment_id) AS Total_Shipments
FROM shipments
GROUP BY
    MONTH(dispatch_date),
    MONTHNAME(dispatch_date)
ORDER BY Month_Number;

-- Refund Amount by Reason Code

SELECT
    reason_code,
    SUM(refund_amount) AS Total_Refund_Amount
FROM returns
GROUP BY reason_code
ORDER BY Total_Refund_Amount DESC;

-- Total Shipments and Average Delivery Days by Carrier

SELECT
    carrier,
    COUNT(shipment_id) AS Total_Shipments,
    AVG(DATEDIFF(delivered_date, dispatch_date))
        AS Average_Delivery_Days
FROM shipments
WHERE delivered_date IS NOT NULL
GROUP BY carrier
ORDER BY Total_Shipments DESC;

-- Dashboard 5 Expenses & Customer Complaints
--  KPI'S

--  Total Operating Expenses
SELECT SUM(amount) AS Total_Operating_Expenses
FROM operating_expenses;

--  Average Expense
SELECT AVG(amount) AS Average_Expense
FROM operating_expenses;

--  Total Complaints
SELECT COUNT(complaint_id) AS Total_Complaints
FROM service_complaints;

--  Average Resolution Hours
SELECT AVG(resolution_hours) AS Average_Resolution_Hours
FROM service_complaints;

--  Satisfaction Responses
SELECT COUNT(satisfaction_score) AS Satisfaction_Responses
FROM service_complaints;

-- Total Complaints by Category

SELECT
    category,
    COUNT(complaint_id) AS Total_Complaints
FROM service_complaints
GROUP BY category
ORDER BY Total_Complaints DESC;

--  Total Operating Expenses by Expense Category

SELECT
    expense_category,
    SUM(amount) AS Total_Operating_Expenses
FROM operating_expenses
GROUP BY expense_category
ORDER BY Total_Operating_Expenses DESC;

--  Average Satisfaction by Category

SELECT
    category,
    AVG(satisfaction_score) AS Average_Satisfaction
FROM service_complaints
WHERE satisfaction_score IS NOT NULL
GROUP BY category
ORDER BY Average_Satisfaction DESC;

--  Total Operating Expenses by Month

SELECT
    MONTH(expense_date) AS Month_Number,
    MONTHNAME(expense_date) AS Month_Name,
    SUM(amount) AS Total_Operating_Expenses
FROM operating_expenses
GROUP BY
    MONTH(expense_date),
    MONTHNAME(expense_date)
ORDER BY Month_Number;