-- mart_topic_insights: one row per product category, topic and topic sentiment.
-- mentions = number of orders whose review mentions the topic with that sentiment
-- (the AI step keeps each topic once per review).
-- share_of_category_reviews = mentions / all AI-enriched reviews of the category.
-- Rule: an order with items from several categories counts toward each of them.

with order_categories as (

    select distinct
        i.order_id,
        p.category_name
    from {{ ref('fct_order_items') }} as i
    inner join {{ ref('dim_products') }} as p
        on p.product_id = i.product_id

),

category_reviews as (

    select
        c.category_name,
        count(*) as category_reviews
    from {{ ref('fct_review_enrichment') }} as r
    inner join order_categories as c
        on c.order_id = r.order_id
    group by c.category_name

),

topic_mentions as (

    select
        c.category_name,
        t.topic,
        t.topic_sentiment,
        count(*) as mentions
    from {{ ref('fct_review_topics') }} as t
    inner join order_categories as c
        on c.order_id = t.order_id
    group by c.category_name, t.topic, t.topic_sentiment

)

select
    m.category_name || '|' || m.topic || '|' || m.topic_sentiment   as category_topic_key,
    m.category_name,
    m.topic,
    m.topic_sentiment,
    m.mentions,
    r.category_reviews,
    round(m.mentions / r.category_reviews, 4)                       as share_of_category_reviews
from topic_mentions as m
inner join category_reviews as r
    on r.category_name = m.category_name