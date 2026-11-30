Use project_automobile_insurance;

CREATE OR REPLACE VIEW auto_clean AS
SELECT NAIC, Company_Name, Ratio, Upheld_Complaints,
       Question_of_Fact_Complaints, Not_Upheld_Complaints, Total_Complaints,
       Premiums_Written, Ranking, Filing_Year
FROM auto_table
WHERE Filing_Year BETWEEN 2009 AND 2015
  AND NOT (NAIC = 34460 AND Filing_Year = 2014 AND Ranking = 26);

-- Q1. Complaint types per company, 2009-2015 (complaint mix)
SELECT NAIC,
       MAX(Company_Name)                                              AS company,
       COUNT(*)                                                       AS years,
       SUM(Upheld_Complaints)                                         AS upheld,
       SUM(Question_of_Fact_Complaints)                               AS question_of_fact,
       SUM(Not_Upheld_Complaints)                                     AS not_upheld,
       SUM(Total_Complaints)                                          AS total,
       ROUND(100.0 * SUM(Upheld_Complaints) / SUM(Total_Complaints), 1)           AS upheld_pct,
       ROUND(100.0 * SUM(Question_of_Fact_Complaints) / SUM(Total_Complaints), 1) AS qof_pct,
       ROUND(100.0 * SUM(Not_Upheld_Complaints) / SUM(Total_Complaints), 1)       AS not_upheld_pct,
       ROUND(SUM(Premiums_Written), 1)                                AS premiums_m,
       ROUND(SUM(Total_Complaints) / SUM(Premiums_Written), 2)        AS complaints_per_m
FROM auto_table
WHERE NAIC IN (35882, 25178, 19232, 23787, 10839)
GROUP BY NAIC
ORDER BY total DESC;

-- Q2. Yearly trend per company (ratio, rank, complaints, premiums)
SELECT Filing_Year, NAIC, Company_Name, Ranking, Ratio,
       Upheld_Complaints, Total_Complaints, Premiums_Written
FROM auto_table
WHERE NAIC IN (35882, 25178, 19232, 23787, 10839)
ORDER BY NAIC, Filing_Year;

-- Q3. Industry benchmark per year (all companies with premium of $1M or more)
SELECT Filing_Year,
       COUNT(*)                                                       AS companies,
       ROUND(SUM(Upheld_Complaints) / SUM(Premiums_Written), 4)       AS industry_ratio,
       ROUND(100.0 * SUM(Upheld_Complaints) / SUM(Total_Complaints), 1) AS upheld_pct,
       SUM(Total_Complaints)                                          AS total_complaints,
       ROUND(SUM(Premiums_Written), 1)                                AS premiums_m
FROM auto_table
WHERE Premiums_Written >= 1
GROUP BY Filing_Year
ORDER BY Filing_Year;

-- Q4. Each company's ratio compared with the industry, by year WITH industry AS 
  SELECT
    c.Filing_Year,
    c.Company_Name,
    c.Ratio,
    ROUND(i.industry_ratio, 4) AS industry_ratio,
    ROUND(c.Ratio / NULLIF(i.industry_ratio, 0), 1) AS times_industry
FROM auto_table c
JOIN
(
    SELECT
        Filing_Year,
        SUM(Upheld_Complaints) / SUM(Premiums_Written) AS industry_ratio
    FROM auto_table
    WHERE Premiums_Written >= 1
    GROUP BY Filing_Year
) AS i
ON i.Filing_Year = c.Filing_Year
WHERE c.NAIC IN (35882, 25178, 19232, 23787, 10839)
ORDER BY c.NAIC, c.Filing_Year;

-- Q5. Rank, ratio and premium: 2009 vs 2015
SELECT NAIC, MAX(Company_Name) AS company,
       MAX(CASE WHEN Filing_Year = 2009 THEN Ranking END)          AS rank_2009,
       MAX(CASE WHEN Filing_Year = 2015 THEN Ranking END)          AS rank_2015,
       MAX(CASE WHEN Filing_Year = 2009 THEN Ratio END)            AS ratio_2009,
       MAX(CASE WHEN Filing_Year = 2015 THEN Ratio END)            AS ratio_2015,
       MAX(CASE WHEN Filing_Year = 2009 THEN Premiums_Written END) AS premium_2009_m,
       MAX(CASE WHEN Filing_Year = 2015 THEN Premiums_Written END) AS premium_2015_m,
       ROUND(100.0 * (MAX(CASE WHEN Filing_Year = 2015 THEN Premiums_Written END)
                  / MAX(CASE WHEN Filing_Year = 2009 THEN Premiums_Written END) - 1), 1) AS premium_change_pct
FROM auto_table
WHERE NAIC IN (35882, 25178, 19232, 23787, 10839)
GROUP BY NAIC
ORDER BY rank_2015;

-- Q6. How the 5 companies were chosen: best 5 and worst 5 sizeable companies
-- (all 7 years present, never under $1M premium, average premium of $20M or more)
-- Best 5 = lowest average ratio
SELECT NAIC, MAX(Company_Name) AS company,
       ROUND(AVG(Ratio), 4)             AS avg_ratio,
       ROUND(AVG(Ranking), 1)           AS avg_rank,
       SUM(Total_Complaints)            AS total_complaints,
       ROUND(AVG(Premiums_Written), 1)  AS avg_premium_m
FROM auto_table
GROUP BY NAIC
HAVING COUNT(DISTINCT Filing_Year) = 7
   AND MIN(Premiums_Written) >= 1
   AND AVG(Premiums_Written) >= 20
ORDER BY avg_ratio ASC
LIMIT 5;
-- Worst 5 = highest average ratio (same filters, change the order)
SELECT NAIC, MAX(Company_Name) AS company,
       ROUND(AVG(Ratio), 4)             AS avg_ratio,
       ROUND(AVG(Ranking), 1)           AS avg_rank,
       SUM(Total_Complaints)            AS total_complaints,
       ROUND(AVG(Premiums_Written), 1)  AS avg_premium_m
FROM auto_table
GROUP BY NAIC
HAVING COUNT(DISTINCT Filing_Year) = 7
   AND MIN(Premiums_Written) >= 1
   AND AVG(Premiums_Written) >= 20
ORDER BY avg_ratio DESC
LIMIT 5;

-- Q7. Premium trend: change vs the previous year (for the premium analysis)
SELECT
    c.Filing_Year,
    c.Company_Name,
    c.Premiums_Written,
    ROUND(
        100.0 * (c.Premiums_Written / p.Premiums_Written - 1),
        1
    ) AS yoy_pct
FROM auto_table c
LEFT JOIN auto_table p
    ON c.NAIC = p.NAIC
    AND c.Filing_Year = p.Filing_Year + 1
WHERE c.NAIC IN (35882, 25178, 19232, 23787, 10839)
ORDER BY c.NAIC, c.Filing_Year;
