select
    geolocation_zip_code_prefix              as zip_code_prefix,
    try_to_decimal(geolocation_lat, 18, 15)  as latitude,
    try_to_decimal(geolocation_lng, 18, 15)  as longitude,
    geolocation_city                         as city,
    geolocation_state                        as state
from {{ source('raw', 'geolocation') }}