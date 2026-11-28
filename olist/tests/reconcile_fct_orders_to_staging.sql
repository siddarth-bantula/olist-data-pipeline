-- Reconciliation: fct_orders totals must equal the staging totals (no fan-out, no dropped rows).
-- Returns a row for every measure that does not match; the test passes when nothing is returned.

with fct as (
    select
        count(*)            as orders,
        sum(items_total)    as items_total,
        sum(freight_total)  as freight_total,
        sum(payment_total)  as payment_total,
        sum(item_count)     as item_count
    from {{ ref('fct_orders') }}
),

stg as (
    select
        (select count(*) from {{ ref('stg_orders') }})              as orders,
        (select sum(price) from {{ ref('stg_order_items') }})       as items_total,
        (select sum(freight_value) from {{ ref('stg_order_items') }}) as freight_total,
        (select sum(payment_value) from {{ ref('stg_order_payments') }}) as payment_total,
        (select count(*) from {{ ref('stg_order_items') }})         as item_count
)

select 'orders' as measure, fct.orders as fct_value, stg.orders as stg_value
from fct, stg where fct.orders != stg.orders
union all
select 'items_total', fct.items_total, stg.items_total from fct, stg where fct.items_total != stg.items_total
union all
select 'freight_total', fct.freight_total, stg.freight_total from fct, stg where fct.freight_total != stg.freight_total
union all
select 'payment_total', fct.payment_total, stg.payment_total from fct, stg where fct.payment_total != stg.payment_total
union all
select 'item_count', fct.item_count, stg.item_count from fct, stg where fct.item_count != stg.item_count