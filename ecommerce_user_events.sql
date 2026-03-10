

-- definir embudo de ventas y las diferentes etapas
WITH funnel_stages AS (
    SELECT
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS stage_one_views,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS stage_two_cart,
        COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS stage_three_checkout,
        COUNT(DISTINCT CASE WHEN event_type = 'payment_info' THEN user_id END) AS stage_four_payment,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS stage_five_purchase
    FROM blogdb.user_events
    WHERE event_date >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY))

)
SELECT * FROM funnel_stages;

-- tasas de conversión a través del embudo
WITH funnel_stages AS (
    SELECT
        COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS stage_one_views,
        COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS stage_two_cart,
        COUNT(DISTINCT CASE WHEN event_type = 'checkout_start' THEN user_id END) AS stage_three_checkout,
        COUNT(DISTINCT CASE WHEN event_type = 'payment_info' THEN user_id END) AS stage_four_payment,
        COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS stage_five_purchase
    FROM user_events
    WHERE event_date >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY))

)
SELECT
stage_one_views,
stage_two_cart,
ROUND(stage_two_cart * 100.0 / stage_one_views, 2) AS view_to_cart_rate,
stage_three_checkout,
ROUND(stage_three_checkout * 100.0 / stage_two_cart, 2) AS cart_to_checkout_rate,
stage_four_payment,
ROUND(stage_four_payment * 100.0 / stage_three_checkout, 2) AS checkout_to_payment_rate,
stage_five_purchase,
ROUND(stage_five_purchase * 100.0 / stage_four_payment, 2) AS payment_to_purchase_rate,
ROUND(stage_five_purchase * 100.0 / stage_one_views, 2) AS overall_conversion_rate
FROM
funnel_stages;

-- embudo por fuente
WITH source_funnel AS (
SELECT
traffic_source,
COUNT(DISTINCT CASE WHEN event_type = 'page_view' THEN user_id END) AS views,
COUNT(DISTINCT CASE WHEN event_type = 'add_to_cart' THEN user_id END) AS cart,
COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS purchases
FROM user_events
WHERE event_date >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY))
GROUP BY
traffic_source
)
SELECT
traffic_source,
views,
cart,
purchases,
ROUND(cart * 100.0 / views, 2) AS cart_conversion_rate,
ROUND(purchases * 100.0 / cart, 2) AS purchase_conversion_rate,
ROUND(purchases * 100.0 / views, 2) AS cart_to_purchase_conversion_rate
FROM
source_funnel
ORDER BY
purchases DESC;


-- análisis de tiempo de conversión
WITH user_journey AS (
SELECT
user_id,
MIN(CASE WHEN event_type = 'page_view' THEN event_date END) AS view_time,
MIN(CASE WHEN event_type = 'add_to_cart' THEN event_date END) AS cart_time,
MIN(CASE WHEN event_type = 'purchase' THEN event_date END) AS purchase_time
FROM user_events
WHERE event_date >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY))
GROUP BY
user_id
HAVING
MIN(CASE WHEN event_type = 'purchase' THEN event_date END) IS NOT NULL
)
SELECT
    COUNT(*) AS converted_users,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, view_time, cart_time)), 2) AS average_view_to_cart_minutes,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, cart_time, purchase_time)), 2) AS average_cart_to_purchase_minutes,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, view_time, purchase_time)), 2) AS average_total_journey_minutes
FROM user_journey;

-- análisis de ingresos
WITH funnel_revenue AS (
SELECT
COUNT(DISTINCT user_id) AS total_visitors,
COUNT(DISTINCT CASE WHEN event_type = 'purchase' THEN user_id END) AS total_buyers,
SUM(CASE WHEN event_type = 'purchase' THEN amount END) AS total_revenue,
COUNT(CASE WHEN event_type = 'purchase' THEN 1 END) AS total_orders
FROM user_events
WHERE event_date >= TIMESTAMP(DATE_SUB(CURRENT_DATE(), INTERVAL 90 DAY))
)
SELECT
total_visitors,
total_buyers,
total_orders,
total_revenue,
total_revenue / total_orders AS average_order_value,
total_revenue / total_buyers AS revenue_per_buyer,
total_revenue / total_visitors AS revenue_per_visitor
FROM
funnel_revenue;