-- D1: List the products whose unit_price is above the average unit_price of all products.
--     Show the 10 most expensive, then on a second query the count.


select product_name, unit_price 
from products
where unit_price > (select avg(unit_price) from products)
order by unit_price desc
limit 10;


-- D2: List customers living in Mombasa who placed at least one order (any status) in December 2025.
select customer_id, county from customers
where customer_id in (
	select o.customer_id from orders o 
	join customers c on o.customer_id = c.customer_id 
	where c.county = 'Mombasa'
	group by o.customer_id 
	having count(o.order_id) >= 1
);

--D3: How many customers living in Kisumu have at least one payment with payment_status = 'failed'?
select count(*) from customers c
where c.county = 'Kisumu' and exists(
	select 1 from orders o
	join payments p on p.order_id = o.order_id
	where o.customer_id = c.customer_id and p.payment_status = 'failed'
	);

-- D4: For each order_status, show the number of orders, the average number of lines per
--     order and the average number of units per order. Compute the per-order figures in 
--     a subquery in FROM.
select count(unique_orders ) as number_of_orders, 
		round(avg(order_lines)) as avg_order_lines, 
		round(avg(units_per_order)) as avg_units_per_order 
from (
	select distinct order_id as unique_orders, count(distinct product_id) as order_lines, sum(quantity) as units_per_order from order_items
	group by order_id 
);

-- D5: Top 5 shipping counties by number of completed orders in 2026. Put the filtered orders in a CTE.
with orders_per_county as (
	select shipping_county, count(order_id) as order_count from orders
	where order_status = 'completed'
	group by shipping_county 
)
select shipping_county, order_count from orders_per_county
order by order_count desc
limit 5;