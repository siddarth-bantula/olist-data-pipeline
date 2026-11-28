-- fct_orders: one row per order.
-- Items, payments and reviews are each aggregated to ONE row per order BEFORE joining,
-- otherwise an order with 3 items and 2 payments would fan out into 6 rows and every sum would be wrong.
-- Review rule (agreed): when an order has several reviews, keep the latest one.

with items as (
    select
        order_id,
        count(*)                      as item_count,
        sum(price)                    as items_total,
        sum(freight_value)            as freight_total,
        count(distinct seller_id)     as seller_count
    from {{ ref('stg_order_items') }}
    group by order_id
),

payments as (
    select
        order_id,
        count(*)                                  as payment_count,
        sum(payment_value)                        as payment_total,
        listagg(distinct payment_type, ', ')
            within group (order by payment_type)  as payment_types
    from {{ ref('stg_order_payments') }}
    group by order_id
),

latest_review as (
    select
        order_id,
        review_id,
        review_score,
        review_created_at
    from (
        select
            *,
            row_number() over (
                partition by order_id
                order by review_answered_at desc nulls last, review_created_at desc nulls last, review_id
            ) as rn
        from {{ ref('stg_order_reviews') }}
    )
    where rn = 1
)

select
    o.order_id,
    c.customer_unique_id,
    o.order_status,
    o.purchased_at,
    o.purchased_at::date                              as purchase_date,
    o.approved_at,
    o.delivered_to_carrier_at,
    o.delivered_to_customer_at,
    o.estimated_delivery_at,
    coalesce(i.item_count, 0)                         as item_count,
    coalesce(i.items_total, 0)                        as items_total,
    coalesce(i.freight_total, 0)                      as freight_total,
    i.seller_count,
    coalesce(p.payment_count, 0)                      as payment_count,
    coalesce(p.payment_total, 0)                      as payment_total,
    p.payment_types,
    datediff(day, o.purchased_at, o.delivered_to_customer_at)        as delivery_days,
    datediff(day, o.purchased_at, o.estimated_delivery_at)           as estimated_days,
    (o.delivered_to_customer_at > o.estimated_delivery_at)           as is_late,
    r.review_id,
    r.review_score
from {{ ref('stg_orders') }} as o
left join {{ ref('stg_customers') }} as c
    on c.customer_id = o.customer_id
left join items as i
    on i.order_id = o.order_id
left join payments as p
    on p.order_id = o.order_id
left join latest_review as r
    on r.order_id = o.order_id