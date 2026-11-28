-- dim_customers: one row per PERSON (customer_unique_id), not per customer_id.
-- Olist creates a new customer_id for every order, so grouping by customer_id
-- would count repeat buyers as new customers.
-- Location comes from the person's most recent order.

with customer_orders as (
    select
        c.customer_unique_id,
        c.customer_id,
        c.zip_code_prefix,
        c.city,
        c.state,
        o.order_id,
        o.purchased_at
    from {{ ref('stg_customers') }} as c
    left join {{ ref('stg_orders') }} as o
        on o.customer_id = c.customer_id
),

ranked as (
    select
        *,
        row_number() over (
            partition by customer_unique_id
            order by purchased_at desc nulls last, customer_id
        ) as recency_rank
    from customer_orders
),

per_person as (
    select
        customer_unique_id,
        count(order_id)   as order_count,
        min(purchased_at) as first_order_at,
        max(purchased_at) as last_order_at
    from customer_orders
    group by customer_unique_id
),

latest_location as (
    select customer_unique_id, zip_code_prefix, city, state
    from ranked
    where recency_rank = 1
)

select
    p.customer_unique_id,
    l.zip_code_prefix,
    l.city,
    l.state,
    p.order_count,
    p.first_order_at,
    p.last_order_at,
    (p.order_count > 1) as is_repeat_customer
from per_person as p
inner join latest_location as l
    on l.customer_unique_id = p.customer_unique_id