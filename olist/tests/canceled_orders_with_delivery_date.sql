-- Known data quirk: orders marked "canceled" that still have a customer delivery date.
-- Severity is warn: flag it, do not block the run.
{{ config(severity='warn') }}

select order_id, order_status, delivered_to_customer_at
from {{ ref('stg_orders') }}
where order_status = 'canceled'
    and delivered_to_customer_at is not null