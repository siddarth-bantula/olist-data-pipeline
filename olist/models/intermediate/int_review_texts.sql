-- One row per review that has a written message, with a cleaned text and a fingerprint of it.
-- Several reviews can share the same text. The AI layer enriches each DISTINCT text only once
-- and joins the answer back to the reviews through text_key.

with reviews as (

    select
        review_id,
        order_id,
        trim(regexp_replace(
            case when comment_title is not null then comment_title || '. ' else '' end
                || comment_message,
            '\\s+', ' '
        )) as review_text
    from {{ ref('stg_order_reviews') }}
    where comment_message is not null

)

select
    review_id,
    order_id,
    review_text,
    md5(review_text) as text_key
from reviews
where review_text <> ''