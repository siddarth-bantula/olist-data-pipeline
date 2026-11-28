-- dim_sellers: one row per seller, with map coordinates from the seller's zip prefix.
-- Left join: a seller whose zip prefix is missing from geolocation is kept (coordinates NULL).

select
    s.seller_id,
    s.zip_code_prefix,
    s.city,
    s.state,
    z.latitude,
    z.longitude
from {{ ref('stg_sellers') }} as s
left join {{ ref('dim_zip_codes') }} as z
    on z.zip_code_prefix = s.zip_code_prefix