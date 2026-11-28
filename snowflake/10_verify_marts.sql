-- Marts checks.

-- dim_customers
SELECT COUNT(*) AS people, COUNT(DISTINCT customer_unique_id) AS distinct_people, SUM(order_count) AS total_orders,
       SUM(order_count - 1) AS extra_orders, COUNT_IF(is_repeat_customer) AS repeat_customers
FROM olist.marts.dim_customers;

-- dim_zip_codes / dim_sellers / dim_products
SELECT 'zip rows' AS check_name, COUNT(*) AS value FROM olist.marts.dim_zip_codes
UNION ALL SELECT 'zip distinct', COUNT(DISTINCT zip_code_prefix) FROM olist.marts.dim_zip_codes
UNION ALL SELECT 'zip source_rows sum', SUM(source_rows) FROM olist.marts.dim_zip_codes
UNION ALL SELECT 'sellers rows', COUNT(*) FROM olist.marts.dim_sellers
UNION ALL SELECT 'sellers without coordinates', COUNT_IF(latitude IS NULL) FROM olist.marts.dim_sellers
UNION ALL SELECT 'products rows', COUNT(*) FROM olist.marts.dim_products
UNION ALL SELECT 'products without category', COUNT_IF(NOT has_category) FROM olist.marts.dim_products
UNION ALL SELECT 'products unknown', COUNT_IF(category_name = 'unknown') FROM olist.marts.dim_products;

-- Every product with a category has an English name in the official table or seed
SELECT COUNT(*) AS products_without_any_translation
FROM olist.staging.stg_products AS p
LEFT JOIN olist.staging.stg_category_translation AS t ON t.category_name_pt = p.category_name_pt
LEFT JOIN olist.staging.category_translation_extra AS x ON x.category_name_pt = p.category_name_pt
WHERE p.category_name_pt IS NOT NULL AND t.category_name_en IS NULL AND x.category_name_en IS NULL;

-- dim_date
SELECT COUNT(*) AS days, COUNT(DISTINCT date_day) AS distinct_days, MIN(date_day) AS first_day, MAX(date_day) AS last_day,
       DATEDIFF(day, MIN(date_day), MAX(date_day)) + 1 AS expected_days
FROM olist.marts.dim_date;

-- fct_order_items
SELECT COUNT(*) AS rows_, SUM(price) AS price_sum, SUM(freight_value) AS freight_sum, COUNT_IF(purchase_date IS NULL) AS items_without_purchase_date
FROM olist.marts.fct_order_items;

-- fct_orders
SELECT 'rows' AS check_name, COUNT(*) AS value FROM olist.marts.fct_orders
UNION ALL SELECT 'distinct orders', COUNT(DISTINCT order_id) FROM olist.marts.fct_orders
UNION ALL SELECT 'items total', SUM(items_total) FROM olist.marts.fct_orders
UNION ALL SELECT 'freight total', SUM(freight_total) FROM olist.marts.fct_orders
UNION ALL SELECT 'payment total', SUM(payment_total) FROM olist.marts.fct_orders
UNION ALL SELECT 'item count', SUM(item_count) FROM olist.marts.fct_orders
UNION ALL SELECT 'orders with a review', COUNT(review_score) FROM olist.marts.fct_orders
UNION ALL SELECT 'orders without person', COUNT_IF(customer_unique_id IS NULL) FROM olist.marts.fct_orders;

-- mart_daily_revenue
SELECT 'orders' AS check_name, (SELECT SUM(orders) FROM olist.marts.mart_daily_revenue) AS mart_value, (SELECT COUNT(*) FROM olist.staging.stg_orders) AS expected_value
UNION ALL SELECT 'delivered', (SELECT SUM(delivered_orders) FROM olist.marts.mart_daily_revenue), (SELECT COUNT(*) FROM olist.staging.stg_orders WHERE order_status = 'delivered')
UNION ALL SELECT 'canceled', (SELECT SUM(canceled_orders) FROM olist.marts.mart_daily_revenue), (SELECT COUNT(*) FROM olist.staging.stg_orders WHERE order_status = 'canceled')
UNION ALL SELECT 'unavailable', (SELECT SUM(unavailable_orders) FROM olist.marts.mart_daily_revenue), (SELECT COUNT(*) FROM olist.staging.stg_orders WHERE order_status = 'unavailable')
UNION ALL SELECT 'items revenue', (SELECT SUM(items_revenue) FROM olist.marts.mart_daily_revenue), (SELECT SUM(i.price) FROM olist.staging.stg_order_items AS i INNER JOIN olist.staging.stg_orders AS o ON o.order_id = i.order_id WHERE o.order_status NOT IN ('canceled', 'unavailable'))
UNION ALL SELECT 'freight revenue', (SELECT SUM(freight_revenue) FROM olist.marts.mart_daily_revenue), (SELECT SUM(i.freight_value) FROM olist.staging.stg_order_items AS i INNER JOIN olist.staging.stg_orders AS o ON o.order_id = i.order_id WHERE o.order_status NOT IN ('canceled', 'unavailable'));

-- mart_seller_performance
SELECT 'sellers with sales' AS check_name, (SELECT COUNT(*) FROM olist.marts.mart_seller_performance) AS mart_value, (SELECT COUNT(DISTINCT i.seller_id) FROM olist.staging.stg_order_items AS i INNER JOIN olist.staging.stg_orders AS o ON o.order_id = i.order_id WHERE o.order_status NOT IN ('canceled', 'unavailable')) AS expected_value
UNION ALL SELECT 'items revenue', (SELECT SUM(items_revenue) FROM olist.marts.mart_seller_performance), 13494400.74
UNION ALL SELECT 'freight revenue', (SELECT SUM(freight_revenue) FROM olist.marts.mart_seller_performance), 2241126.29
UNION ALL SELECT 'items sold', (SELECT SUM(items_sold) FROM olist.marts.mart_seller_performance), (SELECT COUNT(*) FROM olist.staging.stg_order_items AS i INNER JOIN olist.staging.stg_orders AS o ON o.order_id = i.order_id WHERE o.order_status NOT IN ('canceled', 'unavailable'));

-- mart_delivery_performance
SELECT 'delivered orders' AS check_name, (SELECT SUM(delivered_orders) FROM olist.marts.mart_delivery_performance) AS mart_value, (SELECT COUNT(*) FROM olist.staging.stg_orders WHERE order_status = 'delivered' AND delivered_to_customer_at IS NOT NULL) AS expected_value
UNION ALL SELECT 'late orders', (SELECT SUM(late_orders) FROM olist.marts.mart_delivery_performance), (SELECT COUNT(*) FROM olist.staging.stg_orders WHERE order_status = 'delivered' AND delivered_to_customer_at IS NOT NULL AND delivered_to_customer_at > estimated_delivery_at);
