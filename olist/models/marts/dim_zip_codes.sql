-- dim_zip_codes: one row per zip code prefix.
-- The raw geolocation table has about 52 coordinates per prefix; we average them
-- (a simple way to get one representative point) and take the most frequent city/state.

with coords as (
    select
        zip_code_prefix,
        avg(latitude)  as latitude,
        avg(longitude) as longitude,
        count(*)       as source_rows
    from {{ ref('stg_geolocation') }}
    group by zip_code_prefix
),

city_counts as (
    select
        zip_code_prefix,
        city,
        state,
        count(*) as n,
        row_number() over (
            partition by zip_code_prefix
            order by count(*) desc, city, state
        ) as rn
    from {{ ref('stg_geolocation') }}
    group by zip_code_prefix, city, state
)

select
    c.zip_code_prefix,
    c.latitude,
    c.longitude,
    cc.city,
    cc.state,
    c.source_rows
from coords as c
inner join city_counts as cc
    on cc.zip_code_prefix = c.zip_code_prefix
   and cc.rn = 1