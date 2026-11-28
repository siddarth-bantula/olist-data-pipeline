-- Load the raw tables from the S3 stage. Each table reads from its own folder.

USE WAREHOUSE olist_wh;

COPY INTO olist.raw.category_translation FROM @olist.raw.olist_raw_stage/category_translation/ FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.sellers              FROM @olist.raw.olist_raw_stage/sellers/              FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.products             FROM @olist.raw.olist_raw_stage/products/             FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.customers            FROM @olist.raw.olist_raw_stage/customers/            FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.orders               FROM @olist.raw.olist_raw_stage/orders/               FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.order_items          FROM @olist.raw.olist_raw_stage/order_items/          FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.order_payments       FROM @olist.raw.olist_raw_stage/order_payments/       FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.order_reviews        FROM @olist.raw.olist_raw_stage/order_reviews/        FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;
COPY INTO olist.raw.geolocation          FROM @olist.raw.olist_raw_stage/geolocation/          FILE_FORMAT = (FORMAT_NAME = 'olist.raw.csv_format') ON_ERROR = CONTINUE;