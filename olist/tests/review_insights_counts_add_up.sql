-- Returns rows only when the four sentiment counts do not add up to the total
-- number of reviews in a category-month. Passes when it returns nothing.
select *
from {{ ref('mart_review_insights') }}
where positive_reviews + negative_reviews + mixed_reviews + neutral_reviews
      <> orders_with_review_text