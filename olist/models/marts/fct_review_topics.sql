-- fct_review_topics: one row per order per topic mentioned in its latest review.

with base as (

    select
        f.order_id,
        f.review_id,
        f.review_score,
        f.sentiment         as review_sentiment,
        f.purchase_date,
        f.order_status,
        e.topics
    from {{ ref('fct_review_enrichment') }} as f
    inner join {{ source('ai', 'review_enrichment') }} as e
        on e.text_key = f.text_key

)

select
    b.order_id,
    b.review_id,
    b.review_score,
    b.review_sentiment,
    t.value:topic::string      as topic,
    t.value:sentiment::string  as topic_sentiment,
    b.purchase_date,
    b.order_status
from base as b,
     lateral flatten(input => b.topics) as t