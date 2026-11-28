-- Row counts of the raw tables. To compare with the counts from the profiling script

SELECT 'category_translation' AS table_name, COUNT(*) AS row_count FROM olist.raw.category_translation
UNION ALL SELECT 'sellers', COUNT(*) FROM olist.raw.sellers
UNION ALL SELECT 'products', COUNT(*) FROM olist.raw.products
UNION ALL SELECT 'customers', COUNT(*) FROM olist.raw.customers
UNION ALL SELECT 'orders', COUNT(*) FROM olist.raw.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM olist.raw.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM olist.raw.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM olist.raw.order_reviews
UNION ALL SELECT 'geolocation', COUNT(*) FROM olist.raw.geolocation;