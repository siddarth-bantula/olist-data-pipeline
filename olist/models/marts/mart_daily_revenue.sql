-- mart_daily_revenue: one row per purchase day.
-- Revenue definition (agreed): sum of item prices on orders that are NOT canceled or unavailable.
-- Freight is shown separately. Payments are not used here (they include extras and do not match items).

with daily as (
    select
        purchase_date,
        count(*)                                                    as orders,
        count_if(order_status = 'delivered')                        as delivered_orders,
        count_if(order_status = 'canceled')                         as canceled_orders,
        count_if(order_status = 'unavailable')                      as unavailable_orders,
        count_if(order_status not in ('canceled', 'unavailable')
                 and item_count > 0)                                as revenue_orders,
        sum(case when order_status not in ('canceled', 'unavailable')
                 then items_total else 0 end)                       as items_revenue,
        sum(case when order_status not in ('canceled', 'unavailable')
                 then freight_total else 0 end)                     as freight_revenue
    from {{ ref('fct_orders') }}
    group by purchase_date
)

select
    d.purchase_date,
    dd.year_month,
    dd.day_name,
    dd.is_weekend,
    d.orders,
    d.delivered_orders,
    d.canceled_orders,
    d.unavailable_orders,
    d.revenue_orders,
    d.items_revenue,
    d.freight_revenue,
    d.items_revenue / nullif(d.revenue_orders, 0) as avg_order_value
from daily as d
inner join {{ ref('dim_date') }} as dd
    on dd.date_day = d.purchase_date