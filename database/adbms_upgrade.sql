---------------------------------------------------------
-- PART 1: FRAGMENTATION (Range/List Partitioning)
---------------------------------------------------------

-- 1. Rename the existing table so we can safely copy the data
ALTER TABLE happiness_data RENAME TO happiness_data_old;
ALTER SEQUENCE IF EXISTS happiness_data_id_seq RENAME TO happiness_data_old_id_seq;

-- 2. Create the exact same table, but tell PostgreSQL to PARTITION it by the `year` column.
CREATE TABLE happiness_data (
    id SERIAL,
    year INTEGER NOT NULL,
    country_name VARCHAR(100) NOT NULL,
    region VARCHAR(100),
    happiness_rank INTEGER,
    happiness_score DECIMAL(5,3),
    upper_whisker DECIMAL(5,3),
    lower_whisker DECIMAL(5,3),
    economy_gdp_per_capita DECIMAL(5,3),
    social_support DECIMAL(5,3),
    healthy_life_expectancy DECIMAL(5,3),
    freedom_to_make_life_choices DECIMAL(5,3),
    generosity DECIMAL(5,3),
    perceptions_of_corruption DECIMAL(5,3),
    standard_error DECIMAL(5,3),
    family DECIMAL(5,3),
    trust_government_corruption DECIMAL(5,3),
    dystopia_residual DECIMAL(5,3),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(year, country_name),
    PRIMARY KEY(year, id)
) PARTITION BY LIST (year);

-- 3. Create the physical partition "fragments"
CREATE TABLE happiness_data_2015 PARTITION OF happiness_data FOR VALUES IN (2015);
CREATE TABLE happiness_data_2016 PARTITION OF happiness_data FOR VALUES IN (2016);
CREATE TABLE happiness_data_2017 PARTITION OF happiness_data FOR VALUES IN (2017);
CREATE TABLE happiness_data_2018 PARTITION OF happiness_data FOR VALUES IN (2018);
CREATE TABLE happiness_data_2019 PARTITION OF happiness_data FOR VALUES IN (2019);
CREATE TABLE happiness_data_2020 PARTITION OF happiness_data FOR VALUES IN (2020);
CREATE TABLE happiness_data_2021 PARTITION OF happiness_data FOR VALUES IN (2021);
CREATE TABLE happiness_data_2022 PARTITION OF happiness_data FOR VALUES IN (2022);
CREATE TABLE happiness_data_2023 PARTITION OF happiness_data FOR VALUES IN (2023);
CREATE TABLE happiness_data_2024 PARTITION OF happiness_data FOR VALUES IN (2024);
CREATE TABLE happiness_data_2025 PARTITION OF happiness_data FOR VALUES IN (2025);
CREATE TABLE happiness_data_2026 PARTITION OF happiness_data FOR VALUES IN (2026);
CREATE TABLE happiness_data_2027 PARTITION OF happiness_data FOR VALUES IN (2027);

-- 4. Move all existing data from the old table into the new fragmented tables
INSERT INTO happiness_data OVERRIDING SYSTEM VALUE
SELECT * FROM happiness_data_old;

-- 5. Drop the old table to clean up
DROP TABLE happiness_data_old;

-- Enable Row Level Security (RLS) on our new table so the frontend can read it
ALTER TABLE happiness_data ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Happiness data is viewable by authenticated users" ON happiness_data
    FOR SELECT USING (auth.role() = 'authenticated');
CREATE POLICY "Happiness data is viewable by anon" ON happiness_data
    FOR SELECT USING (auth.role() = 'anon');


---------------------------------------------------------
-- PART 2: MATERIALIZED VIEWS (Data Warehousing)
---------------------------------------------------------

-- 1. Create a Materialized View to pre-aggregate all regional mathematical averages
CREATE MATERIALIZED VIEW mv_regional_happiness_trends AS
SELECT 
    region,
    year,
    COUNT(*) as total_countries,
    ROUND(AVG(happiness_score), 3) as avg_happiness_score,
    ROUND(AVG(economy_gdp_per_capita), 3) as avg_economy,
    ROUND(AVG(social_support), 3) as avg_social_support,
    ROUND(AVG(healthy_life_expectancy), 3) as avg_health,
    ROUND(AVG(freedom_to_make_life_choices), 3) as avg_freedom,
    ROUND(AVG(generosity), 3) as avg_generosity,
    ROUND(AVG(perceptions_of_corruption), 3) as avg_corruption
FROM happiness_data
WHERE region IS NOT NULL
GROUP BY region, year
ORDER BY year DESC, avg_happiness_score DESC;

-- Enable querying the view
GRANT SELECT ON mv_regional_happiness_trends TO authenticated;
GRANT SELECT ON mv_regional_happiness_trends TO anon;

-- 2. Create a unique index for the View. This allows us to "refesh concurrently" without locking the table.
CREATE UNIQUE INDEX idx_mv_regional_year ON mv_regional_happiness_trends(region, year);

-- 3. Create a Stored Procedure function to refresh this view if data ever changes
CREATE OR REPLACE FUNCTION refresh_regional_happiness_mv()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_regional_happiness_trends;
END;
$$ LANGUAGE plpgsql;


---------------------------------------------------------
-- PART 3: ADVANCED INDEXING (BRIN & GIN)
---------------------------------------------------------

-- 1. GIN (Generalized Inverted Index)
-- Perfect for searching inside nested JSONB objects in the clusters table.
CREATE INDEX idx_clusters_centroid_gin ON happiness_clusters USING GIN (centroid_data jsonb_path_ops);
CREATE INDEX idx_clusters_countries_gin ON happiness_clusters USING GIN (countries jsonb_path_ops);

-- 2. BRIN (Block Range Index)
-- Extremely efficient for contiguous blocks of massive data (like our score inside partitions).
CREATE INDEX idx_happiness_data_score_brin ON happiness_data USING BRIN (happiness_score);


CREATE INDEX idx_happiness_data_year_score 
ON happiness_data (year, happiness_score DESC);

CREATE INDEX idx_happiness_valid_scores 
ON happiness_data (happiness_score) 
WHERE happiness_score IS NOT NULL;
