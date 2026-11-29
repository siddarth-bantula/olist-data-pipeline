-- mart_review_insights: one row per product category and purchase month.
-- Source: fct_review_enrichment (one AI-enriched review per order).
-- Rule: an order with items from several categories counts toward each of them,
-- so category totals add up to slightly more than the number of orders.
-- hidden_complaints = reviews with 4 or 5 stars whose text is negative or mixed.

with order_categories as (

    select distinct
        i.order_id,
        p.category_name
    from {{ ref('fct_order_items') }} as i
    inner join {{ ref('dim_products') }} as p
        on p.product_id = i.product_id

),

reviews as (

    select
        c.category_name,
        d.year_month,
        r.order_id,
        r.review_score,
        r.sentiment
    from {{ ref('fct_review_enrichment') }} as r
    inner join order_categories as c
        on c.order_id = r.order_id
    inner join {{ ref('dim_date') }} as d
        on d.date_day = r.purchase_date

)

select
    category_name || '|' || year_month::string                 as category_month_key,
    category_name,
    year_month,
    count(*)                                                   as orders_with_review_text,
    round(avg(review_score), 2)                                as avg_review_score,
    count_if(sentiment = 'positive')                           as positive_reviews,
    count_if(sentiment = 'negative')                           as negative_reviews,
    count_if(sentiment = 'mixed')                              as mixed_reviews,
    count_if(sentiment = 'neutral')                            as neutral_reviews,
    round(count_if(sentiment = 'negative') / count(*), 4)      as share_negative,
    count_if(review_score >= 4 and sentiment in ('negative', 'mixed'))
                                                               as hidden_complaints,
    round(count_if(review_score >= 4 and sentiment in ('negative', 'mixed')) / count(*), 4)
                                                               as share_hidden_complaints
from reviews
group by category_name, year_month