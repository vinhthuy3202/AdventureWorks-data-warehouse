-- =============================================================================
-- SQL Assessment (BigQuery)
-- Author : Nguyễn Vĩnh Thụy
-- Data   : jda-k1.datawarehouse_jda (AdventureWorks-style data warehouse)
--          Tables used: FactInternetSales, FactResellerSales, DimProduct,
--          DimProductSubcategory, DimProductCategory, DimSalesTerritory
-- Result : 5 questions, scored 10/10 by the reviewer
-- Dialect: Google BigQuery Standard SQL
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Question 1 (2 points)
-- From FactInternetSales, calculate total sales and number of orders by year
-- and month. Return: OrderYear, OrderMonth (yyyy/mm), SalesMonthAmount,
-- Number_orders, SalesMonthAmount_cumulative (running total within each year).
-- -----------------------------------------------------------------------------
with revenue as (
  select extract(year from OrderDate)         as OrderYear
        ,format_date('%Y/%m', OrderDate)      as OrderMonth
        ,sum(SalesAmount)                     as SalesMonthAmount
        ,count(SalesOrderNumber)              as Number_orders
  from jda-k1.datawarehouse_jda.FactInternetSales
  group by OrderYear, OrderMonth
)
select *
      ,sum(SalesMonthAmount) over (partition by OrderYear order by OrderMonth) as SalesMonthAmount_cumulative
from revenue;


-- -----------------------------------------------------------------------------
-- Question 2 (3 points)
-- From FactInternetSales, FactResellerSales, DimProduct and DimProductCategory,
-- return orders that:
--   * were placed from 2019-06-01 to 2021-06-30
--   * belong to the "Bikes" and "Accessories" categories
-- Add a SaleType column: "Internet" for internet orders, "Reseller" for
-- reseller orders. Sort by SalesAmount, descending.
-- Return: SalesOrderNumber, SaleType, OrderDate, SalesAmount,
--         EnglishProductCategoryName.
-- -----------------------------------------------------------------------------
with raw_data as (
  select ProductKey
        ,SalesOrderNumber
        ,'Internet' as SaleType
        ,OrderDate
        ,SalesAmount
  from jda-k1.datawarehouse_jda.FactInternetSales
  union all
  select ProductKey
        ,SalesOrderNumber
        ,'Reseller' as SaleType
        ,OrderDate
        ,SalesAmount
  from jda-k1.datawarehouse_jda.FactResellerSales
)
, category_data as (
  select *
  from raw_data
  left join jda-k1.datawarehouse_jda.DimProduct as dp
    on raw_data.ProductKey = dp.ProductKey
  left join jda-k1.datawarehouse_jda.DimProductSubcategory as sub
    on dp.ProductSubcategoryKey = sub.ProductSubcategoryKey
  left join jda-k1.datawarehouse_jda.DimProductCategory as cate
    on sub.ProductCategoryKey = cate.ProductCategoryKey
  where EnglishProductCategoryName = 'Bikes'
     or EnglishProductCategoryName = 'Accessories'
)
select SalesOrderNumber
      ,SaleType
      ,OrderDate
      ,SalesAmount
      ,EnglishProductCategoryName
from category_data
where OrderDate between '2019-06-01' and '2021-06-30'
order by SalesAmount desc;   -- added: the question asks for descending SalesAmount


-- -----------------------------------------------------------------------------
-- Question 3 (2 points)
-- Management wants to see each product's contribution to revenue by region.
-- From DimProduct, FactInternetSales and DimSalesTerritory, return
-- PercentofTotalInCountry: the share of each product's sales within its
-- sales territory, plus a High / Low flag (High when the share is above 1%).
-- -----------------------------------------------------------------------------
with raw_data as (
  select SalesTerritoryRegion
        ,EnglishProductName
        ,sum(SalesAmount) as InternetTotalSales
  from jda-k1.datawarehouse_jda.FactInternetSales fis
  left join jda-k1.datawarehouse_jda.DimProduct pd
    on fis.ProductKey = pd.ProductKey
  left join jda-k1.datawarehouse_jda.DimSalesTerritory st
    on fis.SalesTerritoryKey = st.SalesTerritoryKey
  group by 1, 2
)
, percent_territory as (
  select *
        ,raw_data.InternetTotalSales
           / sum(InternetTotalSales) over (partition by SalesTerritoryRegion) * 100 as Percent
  from raw_data
)
select SalesTerritoryRegion
      ,EnglishProductName
      ,concat(cast(Percent as string), '%') as PercentofTotaInCountry
      ,case when Percent > 1 then 'High' else 'Low' end as Checking
from percent_territory;


-- -----------------------------------------------------------------------------
-- Question 4 (2 points)
-- Compare sales on odd and even weekdays. Odd weekdays are Tue/Thu/Sat
-- (day of week 3, 5, 7) and even weekdays are Mon/Wed/Fri (2, 4, 6).
-- Sundays are excluded (company day off). The holiday period from 26 Dec to
-- 5 Jan of the next year is also excluded.
-- From FactInternetSales return, per day: OrderDate (yyyy/mm/dd), DayStatus
-- (1 = odd weekday, 0 = even weekday), InternetSalesTotal, InternetNoOrder.
-- Sort by date, ascending.
-- -----------------------------------------------------------------------------
with raw_data as (
  select OrderDate
        ,case when extract(dayofweek from OrderDate) in (2, 4, 6) then 0
              when extract(dayofweek from OrderDate) in (3, 5, 7) then 1
         end as DayStatus
        ,SalesOrderNumber
        ,SalesAmount
  from jda-k1.datawarehouse_jda.FactInternetSales
)
select format_date('%Y/%m/%d', OrderDate) as OrderDate
      ,DayStatus
      ,sum(SalesAmount)        as InternetSalesTotal
      ,count(SalesOrderNumber) as InternetNoOrder
from raw_data
where not (format_date('%m%d', OrderDate) >= '1226'
        or format_date('%m%d', OrderDate) <= '0105')
  and DayStatus is not null
group by OrderDate, DayStatus
order by OrderDate;   -- added: the question asks for ascending date order


-- -----------------------------------------------------------------------------
-- Question 5 (1 point, Middle-Senior level)
-- Tables: Employee (id, name, salary, department_id) and Department (id, name).
-- For each department, find the employees whose salary is within the top 3
-- distinct salaries. If a department has fewer than 3 distinct salaries,
-- return all of its salaries.
-- (Sample data is built inline, so this query runs without any dataset.)
-- -----------------------------------------------------------------------------
with department as (
  select 1 as id, 'IT' as name
  union all
  select 2, 'Sales'
),
employee as (
  select 1 as id, 'Huy'  as name, 85000 as salary, 1 as departmentId union all
  select 2, 'Binh', 80000, 2 union all
  select 3, 'Nam',  60000, 2 union all
  select 4, 'Thao', 90000, 1 union all
  select 5, 'Tien', 69000, 1 union all
  select 6, 'Manh', 85000, 1 union all
  select 7, 'Thuy', 70000, 1
),
raw_data as (
  select employee.id
        ,employee.name
        ,salary
        ,department.name as department_name
        ,dense_rank() over (partition by departmentId order by salary desc) as rank_salary
  from employee
  left join department
    on employee.departmentId = department.id
)
select *
from raw_data
where rank_salary <= 3;
