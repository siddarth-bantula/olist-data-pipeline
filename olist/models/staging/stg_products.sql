select
    product_id,
    product_category_name                          as category_name_pt,
    try_to_number(product_name_lenght)             as name_length,
    try_to_number(product_description_lenght)      as description_length,
    try_to_number(product_photos_qty)              as photos_qty,
    try_to_number(product_weight_g)                as weight_g,
    try_to_number(product_length_cm)               as length_cm,
    try_to_number(product_height_cm)               as height_cm,
    try_to_number(product_width_cm)                as width_cm
from {{ source('raw', 'products') }}