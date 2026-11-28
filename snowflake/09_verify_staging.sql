-- Raw vs. staging checks.

-- stg_orders
SELECT 'row count' AS check_name, (SELECT COUNT(*) FROM olist.raw.orders) AS raw_value, (SELECT COUNT(*) FROM olist.staging.stg_orders) AS staging_value
UNION ALL SELECT 'purchased', (SELECT COUNT(order_purchase_timestamp) FROM olist.raw.orders), (SELECT COUNT(purchased_at) FROM olist.staging.stg_orders)
UNION ALL SELECT 'approved', (SELECT COUNT(order_approved_at) FROM olist.raw.orders), (SELECT COUNT(approved_at) FROM olist.staging.stg_orders)
UNION ALL SELECT 'delivered to carrier', (SELECT COUNT(order_delivered_carrier_date) FROM olist.raw.orders), (SELECT COUNT(delivered_to_carrier_at) FROM olist.staging.stg_orders)
UNION ALL SELECT 'delivered to customer', (SELECT COUNT(order_delivered_customer_date) FROM olist.raw.orders), (SELECT COUNT(delivered_to_customer_at) FROM olist.staging.stg_orders)
UNION ALL SELECT 'estimated delivery', (SELECT COUNT(order_estimated_delivery_date) FROM olist.raw.orders), (SELECT COUNT(estimated_delivery_at) FROM olist.staging.stg_orders);

-- stg_customers
SELECT 'customers' AS tbl, (SELECT COUNT(*) FROM olist.raw.customers) AS raw_rows, (SELECT COUNT(*) FROM olist.staging.stg_customers) AS staging_rows
UNION ALL SELECT 'sellers', (SELECT COUNT(*) FROM olist.raw.sellers), (SELECT COUNT(*) FROM olist.staging.stg_sellers);

-- stg_order_items
SELECT 'items rows' AS check_name, (SELECT COUNT(*) FROM olist.raw.order_items) AS raw_value, (SELECT COUNT(*) FROM olist.staging.stg_order_items) AS staging_value
UNION ALL SELECT 'items price count', (SELECT COUNT(price) FROM olist.raw.order_items), (SELECT COUNT(price) FROM olist.staging.stg_order_items)
UNION ALL SELECT 'items price sum', (SELECT ROUND(SUM(TRY_TO_DOUBLE(price)), 2) FROM olist.raw.order_items), (SELECT SUM(price) FROM olist.staging.stg_order_items)
UNION ALL SELECT 'items freight sum', (SELECT ROUND(SUM(TRY_TO_DOUBLE(freight_value)), 2) FROM olist.raw.order_items), (SELECT SUM(freight_value) FROM olist.staging.stg_order_items)
UNION ALL SELECT 'items shipping_limit count', (SELECT COUNT(shipping_limit_date) FROM olist.raw.order_items), (SELECT COUNT(shipping_limit_at) FROM olist.staging.stg_order_items)
UNION ALL SELECT 'items item_id count', (SELECT COUNT(order_item_id) FROM olist.raw.order_items), (SELECT COUNT(order_item_id) FROM olist.staging.stg_order_items)
UNION ALL SELECT 'payments rows', (SELECT COUNT(*) FROM olist.raw.order_payments), (SELECT COUNT(*) FROM olist.staging.stg_order_payments)
UNION ALL SELECT 'payments value count', (SELECT COUNT(payment_value) FROM olist.raw.order_payments), (SELECT COUNT(payment_value) FROM olist.staging.stg_order_payments)
UNION ALL SELECT 'payments value sum', (SELECT ROUND(SUM(TRY_TO_DOUBLE(payment_value)), 2) FROM olist.raw.order_payments), (SELECT SUM(payment_value) FROM olist.staging.stg_order_payments)
UNION ALL SELECT 'payments sequential count', (SELECT COUNT(payment_sequential) FROM olist.raw.order_payments), (SELECT COUNT(payment_sequential) FROM olist.staging.stg_order_payments)
UNION ALL SELECT 'payments installments count', (SELECT COUNT(payment_installments) FROM olist.raw.order_payments), (SELECT COUNT(payment_installments) FROM olist.staging.stg_order_payments);

-- stg_products
SELECT 'products rows' AS check_name, (SELECT COUNT(*) FROM olist.raw.products) AS raw_value, (SELECT COUNT(*) FROM olist.staging.stg_products) AS staging_value
UNION ALL SELECT 'category count', (SELECT COUNT(product_category_name) FROM olist.raw.products), (SELECT COUNT(category_name_pt) FROM olist.staging.stg_products)
UNION ALL SELECT 'name_length count', (SELECT COUNT(product_name_lenght) FROM olist.raw.products), (SELECT COUNT(name_length) FROM olist.staging.stg_products)
UNION ALL SELECT 'description_length count', (SELECT COUNT(product_description_lenght) FROM olist.raw.products), (SELECT COUNT(description_length) FROM olist.staging.stg_products)
UNION ALL SELECT 'photos_qty count', (SELECT COUNT(product_photos_qty) FROM olist.raw.products), (SELECT COUNT(photos_qty) FROM olist.staging.stg_products)
UNION ALL SELECT 'weight_g count', (SELECT COUNT(product_weight_g) FROM olist.raw.products), (SELECT COUNT(weight_g) FROM olist.staging.stg_products)
UNION ALL SELECT 'length_cm count', (SELECT COUNT(product_length_cm) FROM olist.raw.products), (SELECT COUNT(length_cm) FROM olist.staging.stg_products)
UNION ALL SELECT 'height_cm count', (SELECT COUNT(product_height_cm) FROM olist.raw.products), (SELECT COUNT(height_cm) FROM olist.staging.stg_products)
UNION ALL SELECT 'width_cm count', (SELECT COUNT(product_width_cm) FROM olist.raw.products), (SELECT COUNT(width_cm) FROM olist.staging.stg_products)
UNION ALL SELECT 'translation rows', (SELECT COUNT(*) FROM olist.raw.category_translation), (SELECT COUNT(*) FROM olist.staging.stg_category_translation);

-- stg_order_reviews
SELECT 'rows' AS check_name, (SELECT COUNT(*) FROM olist.raw.order_reviews) AS raw_value, (SELECT COUNT(*) FROM olist.staging.stg_order_reviews) AS staging_value
UNION ALL SELECT 'review_score count', (SELECT COUNT(review_score) FROM olist.raw.order_reviews), (SELECT COUNT(review_score) FROM olist.staging.stg_order_reviews)
UNION ALL SELECT 'created count', (SELECT COUNT(review_creation_date) FROM olist.raw.order_reviews), (SELECT COUNT(review_created_at) FROM olist.staging.stg_order_reviews)
UNION ALL SELECT 'answered count', (SELECT COUNT(review_answer_timestamp) FROM olist.raw.order_reviews), (SELECT COUNT(review_answered_at) FROM olist.staging.stg_order_reviews)
UNION ALL SELECT 'title count', (SELECT COUNT(review_comment_title) FROM olist.raw.order_reviews), (SELECT COUNT(comment_title) FROM olist.staging.stg_order_reviews)
UNION ALL SELECT 'message count', (SELECT COUNT(review_comment_message) FROM olist.raw.order_reviews), (SELECT COUNT(comment_message) FROM olist.staging.stg_order_reviews);

-- stg_geolocation
SELECT 'rows' AS check_name, (SELECT COUNT(*) FROM olist.raw.geolocation) AS raw_value, (SELECT COUNT(*) FROM olist.staging.stg_geolocation) AS staging_value
UNION ALL SELECT 'lat count', (SELECT COUNT(geolocation_lat) FROM olist.raw.geolocation), (SELECT COUNT(latitude) FROM olist.staging.stg_geolocation)
UNION ALL SELECT 'lng count', (SELECT COUNT(geolocation_lng) FROM olist.raw.geolocation), (SELECT COUNT(longitude) FROM olist.staging.stg_geolocation)
UNION ALL SELECT 'lat sum', (SELECT ROUND(SUM(TRY_TO_DOUBLE(geolocation_lat)), 3) FROM olist.raw.geolocation), (SELECT ROUND(SUM(latitude), 3) FROM olist.staging.stg_geolocation)
UNION ALL SELECT 'lng sum', (SELECT ROUND(SUM(TRY_TO_DOUBLE(geolocation_lng)), 3) FROM olist.raw.geolocation), (SELECT ROUND(SUM(longitude), 3) FROM olist.staging.stg_geolocation)
UNION ALL SELECT 'distinct zip prefixes', (SELECT COUNT(DISTINCT geolocation_zip_code_prefix) FROM olist.raw.geolocation), (SELECT COUNT(DISTINCT zip_code_prefix) FROM olist.staging.stg_geolocation);
