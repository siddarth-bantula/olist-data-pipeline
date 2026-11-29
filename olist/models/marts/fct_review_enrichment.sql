-- fct_review_enrichment: one row per order whose latest review has written text.

select
    o.order_id,
    o.review_id,
    o.review_score,
    e.sentiment,
    e.english_text,
    r.review_text        as review_text_pt,
    r.text_key,
    o.order_status,
    o.purchase_date,
    o.delivery_days,
    o.is_late,
    o.customer_unique_id,
    e.model              as ai_model
from {{ ref('fct_orders') }} as o
inner join {{ ref('int_review_texts') }} as r
    on r.order_id = o.order_id
   and r.review_id = o.review_id
inner join {{ source('ai', 'review_enrichment') }} as e
    on e.text_key = r.text_key