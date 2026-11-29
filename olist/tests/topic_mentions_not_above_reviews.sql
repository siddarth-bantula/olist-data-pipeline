-- Returns rows only when a topic has more mentions than its category has reviews
-- (the share would be above 100%). Passes when it returns nothing.
select *
from {{ ref('mart_topic_insights') }}
where mentions > category_reviews