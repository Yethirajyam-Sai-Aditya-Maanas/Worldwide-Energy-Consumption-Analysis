CREATE DATABASE ENERGYDB2;
USE ENERGYDB2;

-- 1. country table
CREATE TABLE country (
    CID VARCHAR(10) PRIMARY KEY,
    Country VARCHAR(100) UNIQUE
);

SELECT * FROM COUNTRY;

-- 2. emission_3 table
CREATE TABLE emission_3 (
    country VARCHAR(100),
    energy_type VARCHAR(50),
    year INT,
    emission INT,
    per_capita_emission DOUBLE,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM EMISSION_3;


-- 3. population table
CREATE TABLE population (
    countries VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (countries) REFERENCES country(Country)
);

SELECT * FROM POPULATION;

-- 4. production table
CREATE TABLE production (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    production INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);


SELECT * FROM PRODUCTION;

-- 5. gdp_3 table
CREATE TABLE gdp_3 (
    Country VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (Country) REFERENCES country(Country)
);

SELECT * FROM GDP_3;

-- 6. consumption table
CREATE TABLE consumption (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    consumption INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);

SELECT * FROM CONSUMPTION;

SELECT e.country
FROM emission_3 e
LEFT JOIN country c
ON e.country = c.Country
WHERE c.Country IS NULL;


-- Data Analysis Questions

-- Q1 What is the total emission per country for the most recent year available?
SELECT SUM(emission) AS total_emission, country
FROM emission_3
WHERE year = (SELECT MAX(year) FROM emission_3)
GROUP BY country
ORDER BY total_emission DESC;

-- Q2 What are the top 5 countries by GDP in the most recent year?
SELECT Country, value
FROM GDP_3
WHERE year = (SELECT MAX(year) FROM GDP_3)
ORDER BY Value DESC
LIMIT 5;

-- Q3 What are the top 5 countries by GDP in the most recent year? Compare energy production and consumption by country and year.
SELECT SUM(p.production) AS tot_production, SUM(c.consumption)AS tot_consumption, p.country, p.year
FROM production p
JOIN consumption c
  ON p.country = c.country
  AND p.year = c.year
GROUP BY p.country, p.year
ORDER BY p.country, p.year;

-- Q4 Which energy types contribute most to emissions across all countries? 
SELECT energy_type, SUM(emission)
FROM emission_3
GROUP BY energy_type
ORDER BY SUM(emission) DESC;

-- Trend Analysis Over Time
-- Q5 How have global emissions changed year over year?
SELECT SUM(emission) AS tot_emission, year
FROM emission_3
GROUP BY year;

-- Q6 What is the trend in GDP for each country over the given years?
SELECT Value, year, country
FROM gdp_3
ORDER BY year, country;

-- Q7 How has population growth affected total emissions in each country?
SELECT p.Value AS population, SUM(e.emission) AS Tot_emission, e.country, e.year
FROM emission_3 e
JOIN population p
  ON e.country = p.countries
  AND e.year = p.year
GROUP BY e.country, p.Value, p.year
ORDER BY e.country, e.year;

-- Q8 Has energy consumption increased or decreased over the years for major economies?
WITH major_economies AS (
    SELECT Country
    FROM gdp_3
    WHERE year = (SELECT MAX(year) FROM gdp_3)
    ORDER BY Value DESC
    LIMIT 10
)
SELECT
    c.country,
    c.year,
    SUM(c.consumption) AS total_consumption
FROM consumption c
JOIN major_economies m
    ON c.country = m.Country
GROUP BY c.country, c.year
ORDER BY c.country, c.year;

-- Q9 What is the average yearly change in emissions per capita for each country?
SELECT
    country,
    AVG(diff) AS avg_yearly_change
FROM (
    SELECT
        country,
        year,
        per_capita_emission
        - LAG(per_capita_emission) 
          OVER (PARTITION BY country ORDER BY year) AS diff
    FROM emission_3
) t
WHERE diff IS NOT NULL
GROUP BY country;

-- Ratio & Per Capita Analysis
-- Q10 What is the emission-to-GDP ratio for each country by year?
SELECT e.country, e.year, SUM(e.emission)/ g.Value
FROM emission_3 e
JOIN gdp_3 g
  ON e.country = g.Country
  AND e.year = g.year
GROUP BY e.country, e.year, g.Value
ORDER BY e.country, e.year;

-- Q11 What is the energy consumption per capita for each country over the last decade?
SELECT c.country, c.year, SUM(c.consumption)/p.Value AS energy_consum_percapita
FROM consumption c
JOIN population p
  ON c.country = p.countries
  AND c.year = p.year
WHERE c.year >= (
    SELECT MAX(year) - 10 FROM consumption
)
GROUP BY c.country, c.year, p.value
ORDER BY c.country, c.year;

-- Q12 How does energy production per capita vary across countries?
SELECT pr.country,pr.year, SUM(pr.production)/po.Value AS energy_prod_percapita
FROM production pr
JOIN population po
  ON pr.country = po.countries
  AND pr.year = po.year
GROUP BY pr.country, pr.year, po.Value;

-- Q13 Which countries have the highest energy consumption relative to GDP?
SELECT c.country, c.year, SUM(c.consumption)/g.Value AS energy_consum_gdp_ratio
FROM consumption c
JOIN gdp_3 g
  ON c.country = g.country
  AND c.year = g.year
GROUP BY c.country, c.year, g.Value
ORDER BY energy_consum_gdp_ratio DESC; 

-- Q14 What is the correlation between GDP growth and energy production growth?
SELECT
    g.Country,
    g.year,
    g.Value 
      - LAG(g.Value) OVER (PARTITION BY g.Country ORDER BY g.year)
        AS gdp_growth,
    SUM(p.production)
      - LAG(SUM(p.production)) OVER (PARTITION BY g.Country ORDER BY g.year)
        AS production_growth
FROM gdp_3 g
JOIN production p
    ON g.Country = p.country
   AND g.year = p.year
GROUP BY g.Country, g.year, g.Value
ORDER BY g.Country, g.year;

-- Global comparisons
-- 15Q What are the top 10 countries by population and how do their emissions compare?
SELECT p.countries AS country, p.Value AS population, SUM(e.emission) AS total_emission
FROM population p
JOIN emission_3 e
  ON p.countries = e.country
  AND p.year = e.year
WHERE p.year = (
    SELECT MAX(p2.year)
    FROM population p2
    JOIN emission_3 e2
        ON p2.countries = e2.country
       AND p2.year = e2.year
)
GROUP BY p.countries, p.Value
ORDER BY p.Value DESC
LIMIT 10;

-- 16Q Which countries have improved (reduced) their per capita emissions the most over the last decade?
SELECT country, MAX(per_capita_emission) - MIN(per_capita_emission) AS reduction
FROM emission_3
WHERE year >=
 ( SELECT MAX(YEAR) - 10 FROM emission_3)
GROUP BY country
ORDER BY reduction DESC;

-- 17Q What is the global share (%) of emissions by country?
SELECT country, SUM(emission)*100/
(SELECT SUM(emission) FROM emission_3) AS global_share_emission
FROM emission_3
GROUP BY country;

-- 18Q What is the global average GDP, emission, and population by year?
SELECT g.year,
AVG(g.Value) AS avg_gdp,
AVG(e.emission) AS avg_emission,
AVG(p.Value) AS avg_population
FROM gdp_3 g
  JOIN emission_3 e
  ON g.Country = e.country
AND g.year = e.year
  JOIN population p
  ON g.Country = p.countries
AND g.year = p.year
GROUP BY g.year;

