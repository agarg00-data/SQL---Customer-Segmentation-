USE CustomerSegmentation
SELECT * FROM dbo.[Copy of Online Retail]
/* Q1: What is the total revenue contributed by each customer?*/
SELECT CustomerID, 
       SUM(Quantity * UnitPrice) AS TotalRevenue
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID;
/*Q2: How many invoices has each customer made?*/
SELECT CustomerID,COUNT(DISTINCT InvoiceNo) AS Number_of_invoices
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID;
/*Q3: When was the most recent purchase date per customer?*/
SELECT CustomerID, 
       MAX(InvoiceDate) AS LastPurchaseDate
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID;
/*WHAT IS THE avergare basket size per customer */
SELECT CustomerID, 
       AVG(Quantity) AS AvgBasketSize
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID;
/*Q5: What are the top 10 selling products?*/

SELECT TOP 10 Description, 
       SUM(Quantity) AS TotalSold
FROM dbo.[Copy of Online Retail]
GROUP BY Description
ORDER BY TotalSold DESC;
/*Q6 which country generate the maximum revenue*/
SELECT Country, 
       SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.[Copy of Online Retail]
GROUP BY Country
ORDER BY Revenue DESC;
/*Q7 How does revenue vary by hour or day?*/
SELECT FORMAT(InvoiceDate, 'yyyy-MM-dd') AS Date,
       SUM(Quantity * UnitPrice) AS DailyRevenue
FROM dbo.[Copy of Online Retail]
GROUP BY FORMAT(InvoiceDate, 'yyyy-MM-dd')
ORDER BY Date;
/*Q8 Who are the top customers by total spend?*/
SELECT CustomerID, 
       ROUND(SUM(Quantity * UnitPrice), 2) AS TotalSpend
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID
ORDER BY TotalSpend DESC;
/*What are the most frequently purchased products?*/
SELECT Description, 
       SUM(Quantity) AS TotalQuantitySold
FROM dbo.[Copy of Online Retail]
GROUP BY Description
ORDER BY TotalQuantitySold DESC;
/*  What is the monthly revenue trend?*/
SELECT FORMAT(InvoiceDate, 'yyyy-MM') AS Month,
       ROUND(SUM(Quantity * UnitPrice), 2) AS MonthlyRevenue
FROM dbo.[Copy of Online Retail]
GROUP BY FORMAT(InvoiceDate, 'yyyy-MM')
ORDER BY Month;
/*4. Which countries generate the most revenue?*/
SELECT Country, 
       ROUND(SUM(Quantity * UnitPrice), 2) AS Revenue
FROM dbo.[Copy of Online Retail]
GROUP BY Country
ORDER BY Revenue DESC;
/*. What time of day do most purchases occur?*/
SELECT DATEPART(HOUR, InvoiceDate) AS HourOfDay,
       COUNT(*) AS TotalTransactions
FROM dbo.[Copy of Online Retail]
GROUP BY DATEPART(HOUR, InvoiceDate)
ORDER BY HourOfDay;
/*What are the top 5 best-selling product categories for a specific customer?*/
SELECT TOP 5 Description, SUM(Quantity) AS TotalQty
FROM dbo.[Copy of Online Retail]
WHERE CustomerID = 17850
GROUP BY Description
ORDER BY TotalQty DESC;
/*Segment customers by total purchase amount (RFM-style — monetary dimension)*/
SELECT CustomerID,
       ROUND(SUM(Quantity * UnitPrice), 2) AS TotalSpend
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID
ORDER BY TotalSpend DESC;
/*How many invoices per customer?*/
SELECT CustomerID,
       COUNT(DISTINCT InvoiceNo) AS TotalInvoices
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID
ORDER BY TotalInvoices DESC;
/*How many unique products has each customer bought?*/
SELECT CustomerID,
       COUNT(DISTINCT StockCode) AS UniqueProductsBought
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID
ORDER BY UniqueProductsBought DESC;
/*10. Are there customers with unusually low or high unit prices (possible outliers)?*/
SELECT CustomerID, 
       MIN(UnitPrice) AS MinPrice,
       MAX(UnitPrice) AS MaxPrice,
       AVG(UnitPrice) AS AvgPrice
FROM dbo.[Copy of Online Retail]
GROUP BY CustomerID
ORDER BY MaxPrice DESC;
/*Goal: Segment customers into categories based on their last purchase date, number of purchases, and total spend.*/
WITH RFM AS (
  SELECT 
    CustomerID,
    MAX(InvoiceDate) AS LastPurchaseDate,
    COUNT(DISTINCT InvoiceNo) AS Frequency,
    ROUND(SUM(Quantity * UnitPrice), 2) AS MonetaryValue
  FROM dbo.[Copy of Online Retail]
  WHERE CustomerID IS NOT NULL
  GROUP BY CustomerID
),
RecencyCalc AS (
  SELECT 
    DATEDIFF(DAY, MAX(InvoiceDate), '2011-01-01') AS Recency -- Reference date
  FROM dbo.[Copy of Online Retail]
  WHERE CustomerID IS NOT NULL
  GROUP BY CustomerID
)
SELECT 
  R.CustomerID,
  DATEDIFF(DAY, R.LastPurchaseDate, '2011-01-01') AS Recency,
  R.Frequency,
  R.MonetaryValue
FROM RFM R
ORDER BY R.MonetaryValue DESC;
/*Goal: Estimate CLV using average purchase value × frequency.*/
WITH CLV AS (
  SELECT 
    CustomerID,
    COUNT(DISTINCT InvoiceNo) AS TotalPurchases,
    ROUND(SUM(Quantity * UnitPrice), 2) AS TotalSpend
  FROM dbo.[Copy of Online Retail]
  WHERE CustomerID IS NOT NULL
  GROUP BY CustomerID
)
SELECT 
  CustomerID,
  TotalSpend,
  TotalPurchases,
  ROUND(TotalSpend / NULLIF(TotalPurchases, 0), 2) AS AvgOrderValue,
  ROUND((TotalSpend / NULLIF(TotalPurchases, 0)) * TotalPurchases, 2) AS EstimatedCLV
FROM CLV
ORDER BY EstimatedCLV DESC;
/*Goal: Identify which products are frequently bought together (market basket analysis).*/
SELECT 
  A.InvoiceNo,
  A.Description AS ProductA,
  B.Description AS ProductB
FROM dbo.[Copy of Online Retail] A
JOIN dbo.[Copy of Online Retail] B
  ON A.InvoiceNo = B.InvoiceNo
 AND A.StockCode <> B.StockCode
WHERE A.Description < B.Description  -- remove duplicates
ORDER BY A.InvoiceNo;
/*Goal: Identify top contributing customers based on cumulative revenue.*/
WITH CustomerRevenue AS (
  SELECT 
    CustomerID,
    ROUND(SUM(Quantity * UnitPrice), 2) AS Revenue
  FROM dbo.[Copy of Online Retail]
  WHERE CustomerID IS NOT NULL
  GROUP BY CustomerID
),
RevenueRanked AS (
  SELECT *, 
         PERCENT_RANK() OVER (ORDER BY Revenue DESC) AS RevenuePercentile
  FROM CustomerRevenue
)
SELECT * 
FROM RevenueRanked
WHERE RevenuePercentile <= 0.10
ORDER BY Revenue DESC;
/* 5. Time Between Purchases (Customer Retention Analysis)
Goal: Understand how often each customer returns.*/

WITH PurchaseDates AS (
  SELECT CustomerID, InvoiceDate,
         ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY InvoiceDate) AS rn
  FROM dbo.[Copy of Online Retail]
  WHERE CustomerID IS NOT NULL
),
Lagged AS (
  SELECT p1.CustomerID, 
         p1.InvoiceDate AS CurrentPurchase,
         p2.InvoiceDate AS PreviousPurchase,
         DATEDIFF(DAY, p2.InvoiceDate, p1.InvoiceDate) AS DaysBetween
  FROM PurchaseDates p1
  LEFT JOIN PurchaseDates p2
    ON p1.CustomerID = p2.CustomerID AND p1.rn = p2.rn + 1
)
SELECT CustomerID, 
       AVG(DaysBetween) AS AvgDaysBetweenPurchases
FROM Lagged
WHERE DaysBetween IS NOT NULL
GROUP BY CustomerID
ORDER BY AvgDaysBetweenPurchases;

