USE [AdvancedSqlSlides];
GO

DROP PROCEDURE IF EXISTS dbo.runTriggerDemo;
DROP FUNCTION IF EXISTS dbo.getCustomerClassification;
DROP FUNCTION IF EXISTS dbo.getCumulativeSales;
DROP FUNCTION IF EXISTS dbo.getABCLevel;
DROP FUNCTION IF EXISTS dbo.getCustomerSales;
DROP FUNCTION IF EXISTS dbo.getAge;
DROP TABLE IF EXISTS dbo.transition_rows, dbo.product_audit;
DROP TABLE IF EXISTS dbo.order_items;
DROP TABLE IF EXISTS dbo.orders;
DROP TABLE IF EXISTS dbo.trigger_products, dbo.products, dbo.customers;

CREATE TABLE dbo.products (
  product_id int PRIMARY KEY,
  product_name varchar(40) NOT NULL,
  model_year smallint NOT NULL,
  list_price decimal(10,2) NOT NULL
);
INSERT dbo.products VALUES
  (101, 'Trail Bike', 2021, 600), (102, 'City Bike', 2023, 450);

CREATE TABLE dbo.customers (customer_id int PRIMARY KEY);
CREATE TABLE dbo.orders (
  order_id int PRIMARY KEY,
  customer_id int NOT NULL REFERENCES dbo.customers(customer_id)
);
CREATE TABLE dbo.order_items (
  order_id int NOT NULL REFERENCES dbo.orders(order_id),
  product_id int NOT NULL REFERENCES dbo.products(product_id),
  quantity int NOT NULL,
  list_price decimal(10,2) NOT NULL,
  discount decimal(4,2) NOT NULL,
  PRIMARY KEY (order_id, product_id)
);
INSERT dbo.customers VALUES (1), (2), (3), (4), (5), (6);
INSERT dbo.orders SELECT customer_id, customer_id FROM dbo.customers;
INSERT dbo.order_items VALUES
  (1, 101, 1, 55, 0), (2, 101, 1, 20, 0), (3, 101, 1, 10, 0),
  (4, 102, 1, 5, 0), (5, 102, 1, 5, 0), (6, 102, 1, 5, 0);

CREATE TABLE dbo.trigger_products (
  product_id int PRIMARY KEY,
  product_name varchar(40) NOT NULL,
  list_price decimal(10,2) NOT NULL
);
INSERT dbo.trigger_products SELECT product_id, product_name, list_price FROM dbo.products;
CREATE TABLE dbo.product_audit (product_id int NOT NULL);
CREATE TABLE dbo.transition_rows (
  row_version varchar(8) NOT NULL,
  product_id int NOT NULL,
  product_name varchar(40) NOT NULL,
  list_price decimal(10,2) NOT NULL
);
GO

CREATE FUNCTION dbo.getAge(@product_id int)
RETURNS int AS
BEGIN
  RETURN (SELECT YEAR(CURRENT_TIMESTAMP) - model_year
          FROM dbo.products WHERE product_id = @product_id);
END;
GO

CREATE FUNCTION dbo.getCustomerSales(@customer_id int)
RETURNS decimal(19,4) AS
BEGIN
  RETURN (SELECT COALESCE(SUM(i.quantity * i.list_price * (1 - i.discount)), 0)
          FROM dbo.orders AS o
          JOIN dbo.order_items AS i ON i.order_id = o.order_id
          WHERE o.customer_id = @customer_id);
END;
GO

CREATE FUNCTION dbo.getABCLevel(@level char(1))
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

CREATE FUNCTION dbo.getCumulativeSales(@customer_id int)
RETURNS decimal(19,4) AS
BEGIN
  DECLARE @minimum decimal(19,4) = dbo.getCustomerSales(@customer_id);
  RETURN (SELECT SUM(sales.value)
          FROM dbo.customers AS c
          CROSS APPLY (VALUES (dbo.getCustomerSales(c.customer_id))) AS sales(value)
          WHERE sales.value >= @minimum);
END;
GO

CREATE FUNCTION dbo.getCustomerClassification(@customer_id int)
RETURNS char(1) AS
BEGIN
  IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_id = @customer_id)
    RETURN NULL;

  DECLARE @sum decimal(19,4) = dbo.getCumulativeSales(@customer_id);
  RETURN CASE WHEN @sum <= dbo.getABCLevel('A') THEN 'A'
              WHEN @sum <= dbo.getABCLevel('B') THEN 'B'
              ELSE 'C' END;
END;
GO

CREATE TRIGGER dbo.audit_new_product ON dbo.trigger_products
AFTER INSERT AS
  INSERT dbo.product_audit SELECT product_id FROM inserted;
GO

CREATE TRIGGER dbo.capture_product_versions ON dbo.trigger_products
AFTER INSERT, UPDATE, DELETE AS
BEGIN
  INSERT dbo.transition_rows
    SELECT 'inserted', product_id, product_name, list_price FROM inserted
    UNION ALL
    SELECT 'deleted', product_id, product_name, list_price FROM deleted;
END;
GO

CREATE PROCEDURE dbo.runTriggerDemo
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
      @Resource = 'AdvancedSqlSlides.TriggerDemo',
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
