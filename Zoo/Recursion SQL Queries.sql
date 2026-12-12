-- Zoo | Recursion SQL Queries | Worked solution
-- Run Zoo.sql first. Expected output lists every row.

USE [Zoo];

-- Recursive CTE: follow direct and indirect prey from the eagle.
-- The visited node numbers prevent a path from revisiting an animal.
-- Exercise 01. Use a recursive CTE to follow prey from Skye the Golden Eagle. Show depth and the
-- complete path, and prevent an animal from appearing twice on one path.
-- Return: Depth, Animal, Predator to prey.
WITH NumberedAnimals AS (
    SELECT Name, ROW_NUMBER() OVER (ORDER BY Name) AS NodeNumber
    FROM dbo.Animal
),
FoodChain AS (
    SELECT a.Name AS AnimalName, 0 AS Depth,
           CAST(a.Name AS varchar(max)) AS Chain,
           CAST(CONCAT('|', a.NodeNumber, '|') AS varchar(max)) AS Visited
    FROM NumberedAnimals AS a
    WHERE a.Name = 'Skye the Golden Eagle'

    UNION ALL

    SELECT prey.Name, chain.Depth + 1,
           CAST(CONCAT(chain.Chain, ' > ', prey.Name) AS varchar(max)),
           CAST(CONCAT(chain.Visited, prey.NodeNumber, '|') AS varchar(max))
    FROM FoodChain AS chain
    INNER JOIN dbo.Relishes AS r ON r.HunterName = chain.AnimalName
    INNER JOIN NumberedAnimals AS prey ON prey.Name = r.PreyName
    WHERE CHARINDEX(CONCAT('|', prey.NodeNumber, '|'), chain.Visited) = 0
)
SELECT Depth, AnimalName AS [Animal], Chain AS [Predator to prey]
FROM FoodChain
ORDER BY Depth, Chain
OPTION (MAXRECURSION 100);
-- Expected result with the demo data (8 rows)
-- Depth | Animal | Predator to prey
-- 0 | Skye the Golden Eagle | Skye the Golden Eagle
-- 1 | Flick the Rat Snake | Skye the Golden Eagle > Flick the Rat Snake
-- 1 | Pip the Quail | Skye the Golden Eagle > Pip the Quail
-- 2 | Nibbles the Mouse | Skye the Golden Eagle > Flick the Rat Snake > Nibbles the Mouse
-- 2 | Pip the Quail | Skye the Golden Eagle > Flick the Rat Snake > Pip the Quail
-- 2 | Dot the Field Cricket | Skye the Golden Eagle > Pip the Quail > Dot the Field Cricket
-- 3 | Dot the Field Cricket | Skye the Golden Eagle > Flick the Rat Snake > Nibbles the Mouse > Dot the Field Cricket
-- 3 | Dot the Field Cricket | Skye the Golden Eagle > Flick the Rat Snake > Pip the Quail > Dot the Field Cricket
