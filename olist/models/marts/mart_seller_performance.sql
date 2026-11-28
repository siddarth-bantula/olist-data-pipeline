-- mart_seller_performance: one row per seller.
-- Built from fct_order_items (the seller is on every item row), joined to fct_orders for
-- review score and lateness. An order with items from several sellers counts toward each of them
-- (a simplification).
-- Canceled and unavailable orders are excluded, consistent with the revenue definition.

with seller_items as (
    select
        i.seller_id,
        i.order_id,
        i.price,
        i.freight_value,
        o.order_status,
        o.review_score,
        o.is_late
    from {{ ref('fct_order_items') }} as i
    inner join {{ ref('fct_orders') }} as o
        on o.order_id = i.order_id
    where o.order_status not in ('canceled', 'unavailable')
),

per_seller as (
    select
        seller_id,
        count(distinct order_id)                                     as orders,
        count(*)                                                     as items_sold,
        sum(price)                                                   as items_revenue,
        sum(freight_value)                                           as freight_revenue,
        count(distinct case when order_status = 'delivered' then order_id end) as delivered_orders,
        count(distinct case when is_late then order_id end)          as late_orders,
        avg(review_score)                                            as avg_review_score
    from seller_items
    group by seller_id
)

select
    s.seller_id,
    s.city,
    s.state,
    p.orders,
    p.items_sold,
    p.items_revenue,
    p.freight_revenue,
    p.delivered_orders,
    p.late_orders,
    p.late_orders / nullif(p.delivered_orders, 0) as late_share,
    p.avg_review_score
from per_seller as p
inner join {{ ref('dim_sellers') }} as s
    on s.seller_id = p.seller_id