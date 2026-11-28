-- Known data quirk: orders marked "delivered" that have no customer delivery date.
-- Severity is warn: flag it, do not block the run.

{{ config(severity='warn') }}

select order_id, order_status, delivered_to_customer_at
from {{ ref('stg_orders') }}
where order_status = 'delivered'
    and delivered_to_customer_at is null