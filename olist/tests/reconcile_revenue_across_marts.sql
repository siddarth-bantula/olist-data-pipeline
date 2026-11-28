-- Reconciliation: the daily revenue mart and the seller performance mart must report the same
-- revenue (both exclude canceled and unavailable orders). Sums are compared to the cent.

with daily as (
    select sum(items_revenue) as items_revenue, sum(freight_revenue) as freight_revenue
    from {{ ref('mart_daily_revenue') }}
),

sellers as (
    select sum(items_revenue) as items_revenue, sum(freight_revenue) as freight_revenue
    from {{ ref('mart_seller_performance') }}
)

select 'items_revenue' as measure, d.items_revenue as daily_value, s.items_revenue as seller_value
from daily as d, sellers as s
where round(d.items_revenue, 2) != round(s.items_revenue, 2)
union all
select 'freight_revenue', d.freight_revenue, s.freight_revenue
from daily as d, sellers as s
where round(d.freight_revenue, 2) != round(s.freight_revenue, 2)