IF OBJECT_ID('OrderDetails', 'U') IS NOT NULL DROP TABLE OrderDetails;
IF OBJECT_ID('Orders', 'U') IS NOT NULL DROP TABLE Orders;
IF OBJECT_ID('Products', 'U') IS NOT NULL DROP TABLE Products;

-- 1. Create Products table
CREATE TABLE Products (
    ProductID INT PRIMARY KEY IDENTITY(1,1),
    ProductName NVARCHAR(100),
    StockQuantity INT
);

-- 2. Create Orders table
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT,
    OrderDate DATETIME
);

-- 3. Create OrderDetails table
CREATE TABLE OrderDetails (
    OrderDetailID INT PRIMARY KEY IDENTITY(1,1),
    OrderID INT,
    ProductID INT,
    Quantity INT
);

-- 4. Insert sample data
INSERT INTO Products (ProductName, StockQuantity)
VALUES 
('Laptop', 10),
('Mouse', 50),
('Keyboard', 30);

-- 5. Drop procedure if exists
IF OBJECT_ID('CreateOrderWithStockCheck', 'P') IS NOT NULL
    DROP PROCEDURE CreateOrderWithStockCheck;
GO

-- 6. Create the stored procedure
CREATE PROCEDURE CreateOrderWithStockCheck
    @ProductID INT,
    @Quantity INT,
    @CustomerID INT,
    @OrderDate DATETIME
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Stock INT;
    DECLARE @OrderID INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Check stock
        SELECT @Stock = StockQuantity
        FROM Products
        WHERE ProductID = @ProductID;

        IF @Stock < @Quantity
        BEGIN
            -- Not enough stock, rollback
            RAISERROR('Insufficient stock available.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Deduct stock
        UPDATE Products
        SET StockQuantity = StockQuantity - @Quantity
        WHERE ProductID = @ProductID;

        -- Create order
        INSERT INTO Orders (CustomerID, OrderDate)
        VALUES (@CustomerID, @OrderDate);

        SET @OrderID = SCOPE_IDENTITY();

        -- Add order details
        INSERT INTO OrderDetails (OrderID, ProductID, Quantity)
        VALUES (@OrderID, @ProductID, @Quantity);

        -- Commit
        COMMIT TRANSACTION;

        PRINT 'Order placed successfully.';
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;

        DECLARE @ErrMsg NVARCHAR(4000), @ErrSeverity INT;
        SELECT @ErrMsg = ERROR_MESSAGE(), @ErrSeverity = ERROR_SEVERITY();
        RAISERROR(@ErrMsg, @ErrSeverity, 1);
    END CATCH
END;
GO

-- 7. Sample execution: placing an order
EXEC CreateOrderWithStockCheck 
    @ProductID = 1,
    @Quantity = 5,
    @CustomerID = 1001,
    @OrderDate = GETDATE();
GO

-- 8. Verify output
SELECT * FROM Products;
SELECT * FROM Orders;
SELECT * FROM OrderDetails;
