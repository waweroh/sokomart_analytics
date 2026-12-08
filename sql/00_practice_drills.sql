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
	where order_status = 'completed' and (order_date >= '2026-01-01' and order_date < '2027-01-01')
	group by shipping_county
)
select shipping_county, order_count
from orders_per_county
order by order_count desc
limit 5;


-- D6: For 2025: completed orders per month, the 2025 monthly average, and whether each month is 
--     above average or at/below average. Use two CTEs (monthly counts, then the stats).
with monthly_orders as(
	select date_trunc('month', order_date)::date as month, count(order_id) as number_of_orders from orders
	where order_status = 'completed' and (order_date >= '2025-01-01' and order_date < '2026-01-01')
	group by month
),
yearly_average as (
select avg(number_of_orders) as average_orders from monthly_orders 
)
select month, number_of_orders, 
	case when number_of_orders > average_orders then 'Above average'
		 else 'Below average' end as classification
from monthly_orders
cross join yearly_average;



-- D7: Write sokomart.fn_order_count(p_customer_id INTEGER) RETURNS INTEGER — the number of 
--     orders (any status) a customer has. Call it for customer 177 and for a customer that does not exist (-1).
create or replace function fn_order_count(p_customer_id int)
returns int
language plpgsql
as $$
declare
	v_order_count int;
begin
	if not exists (select 1 from customers
		where customer_id = p_customer_id)
		then raise exception 'does not exist';
	end if;

	select count(order_id)
	into v_order_count
	from orders
	where customer_id = p_customer_id;

	return v_order_count;
end;
$$;

select fn_order_count(177); 


-- D8: Write sokomart.sp_set_customer_status(p_customer_id INTEGER, p_status VARCHAR). 
--		It raises an exception for a status other than active / inactive / suspended, 
--		and for a customer that does not exist. Inside BEGIN … ROLLBACK, set customer 177 to suspended, 
--		show it, roll back, show it is active again. Then show the exception for status 'vip'.

create or replace procedure sp_set_customer_status(p_customer_id int, p_status varchar)
language plpgsql
as $$
begin
	if not exists(select 1 from customers
		where customer_id = p_customer_id )
		then raise exception 'does not existi';
	end if;

	if p_status is null or p_status not in ('active', 'inactive', 'suspended')
		then raise exception 'invalid status';
	end if;
	
	update customers set customer_status = p_status
	where customer_id = p_customer_id;
end;
$$;

begin;

call sp_set_customer_status(177, 'suspended');

rollback;

call sp_set_customer_status(-1, 'vip');


--D9: Beauty products whose stock_quantity is below the average Beauty stock. 
--    Put the Beauty products in a CTE and compare with a scalar subquery on that CTE.

select distinct category from products p;
with beauty_stock as (
	select product_name, stock_quantity from products 
	where category = 'Beauty'
	group by product_name, stock_quantity
), 
avg_stock as (
select avg(stock_quantity) as average_stock from beauty_stock
)
select product_name, stock_quantity from beauty_stock bs
cross join avg_stock
where stock_quantity < round(average_stock);


--D10: Write sokomart.sp_county_summary(IN p_county VARCHAR, OUT p_customers INTEGER, OUT p_revenue NUMERIC) 
--     returning the number of customers living in the county and their completed revenue.
--     CALL sokomart.sp_county_summary('Nakuru', NULL, NULL);
create or replace procedure sp_county_summary(IN p_county VARCHAR, OUT p_customers INT, OUT p_revenue NUMERIC)
language plpgsql
as $$
begin
	select 
		count(distinct c.customer_id), 
		coalesce(sum(oi.line_total),0)
	into
		p_customers,
		p_revenue 
	from customers c 
	left join orders o 
		on o.customer_id = c.customer_id
		and o.order_status = 'completed'
	left join order_items oi 
		on oi.order_id = o.order_id 
	where c.county = p_county;	
end;
$$;
call sp_county_summary('Nakuru', NULL, NULL);