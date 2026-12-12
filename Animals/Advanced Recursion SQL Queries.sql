-- Animals | Advanced Recursion SQL Queries
-- Run Animals.sql first and run the entire exercise in one batch.

USE [Animals];

-- Exercise 01. Detect a cycle in a food chain.
-- Begin a transaction. If Grasshopper does not already eat Garter Snake,
-- insert that fictional feeding relationship.
-- Start a recursive CTE at Garter Snake with depth zero. For each branch,
-- keep the path and the names already visited on that branch. When the
-- next food repeats a visited name, mark the new row as a cycle and stop
-- extending that branch. Return only the rows that close a cycle, ordered
-- by depth and path.
-- Roll back the transaction on success or error so the table is restored
-- to its state before the exercise. Propagate any execution error.

IF @@TRANCOUNT <> 0
BEGIN
    RAISERROR ('Run this exercise outside an existing transaction.', 16, 1);
    RETURN;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.animal_eats WITH (UPDLOCK, HOLDLOCK)
        WHERE animal = 'Grasshopper' AND eats = 'Garter Snake'
    )
        INSERT INTO dbo.animal_eats (animal, eats) VALUES ('Grasshopper', 'Garter Snake');

    ;WITH FoodChain AS (
        SELECT animal AS Food, 0 AS Depth,
               CAST(animal AS varchar(max)) AS FoodPath,
               CAST(CONCAT('|', animal, '|') AS varchar(max)) AS Visited,
               0 AS IsCycle
        FROM (SELECT DISTINCT animal FROM dbo.animal_eats WHERE animal = 'Garter Snake') AS start

        UNION ALL

        SELECT edge.eats, chain.Depth + 1,
               CAST(CONCAT(chain.FoodPath, ' > ', edge.eats) AS varchar(max)),
               CAST(CONCAT(chain.Visited, edge.eats, '|') AS varchar(max)),
               CASE WHEN CHARINDEX(CONCAT('|', edge.eats, '|'), chain.Visited) > 0 THEN 1 ELSE 0 END
        FROM FoodChain AS chain
        INNER JOIN dbo.animal_eats AS edge ON edge.animal = chain.Food
        WHERE chain.IsCycle = 0
    )
    SELECT Depth, FoodPath AS [Food path], IsCycle AS [Cycle detected]
    FROM FoodChain
    WHERE IsCycle = 1
    ORDER BY Depth, [Food path]
    OPTION (MAXRECURSION 100);

    -- Restore the rows that were present before the exercise.
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;

-- Expected result with the demo data (1 row)
-- Depth | Food path | Cycle detected
-- 3 | Garter Snake > American Bullfrog > Grasshopper > Garter Snake | 1
