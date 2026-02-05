-- Enable PostGIS extension
CREATE EXTENSION IF NOT EXISTS postgis;

-- Verify PostGIS version
SELECT PostGIS_Version();

-- Create helper functions

-- Function to calculate distance in kilometers
CREATE OR REPLACE FUNCTION distance_km(
    loc1 geography,
    loc2 geography
) RETURNS numeric AS $$
BEGIN
    RETURN ST_Distance(loc1, loc2) / 1000;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Function to find workers within radius
CREATE OR REPLACE FUNCTION find_workers_in_radius(
    job_location geography,
    radius_km numeric,
    required_availability text DEFAULT 'AVAILABLE'
) RETURNS TABLE (
    worker_id uuid,
    distance_km numeric
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        wp.id::uuid,
        (ST_Distance(wp.current_location, job_location) / 1000)::numeric
    FROM worker_profiles wp
    INNER JOIN users u ON u.id = wp.user_id
    WHERE
        wp.current_location IS NOT NULL
        AND wp.availability::text = required_availability
        AND u.status = 'ACTIVE'
        AND ST_DWithin(wp.current_location, job_location, radius_km * 1000)
    ORDER BY ST_Distance(wp.current_location, job_location) ASC;
END;
$$ LANGUAGE plpgsql;
