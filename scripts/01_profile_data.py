import pandas as pd

DATA_DIR = "data"

FILES = [
    "olist_customers_dataset",
    "olist_geolocation_dataset",
    "olist_orders_dataset",
    "olist_order_items_dataset",
    "olist_order_payments_dataset",
    "olist_order_reviews_dataset",
    "olist_products_dataset",
    "olist_sellers_dataset",
    "product_category_name_translation",
]

for name in FILES:
    df = pd.read_csv(f"{DATA_DIR}/{name}.csv")
    print(name)
    print("rows:", len(df), " columns:", len(df.columns))

    empty = df.isna().sum()
    empty = empty[empty > 0]
    if empty.empty:
        print("No empty values")
    else:
        print("empty values per column:")
        print(empty.to_string())

orders = pd.read_csv(f"{DATA_DIR}/olist_orders_dataset.csv")
print("=" * 60)
print("order status vs. missing delivery date (True = date is empty)")
print(pd.crosstab(orders["order_status"], orders["order_delivered_customer_date"].isna()))

reviews = pd.read_csv(f"{DATA_DIR}/olist_order_reviews_dataset.csv")
print("=" * 60)
print("reviews with a comment message:", reviews["review_comment_message"].notna().sum(), "of", len(reviews))
print("repeated review_id values:", reviews["review_id"].duplicated().sum())
print("orders that have more than one review:", reviews["order_id"].duplicated().sum())