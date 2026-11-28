-- fct_order_items: one row per item within an order (the finest grain).
-- Keys point to the dimensions: product_id, seller_id, and the order's purchase date.
-- No aggregation happens here, so row count equals stg_order_items.

select
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    o.purchased_at::date as purchase_date,
    i.shipping_limit_at,
    i.price,
    i.freight_value,
    (i.price + i.freight_value) as item_total
from {{ ref('stg_order_items') }} as i
left join {{ ref('stg_orders') }} as o
    on o.order_id = i.order_id