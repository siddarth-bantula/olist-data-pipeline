-- dim_date: one row per calendar day, from the first order to the last estimated delivery.
-- Generated (there is no source table of dates). The generator makes 2000 candidate days;
-- the filter keeps only the days up to the end of the data range.

with bounds as (
    select
        min(purchased_at::date)          as start_date,
        max(estimated_delivery_at::date) as end_date
    from {{ ref('stg_orders') }}
),

spine as (
    select
        dateadd(day, row_number() over (order by seq4()) - 1, b.start_date) as date_day,
        b.end_date
    from bounds as b
    cross join table(generator(rowcount => 2000))
)

select
    date_day,
    year(date_day)                       as year,
    quarter(date_day)                    as quarter,
    month(date_day)                      as month,
    monthname(date_day)                  as month_name,
    to_char(date_day, 'YYYY-MM')         as year_month,
    dayofweekiso(date_day)               as day_of_week,   -- 1 = Monday ... 7 = Sunday
    dayname(date_day)                    as day_name,
    (dayofweekiso(date_day) >= 6)        as is_weekend
from spine
where date_day <= end_date