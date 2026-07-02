CREATE DATABASE ZenithMarket;
USE ZenithMarket;
SHOW TABLES; 



SELECT COUNT(*) FROM orders_cleaned;

SELECT COUNT(*) FROM products_cleaned;

SELECT COUNT(*) FROM customers_cleaned;

SELECT COUNT(*) FROM returns_cleaned; 
















SELECT
    o.order_id,
    o.customer_id,
    c.customer_city,
    o.product_id,
    p.product_name,
    p.category,
    o.order_date,
    o.quantity,
    o.unit_price,
    o.total_amount,
    o.discount_pct,
    o.payment_method,
    o.delivery_days,
    r.return_id,
    r.return_date,
    r.return_reason,
    r.refund_amount
FROM orders_cleaned o
LEFT JOIN products_cleaned p
ON o.product_id = p.product_id

LEFT JOIN customers_cleaned c
ON o.customer_id = c.customer_id

LEFT JOIN returns_cleaned r
ON o.order_id = r.order_id;




CREATE VIEW Master_Transaction_View AS

SELECT
    o.order_id,
    o.customer_id,
    c.customer_city,
    o.product_id,
    p.product_name,
    p.category,
    o.order_date,
    o.quantity,
    o.unit_price,
    o.total_amount,
    o.discount_pct,
    o.payment_method,
    o.delivery_days,

    CASE
        WHEN r.order_id IS NULL THEN 'Successful Sale'
        ELSE 'Returned Sale'
    END AS transaction_status,

    r.return_date,
    r.return_reason,
    r.refund_amount

FROM orders_cleaned o

LEFT JOIN products_cleaned p
ON o.product_id = p.product_id

LEFT JOIN customers_cleaned c
ON o.customer_id = c.customer_id

LEFT JOIN returns_cleaned r
ON o.order_id = r.order_id;  



SELECT *
FROM Master_Transaction_View
LIMIT 10;



SELECT COUNT(*) AS Orders_Count
FROM orders_cleaned;



SELECT COUNT(*) AS Master_View_Count
FROM Master_Transaction_View;



SELECT
    transaction_status,
    COUNT(*) AS Total_Transactions
FROM Master_Transaction_View
GROUP BY transaction_status;







SELECT
    category,
    COUNT(order_id) AS Total_Orders,
    SUM(total_amount) AS Total_Revenue,
    SUM(CASE
            WHEN transaction_status = 'Returned Sale'
            THEN refund_amount
            ELSE 0
        END) AS Total_Refund,
    COUNT(CASE
              WHEN transaction_status = 'Returned Sale'
              THEN 1
         END) AS Return_Volume
FROM Master_Transaction_View
GROUP BY category
ORDER BY Total_Revenue DESC; 


SELECT
    category,

    COUNT(order_id) AS Total_Orders,

    SUM(total_amount) AS Total_Revenue,

    COUNT(CASE
            WHEN transaction_status='Returned Sale'
            THEN 1
          END) AS Return_Volume,

    ROUND(
        COUNT(CASE
                WHEN transaction_status='Returned Sale'
                THEN 1
              END)
        *100.0/
        COUNT(order_id),
        2
    ) AS Return_Rate_Percentage

FROM Master_Transaction_View

GROUP BY category

ORDER BY Return_Rate_Percentage DESC;



SELECT
    category,
    COUNT(order_id) AS Total_Orders,
    SUM(total_amount) AS Total_Revenue,
    COUNT(CASE
            WHEN transaction_status='Returned Sale'
            THEN 1
          END) AS Return_Volume
FROM Master_Transaction_View
GROUP BY category;


SELECT
    category,
    COUNT(order_id) AS Total_Orders,
    SUM(total_amount) AS Total_Revenue,
    SUM(CASE
            WHEN transaction_status='Returned Sale'
            THEN refund_amount
            ELSE 0
        END) AS Total_Refund,
    COUNT(CASE
            WHEN transaction_status='Returned Sale'
            THEN 1
        END) AS Return_Volume,
    ROUND(
        COUNT(CASE
                WHEN transaction_status='Returned Sale'
                THEN 1
              END) * 100.0 /
        COUNT(order_id),
        2
    ) AS Return_Rate
FROM Master_Transaction_View
GROUP BY category
ORDER BY Total_Revenue DESC;








SELECT
    customer_id,
    customer_city,
    COUNT(order_id) AS Total_Orders,

    COUNT(
        CASE
            WHEN transaction_status='Returned Sale'
            THEN 1
        END
    ) AS Returned_Orders,

    ROUND(
        COUNT(
            CASE
                WHEN transaction_status='Returned Sale'
                THEN 1
            END
        ) * 100.0 /
        COUNT(order_id),
        2
    ) AS Return_Frequency

FROM Master_Transaction_View

GROUP BY
    customer_id,
    customer_city

ORDER BY
    Return_Frequency DESC,
    Returned_Orders DESC; 
    
SELECT
    customer_id,
    customer_city,
    COUNT(order_id) AS Total_Orders,

    COUNT(
        CASE
            WHEN transaction_status='Returned Sale'
            THEN 1
        END
    ) AS Returned_Orders,

    ROUND(
        COUNT(
            CASE
                WHEN transaction_status='Returned Sale'
                THEN 1
            END
        ) * 100.0 /
        COUNT(order_id),
        2
    ) AS Return_Frequency,

    CASE
        WHEN ROUND(
            COUNT(
                CASE
                    WHEN transaction_status='Returned Sale'
                    THEN 1
                END
            ) *100.0/
            COUNT(order_id),2) >25

        THEN 'High Return'

        ELSE 'Normal'

    END AS Customer_Flag

FROM Master_Transaction_View

GROUP BY
    customer_id,
    customer_city

ORDER BY
    Return_Frequency DESC;  
    
    
SELECT
    customer_city,
    COUNT(*) AS High_Return_Customers

FROM (

SELECT
    customer_id,
    customer_city,

    ROUND(
        COUNT(
            CASE
                WHEN transaction_status='Returned Sale'
                THEN 1
            END
        ) *100.0/
        COUNT(order_id),2) AS Return_Frequency

FROM Master_Transaction_View

GROUP BY
    customer_id,
    customer_city

HAVING Return_Frequency >25

) AS HighRiskCustomers

GROUP BY customer_city

ORDER BY High_Return_Customers DESC;




SELECT
    DATE_FORMAT(o.order_date,'%Y-%m') AS Month,

    SUM(o.total_amount) AS Gross_Revenue,

    IFNULL(SUM(r.refund_amount),0) AS Refund_Amount,

    SUM(o.total_amount) - IFNULL(SUM(r.refund_amount),0) AS Net_Revenue

FROM orders_cleaned o

LEFT JOIN returns_cleaned r
ON o.order_id = r.order_id

GROUP BY DATE_FORMAT(o.order_date,'%Y-%m')

ORDER BY Month; 


WITH MonthlyRevenue AS
(
SELECT
    DATE_FORMAT(o.order_date,'%Y-%m') AS Month,

    SUM(o.total_amount) -
    IFNULL(SUM(r.refund_amount),0) AS Net_Revenue

FROM orders_cleaned o

LEFT JOIN returns_cleaned r
ON o.order_id=r.order_id

GROUP BY DATE_FORMAT(o.order_date,'%Y-%m')
)

SELECT
Month,
Net_Revenue,

LAG(Net_Revenue) OVER(ORDER BY Month) AS Previous_Month,

ROUND(
((Net_Revenue-
LAG(Net_Revenue) OVER(ORDER BY Month))
/
LAG(Net_Revenue) OVER(ORDER BY Month))*100
,2) AS MoM_Growth_Percentage

FROM MonthlyRevenue; 



SELECT
    ROUND(SUM(total_amount) / COUNT(order_id),2) AS Average_Order_Value
FROM orders_cleaned;





SELECT

p.category,

ROUND(SUM(o.total_amount),2) AS Revenue,

ROUND(
SUM(o.total_amount -
(o.unit_price*(1-o.discount_pct)))
,2) AS Estimated_Profit,

ROUND(
(
SUM(o.total_amount -
(o.unit_price*(1-o.discount_pct)))
/
SUM(o.total_amount)
)*100
,2) AS Profit_Margin_Percentage

FROM orders_cleaned o

JOIN products_cleaned p
ON o.product_id=p.product_id

GROUP BY p.category

ORDER BY Profit_Margin_Percentage DESC;






SELECT

o.order_id,
o.customer_id,
o.product_id,
p.product_name,
p.category,
o.order_date,
o.quantity,
o.unit_price,
o.total_amount,
o.discount_pct,
o.payment_method,
o.delivery_days,
c.customer_city,
c.signup_year,

CASE
WHEN r.order_id IS NULL THEN 0
ELSE 1
END AS Is_Returned,

IFNULL(r.return_reason,'No Return') AS Return_Reason,

IFNULL(r.refund_amount,0) AS Refund_Amount,

IFNULL(r.days_to_return,0) AS Days_To_Return,

p.color,
p.weight_kg

FROM orders_cleaned o

JOIN products_cleaned p
ON o.product_id=p.product_id

JOIN customers_cleaned c
ON o.customer_id=c.customer_id

LEFT JOIN returns_cleaned r
ON o.order_id=r.order_id; 



ALTER TABLE orders_cleaned
MODIFY order_id VARCHAR(20),
MODIFY customer_id VARCHAR(20),
MODIFY product_id VARCHAR(20),
MODIFY order_date DATE;


ALTER TABLE products_cleaned
MODIFY product_id VARCHAR(20),
MODIFY product_name VARCHAR(100),
MODIFY category VARCHAR(50),
MODIFY color VARCHAR(30);



ALTER TABLE customers_cleaned
MODIFY customer_id VARCHAR(20),
MODIFY customer_city VARCHAR(50);


ALTER TABLE returns_cleaned
MODIFY return_id VARCHAR(20),
MODIFY order_id VARCHAR(20),
MODIFY customer_id VARCHAR(20),
MODIFY product_id VARCHAR(20),
MODIFY category VARCHAR(50),
MODIFY return_date DATE,
MODIFY return_reason VARCHAR(100);

CREATE INDEX idx_order_id ON orders_cleaned(order_id);

CREATE INDEX idx_customer_id ON orders_cleaned(customer_id);

CREATE INDEX idx_product_id ON orders_cleaned(product_id);

CREATE INDEX idx_order_date ON orders_cleaned(order_date);

CREATE INDEX idx_return_order ON returns_cleaned(order_id);

CREATE INDEX idx_return_product ON returns_cleaned(product_id);

CREATE INDEX idx_product_category ON products_cleaned(category);

DESCRIBE orders_cleaned;


SELECT COUNT(*) AS Total_Orders
FROM orders_cleaned;

SELECT COUNT(*) AS Total_Returns
FROM returns_cleaned;

SELECT
ROUND(
COUNT(r.order_id) * 100.0 / COUNT(o.order_id),
2
) AS Return_Rate
FROM orders_cleaned o
LEFT JOIN returns_cleaned r
ON o.order_id = r.order_id;

SELECT ROUND(SUM(total_amount),2) FROM orders_cleaned; 
SELECT ROUND(SUM(refund_amount),2) FROM returns_cleaned;

