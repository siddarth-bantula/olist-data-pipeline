-- mart_delivery_performance: one row per customer state and purchase month.
-- Only delivered orders with a delivery date are counted (an undelivered order cannot be late or on time yet).
-- The state is the customer's latest known state from dim_customers; a repeat customer who moved
-- appears under their newest state (a small simplification).

select
    c.state                                                        as customer_state,
    dd.year_month,
    count(*)                                                       as delivered_orders,
    avg(o.delivery_days)                                           as avg_delivery_days,
    avg(o.estimated_days)                                          as avg_estimated_days,
    avg(datediff(day, o.delivered_to_customer_at, o.estimated_delivery_at)) as avg_days_ahead_of_estimate,
    count_if(o.is_late)                                            as late_orders,
    count_if(o.is_late) / count(*)                                 as late_share
from {{ ref('fct_orders') }} as o
inner join {{ ref('dim_customers') }} as c
    on c.customer_unique_id = o.customer_unique_id
inner join {{ ref('dim_date') }} as dd
    on dd.date_day = o.purchase_date
where o.order_status = 'delivered'
  and o.delivered_to_customer_at is not null
group by c.state, dd.year_month