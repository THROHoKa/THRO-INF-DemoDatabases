-- BikeStore | ABC Analysis
-- Include all orders. Line sales = quantity * unit price * (1 - discount).
-- Rank customers by sales. Customers with equal sales share the same cumulative total.
-- A ends at 80%, B at 95%. A group crossing a limit belongs to the next class.
-- With positive total sales, customers with zero sales are C.
-- Classification is NULL for an unknown customer or when total sales are zero.

USE [BikeStore];
GO

CREATE OR ALTER FUNCTION dbo.getCustomerSales(@customer_id int)
RETURNS decimal(19,4) AS
BEGIN
  RETURN (SELECT COALESCE(SUM(i.quantity * i.list_price * (1 - i.discount)), 0)
          FROM dbo.orders AS o
          JOIN dbo.order_items AS i ON i.order_id = o.order_id
          WHERE o.customer_id = @customer_id);
END;
GO

CREATE OR ALTER FUNCTION dbo.getABCLevel(@level char(1))
RETURNS decimal(19,6) AS
BEGIN
  DECLARE @fraction decimal(3,2) = CASE @level
    WHEN 'A' THEN 0.80 WHEN 'B' THEN 0.95 WHEN 'C' THEN 1.00 END;
  RETURN (SELECT @fraction * CAST(COALESCE(
            SUM(i.quantity * i.list_price * (1 - i.discount)), 0) AS decimal(19,4))
          FROM dbo.orders AS o
          JOIN dbo.order_items AS i ON i.order_id = o.order_id
          WHERE o.customer_id IS NOT NULL);
END;
GO

CREATE OR ALTER FUNCTION dbo.getCumulativeSales(@customer_id int)
RETURNS decimal(19,4) AS
BEGIN
  DECLARE @minimum decimal(19,4) = dbo.getCustomerSales(@customer_id);
  RETURN (SELECT COALESCE(SUM(sales.revenue), 0)
          FROM (
            SELECT o.customer_id,
                   SUM(i.quantity * i.list_price * (1 - i.discount)) AS revenue
            FROM dbo.orders AS o
            JOIN dbo.order_items AS i ON i.order_id = o.order_id
            WHERE o.customer_id IS NOT NULL
            GROUP BY o.customer_id
          ) AS sales
          WHERE sales.revenue >= @minimum);
END;
GO

CREATE OR ALTER FUNCTION dbo.getCustomerClassification(@customer_id int)
RETURNS char(1) AS
BEGIN
  IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_id = @customer_id)
    RETURN NULL;

  IF dbo.getABCLevel('C') = 0
    RETURN NULL;

  DECLARE @sum decimal(19,4) = dbo.getCumulativeSales(@customer_id);
  RETURN CASE WHEN @sum <= dbo.getABCLevel('A') THEN 'A'
              WHEN @sum <= dbo.getABCLevel('B') THEN 'B'
              ELSE 'C' END;
END;
GO

-- Slide demo: calculate model age from the BikeStore catalog.
CREATE OR ALTER FUNCTION dbo.getAge(@product_id int)
RETURNS int
AS
BEGIN
  DECLARE @age int;
  SELECT @age = YEAR(CURRENT_TIMESTAMP) - model_year
  FROM dbo.products
  WHERE product_id = @product_id;
  RETURN @age;
END;
GO

-- Slide demos: insert, update, and delete rows in a separate two-product catalog.
-- The procedure rolls back each demonstration, including changes to trigger state.
IF OBJECT_ID(N'dbo.trigger_products', N'U') IS NULL
BEGIN
  CREATE TABLE dbo.trigger_products (
    product_id int PRIMARY KEY,
    product_name varchar(40) NOT NULL,
    list_price decimal(10,2) NOT NULL
  );
  INSERT dbo.trigger_products VALUES (101, 'Trail Bike', 600), (102, 'City Bike', 450);
END;

IF OBJECT_ID(N'dbo.product_audit', N'U') IS NULL
  CREATE TABLE dbo.product_audit (product_id int NOT NULL);

IF OBJECT_ID(N'dbo.transition_rows', N'U') IS NULL
  CREATE TABLE dbo.transition_rows (
    row_version varchar(8) NOT NULL,
    product_id int NOT NULL,
    product_name varchar(40) NOT NULL,
    list_price decimal(10,2) NOT NULL
  );
GO


CREATE OR ALTER TRIGGER dbo.audit_new_product ON dbo.trigger_products
AFTER INSERT AS
  INSERT dbo.product_audit SELECT product_id FROM inserted;
GO

CREATE OR ALTER TRIGGER dbo.capture_product_versions ON dbo.trigger_products
AFTER INSERT, UPDATE, DELETE AS
BEGIN
  INSERT dbo.transition_rows
    SELECT 'inserted', product_id, product_name, list_price FROM inserted
    UNION ALL
    SELECT 'deleted', product_id, product_name, list_price FROM deleted;
END;
GO

CREATE OR ALTER PROCEDURE dbo.runTriggerDemo
  @operation varchar(8),
  @audit_enabled bit
WITH EXECUTE AS OWNER
AS
BEGIN
  SET NOCOUNT ON;
  SET XACT_ABORT ON;

  IF @operation IS NULL OR @operation NOT IN ('audit', 'insert', 'delete', 'update')
    THROW 50010, 'Unknown trigger demo operation.', 1;

  BEGIN TRY
    BEGIN TRANSACTION;

    -- Serialize fixed demos before toggling the shared schema object.
    DECLARE @lock_status int;
    EXEC @lock_status = sys.sp_getapplock
      @Resource = 'BikeStore.TriggerDemo',
      @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 1500;
    IF @lock_status < 0
      THROW 50011, 'Another trigger demonstration is running.', 1;

    IF @operation = 'audit' AND @audit_enabled = 0
      DISABLE TRIGGER dbo.audit_new_product ON dbo.trigger_products;
    ELSE
      ENABLE TRIGGER dbo.audit_new_product ON dbo.trigger_products;

    IF @operation IN ('audit', 'insert')
      INSERT dbo.trigger_products VALUES (103, 'Cargo Bike', 900);
    ELSE IF @operation = 'delete'
      DELETE dbo.trigger_products WHERE product_id = 102;
    ELSE
      UPDATE dbo.trigger_products SET list_price = 650 WHERE product_id = 101;

    SELECT product_id, product_name, list_price FROM dbo.trigger_products ORDER BY product_id;
    SELECT product_id FROM dbo.product_audit ORDER BY product_id;
    SELECT product_id, product_name, list_price FROM dbo.transition_rows
      WHERE row_version = 'inserted' ORDER BY product_id;
    SELECT product_id, product_name, list_price FROM dbo.transition_rows
      WHERE row_version = 'deleted' ORDER BY product_id;

    -- Roll back the data, the audit and row captures, and the trigger mode together.
    ROLLBACK TRANSACTION;
  END TRY
  BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
  END CATCH;
END;
GO

-- Worked example: customers in classes A, B and C, including an equal-sales pair.
SELECT customer_id,
       dbo.getCustomerSales(customer_id) AS sales,
       dbo.getCumulativeSales(customer_id) AS cumulative_sales,
       dbo.getCustomerClassification(customer_id) AS abc_class
FROM dbo.customers
WHERE customer_id IN (338, 1067, 1016, 398, 406)
ORDER BY sales DESC, customer_id;
-- Expected result with the demo data
-- customer_id | sales | cumulative_sales | abc_class
-- 338 | 4132.9920 | 3086991.7609 | A
-- 1067 | 4130.3445 | 3091122.1054 | B
-- 1016 | 1797.9750 | 3667209.4416 | C
-- 398 | 1139.9810 | 3782213.8486 | C
-- 406 | 1139.9810 | 3782213.8486 | C

-- Full customer report. RANGE includes everyone with the same sales at once.
WITH CustomerSales AS (
    SELECT c.customer_id,
           CAST(COALESCE(SUM(i.quantity * i.list_price * (1 - i.discount)), 0) AS decimal(19,4)) AS sales
    FROM dbo.customers AS c
    LEFT JOIN dbo.orders AS o ON o.customer_id = c.customer_id
    LEFT JOIN dbo.order_items AS i ON i.order_id = o.order_id
    GROUP BY c.customer_id
),
SalesTotals AS (
    SELECT customer_id, sales,
           SUM(sales) OVER (ORDER BY sales DESC RANGE UNBOUNDED PRECEDING) AS cumulative_sales,
           SUM(sales) OVER () AS total_sales
    FROM CustomerSales
)
SELECT customer_id, sales, cumulative_sales,
       CAST(100.0 * CAST(cumulative_sales AS decimal(19,4))
           / NULLIF(CAST(total_sales AS decimal(19,4)), 0) AS decimal(7,2)) AS cumulative_percent,
       CASE WHEN total_sales = 0 THEN NULL
            WHEN cumulative_sales <= CAST(total_sales AS decimal(19,4)) * 0.80 THEN 'A'
            WHEN cumulative_sales <= CAST(total_sales AS decimal(19,4)) * 0.95 THEN 'B'
            ELSE 'C' END AS abc_class
FROM SalesTotals
ORDER BY sales DESC, customer_id;
-- Expected class counts: A = 330, B = 198, C = 199.
-- Expected total sales: 3859409.7966.
