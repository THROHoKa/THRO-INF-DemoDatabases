-- Worked solutions. Select the Movies demo database and run Movies.sql.
-- Expected output lists every row. NULL marks a missing value.
-- Row order may vary with database collation and where sort values tie.

USE [Movies];

-- Movies | Relational Division
-- Which movies have ALL three required properties?
-- The table uses 'Action' as the property for action movies.
-- No movie in the demo data has Splatter, Sci-Fi, and Action together.

-- Exercise 01. Use relational division with two EXCEPT operations to find movies tagged Splatter,
-- Sci-Fi, and Action. Give the three strings in a VALUES expression in the FROM clause.
-- Return: movie.
WITH MovieList AS (
    SELECT DISTINCT movie FROM movies
),
MissingProperties AS (
    SELECT f.movie, g.Property
    FROM MovieList AS f
    CROSS JOIN (VALUES ('Splatter'), ('Sci-Fi'), ('Action')) AS g(Property)

    EXCEPT

    SELECT movie, property FROM movies
)
SELECT movie FROM MovieList

EXCEPT

SELECT movie FROM MissingProperties
ORDER BY movie;
-- Expected result with the demo data (0 rows)
-- movie
-- No rows.

-- The same pattern with a combination that matches some of the demo data.
-- Exercise 02. Repeat the relational division for Action, Adventure, and Sci-Fi. Use a VALUES
-- expression and two EXCEPT operations.
-- Return: movie.
WITH MovieList AS (
    SELECT DISTINCT movie FROM movies
),
MissingProperties AS (
    SELECT f.movie, g.Property
    FROM MovieList AS f
    CROSS JOIN (VALUES ('Action'), ('Adventure'), ('Sci-Fi')) AS g(Property)

    EXCEPT

    SELECT movie, property FROM movies
)
SELECT movie FROM MovieList

EXCEPT

SELECT movie FROM MissingProperties
ORDER BY movie;
-- Expected result with the demo data (3 rows)
-- movie
-- Dune: Part Two
-- Everything Everywhere All at Once
-- Guardians of the Galaxy Vol. 3

-- Alternative solution for Exercise 02 without CROSS JOIN syntax or a WITH clause.
-- The comma-separated FROM sources pair every movie with every required property.
-- The inner EXCEPT finds missing pairs. The outer EXCEPT removes movies with any missing pair.
SELECT movie FROM movies

EXCEPT

SELECT movie FROM (
    SELECT f.movie, g.Property
    FROM movies AS f, (VALUES ('Action'), ('Adventure'), ('Sci-Fi')) AS g(Property)

    EXCEPT

    SELECT movie, property FROM movies
) AS non_matching_movies;
-- Expected result with the demo data (3 rows, in any order)
-- movie
-- Dune: Part Two
-- Everything Everywhere All at Once
-- Guardians of the Galaxy Vol. 3
