# AdventureWorks-data-warehouse
Five SQL questions on an AdventureWorks-style data warehouse, solved in Google BigQuery.

What is covered
#	Task	Techniques
1	Monthly sales, order count and running total per year	CTE, GROUP BY, window SUM() OVER

2	Bikes and Accessories orders from internet and reseller sales, Jun 2019 to Jun 2021	UNION ALL, multi-table LEFT JOIN, filtering

3	Share of each product within its sales territory, flagged High or Low	Window SUM() OVER (PARTITION BY ...), CASE

4	Sales on odd vs even weekdays, excluding Sundays and the 26 Dec to 5 Jan holiday	CASE, date functions, format_date

5	Top 3 distinct salaries per department	DENSE_RANK() OVER (PARTITION BY ...)
