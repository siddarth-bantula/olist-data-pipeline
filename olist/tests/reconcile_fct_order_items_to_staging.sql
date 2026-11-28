-- Reconciliation: fct_order_items must have the same rows and money totals as stg_order_items.

with fct as (
    select count(*) as items, sum(price) as price, sum(freight_value) as freight
    from {{ ref('fct_order_items') }}
),

stg as (
    select count(*) as items, sum(price) as price, sum(freight_value) as freight
    from {{ ref('stg_order_items') }}
)

select 'items' as measure, fct.items as fct_value, stg.items as stg_value from fct, stg where fct.items != stg.items
union all
select 'price', fct.price, stg.price from fct, stg where fct.price != stg.price
union all
select 'freight', fct.freight, stg.freight from fct, stg where fct.freight != stg.freight