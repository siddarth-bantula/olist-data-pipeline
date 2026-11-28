-- dim_products: one row per product, with the English category name.
-- Category name priority: official translation table, then our extra seed (the 2 categories
-- missing from the official table), then the Portuguese name, then 'unknown'.
-- 610 products have no category in the source: they get 'unknown' (has_category = false).

select
    p.product_id,
    coalesce(t.category_name_en, x.category_name_en, p.category_name_pt, 'unknown') as category_name,
    p.category_name_pt,
    (p.category_name_pt is not null) as has_category,
    p.name_length,
    p.description_length,
    p.photos_qty,
    p.weight_g,
    p.length_cm,
    p.height_cm,
    p.width_cm
from {{ ref('stg_products') }} as p
left join {{ ref('stg_category_translation') }} as t
    on t.category_name_pt = p.category_name_pt
left join {{ ref('category_translation_extra') }} as x
    on x.category_name_pt = p.category_name_pt