-- Why do payments (16,008,872.12) exceed items + freight (15,843,553.24) by 165,318.88?
-- Findings (Nov 28, 2026):
--   * 162,591.95 (98.4%) sits in 775 orders that have payments but NO items:
--       603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped (the last 8 are unexplained).
--   * Only 2,726.93 is a mismatch on orders that do have items (98,666 orders), concentrated in
--       credit_card orders (275 of 73,764 differ by more than a cent); consistent with installment
--       interest or fees (not confirmed).
--   * One order has a blank payment type (no payment rows).
-- Conclusion: revenue is defined from item prices (excluding canceled/unavailable orders)

-- Split the gap by whether the order has items
SELECT
  CASE WHEN item_count = 0 THEN 'order has no items' ELSE 'order has items' END AS group_name,
  COUNT(*) AS orders,
  ROUND(SUM(payment_total), 2) AS payments,
  ROUND(SUM(items_total + freight_total), 2) AS items_plus_freight,
  ROUND(SUM(payment_total - (items_total + freight_total)), 2) AS gap
FROM olist.marts.fct_orders
GROUP BY 1;

-- Among orders with items: which payment types carry the mismatch?
SELECT
  payment_types,
  COUNT(*) AS orders,
  COUNT_IF(ABS(payment_total - (items_total + freight_total)) > 0.01) AS orders_with_mismatch,
  ROUND(SUM(payment_total - (items_total + freight_total)), 2) AS gap
FROM olist.marts.fct_orders
WHERE item_count > 0
GROUP BY payment_types
ORDER BY ABS(gap) DESC
LIMIT 10;

-- Orders with payments but no items, by status
SELECT order_status, COUNT(*) AS orders, ROUND(SUM(payment_total), 2) AS payments
FROM olist.marts.fct_orders
WHERE item_count = 0
GROUP BY order_status
ORDER BY orders DESC;

-- Orders with items but no payment rows
SELECT order_id, order_status, items_total, freight_total
FROM olist.marts.fct_orders
WHERE payment_count = 0;
