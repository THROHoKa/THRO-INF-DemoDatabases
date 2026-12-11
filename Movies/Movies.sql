-- Simple example Division with movies
-- SQL Server: rebuild the table in the current database.
-- Source: IMDb Non-Commercial Datasets, snapshot 2026-12-11.
-- https://developer.imdb.com/non-commercial-datasets/
-- Feature films first released 2021-12-11 through 2026-12-11.
-- At least 50,000 votes. Ordered by rating, then by number of votes.
-- Properties include IMDb genres and selected thematic labels.
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    EXEC sys.sp_executesql N'DROP TABLE IF EXISTS movies;';
    CREATE TABLE movies (
        movie nvarchar(200),
        property varchar(30)
    );

    -- Original lecture examples
    INSERT INTO movies (movie, property) VALUES
        ('Die Hard',	'Action'),
        ('Die Hard',	'Christmas'),
        ('They Live',	'Sci-Fi'),
        ('They Live',	'Trash'),
        ('They Live',	'Horror'),
        ('Kin-dza-dza!','Sci-Fi'),
        ('Kin-dza-dza!','Trash'),
        ('Dead Snow',	'Trash'),
        ('Dead Snow',	'Splatter');

    INSERT INTO movies (movie, property) VALUES
    -- 1. tt28089784 (2026, IMDb 8.7)
        (N'Punjab ''95', 'Biography'),
        (N'Punjab ''95', 'Crime'),
        (N'Punjab ''95', 'Drama'),
    -- 2. tt45368240 (2026, IMDb 8.7)
        (N'You Can See Everything', 'Biography'),
        (N'You Can See Everything', 'Comedy'),
        (N'You Can See Everything', 'Crime'),
        (N'You Can See Everything', 'Documentary'),
    -- 3. tt23849204 (2023, IMDb 8.6)
        (N'12th Fail', 'Biography'),
        (N'12th Fail', 'Drama'),
    -- 4. tt9263550 (2022, IMDb 8.6)
        (N'Rocketry: The Nambi Effect', 'Biography'),
        (N'Rocketry: The Nambi Effect', 'Drama'),
    -- 5. tt9362722 (2023, IMDb 8.5)
        (N'Spider-Man: Across the Spider-Verse', 'Action'),
        (N'Spider-Man: Across the Spider-Verse', 'Adventure'),
        (N'Spider-Man: Across the Spider-Verse', 'Animation'),
    -- 6. tt20850406 (2022, IMDb 8.5)
        (N'Sita Ramam', 'Action'),
        (N'Sita Ramam', 'Drama'),
        (N'Sita Ramam', 'Musical'),
    -- 7. tt24082438 (2023, IMDb 8.5)
        (N'20 Days in Mariupol', 'Documentary'),
        (N'20 Days in Mariupol', 'War'),
    -- 8. tt15239678 (2024, IMDb 8.4)
        (N'Dune: Part Two', 'Action'),
        (N'Dune: Part Two', 'Adventure'),
        (N'Dune: Part Two', 'Drama'),
        (N'Dune: Part Two', 'Sci-Fi'),
    -- 9. tt10811166 (2022, IMDb 8.4)
        (N'The Kashmir Files', 'Drama'),
        (N'The Kashmir Files', 'History'),
    -- 10. tt33764258 (2026, IMDb 8.3)
        (N'The Odyssey', 'Action'),
        (N'The Odyssey', 'Adventure'),
        (N'The Odyssey', 'Drama'),
        (N'The Odyssey', 'Mythology'),
    -- 11. tt9179430 (2022, IMDb 8.3)
        (N'Vikram', 'Action'),
        (N'Vikram', 'Crime'),
        (N'Vikram', 'Mystery'),
    -- 12. tt32820897 (2025, IMDb 8.3)
        (N'Demon Slayer: Kimetsu No Yaiba Infinity Castle', 'Action'),
        (N'Demon Slayer: Kimetsu No Yaiba Infinity Castle', 'Adventure'),
        (N'Demon Slayer: Kimetsu No Yaiba Infinity Castle', 'Animation'),
        (N'Demon Slayer: Kimetsu No Yaiba Infinity Castle', 'Anime'),
    -- 13. tt26548265 (2024, IMDb 8.3)
        (N'Maharaja', 'Action'),
        (N'Maharaja', 'Crime'),
        (N'Maharaja', 'Drama'),
    -- 14. tt31514146 (2025, IMDb 8.3)
        (N'I Swear', 'Biography'),
        (N'I Swear', 'Drama'),
    -- 15. tt30472557 (2025, IMDb 8.3)
        (N'Chainsaw Man - The Movie: Reze Arc', 'Action'),
        (N'Chainsaw Man - The Movie: Reze Arc', 'Adventure'),
        (N'Chainsaw Man - The Movie: Reze Arc', 'Animation'),
        (N'Chainsaw Man - The Movie: Reze Arc', 'Anime'),
    -- 16. tt21626284 (2023, IMDb 8.3)
        (N'Lost Ladies', 'Comedy'),
        (N'Lost Ladies', 'Drama'),
    -- 17. tt15398776 (2023, IMDb 8.2)
        (N'Oppenheimer', 'Biography'),
        (N'Oppenheimer', 'Drama'),
        (N'Oppenheimer', 'History'),
    -- 18. tt1745960 (2022, IMDb 8.2)
        (N'Top Gun: Maverick', 'Action'),
        (N'Top Gun: Maverick', 'Drama'),
        (N'Top Gun: Maverick', 'Aviation'),
    -- 19. tt12042730 (2026, IMDb 8.2)
        (N'Project Hail Mary', 'Adventure'),
        (N'Project Hail Mary', 'Comedy'),
        (N'Project Hail Mary', 'Sci-Fi'),
    -- 20. tt10698680 (2022, IMDb 8.2)
        (N'K.G.F: Chapter 2', 'Action'),
        (N'K.G.F: Chapter 2', 'Crime'),
        (N'K.G.F: Chapter 2', 'Drama'),
    -- 21. tt33014583 (2025, IMDb 8.2)
        (N'Dhurandhar', 'Action'),
        (N'Dhurandhar', 'Crime'),
        (N'Dhurandhar', 'Thriller'),
    -- 22. tt39139925 (2026, IMDb 8.2)
        (N'Dhurandhar: The Revenge', 'Action'),
        (N'Dhurandhar: The Revenge', 'Crime'),
        (N'Dhurandhar: The Revenge', 'Thriller'),
    -- 23. tt30953759 (2024, IMDb 8.2)
        (N'No Other Land', 'Documentary'),
        (N'No Other Land', 'Human Rights'),
    -- 24. tt15501640 (2022, IMDb 8.2)
        (N'Drishyam 2', 'Crime'),
        (N'Drishyam 2', 'Drama'),
        (N'Drishyam 2', 'Mystery'),
    -- 25. tt10872600 (2021, IMDb 8.1)
        (N'Spider-Man: No Way Home', 'Action'),
        (N'Spider-Man: No Way Home', 'Adventure'),
        (N'Spider-Man: No Way Home', 'Fantasy'),
        (N'Spider-Man: No Way Home', 'Superhero'),
    -- 26. tt29623480 (2024, IMDb 8.1)
        (N'The Wild Robot', 'Adventure'),
        (N'The Wild Robot', 'Animation'),
        (N'The Wild Robot', 'Family'),
        (N'The Wild Robot', 'Sci-Fi'),
    -- 27. tt14961016 (2024, IMDb 8.1)
        (N'I''m Still Here', 'Biography'),
        (N'I''m Still Here', 'Drama'),
        (N'I''m Still Here', 'History'),
    -- 28. tt15327088 (2022, IMDb 8.1)
        (N'Kantara', 'Action'),
        (N'Kantara', 'Adventure'),
        (N'Kantara', 'Drama'),
    -- 29. tt26439764 (2025, IMDb 8.1)
        (N'Kantara: A Legend - Chapter 1', 'Action'),
        (N'Kantara: A Legend - Chapter 1', 'Adventure'),
        (N'Kantara: A Legend - Chapter 1', 'Drama'),
    -- 30. tt6791350 (2023, IMDb 7.9)
        (N'Guardians of the Galaxy Vol. 3', 'Action'),
        (N'Guardians of the Galaxy Vol. 3', 'Adventure'),
        (N'Guardians of the Galaxy Vol. 3', 'Comedy'),
        (N'Guardians of the Galaxy Vol. 3', 'Sci-Fi'),
        (N'Guardians of the Galaxy Vol. 3', 'Superhero'),
    -- 31. tt14849194 (2023, IMDb 7.9)
        (N'The Holdovers', 'Comedy'),
        (N'The Holdovers', 'Drama'),
    -- 32. tt3915174 (2022, IMDb 7.9)
        (N'Puss in Boots: The Last Wish', 'Action'),
        (N'Puss in Boots: The Last Wish', 'Adventure'),
        (N'Puss in Boots: The Last Wish', 'Animation'),
    -- 33. tt27503384 (2023, IMDb 7.9)
        (N'Perfect Days', 'Drama'),
        (N'Perfect Days', 'Slice of Life'),
    -- 34. tt1877830 (2022, IMDb 7.8)
        (N'The Batman', 'Action'),
        (N'The Batman', 'Crime'),
        (N'The Batman', 'Mystery'),
        (N'The Batman', 'Superhero'),
    -- 35. tt37287335 (2025, IMDb 7.8)
        (N'Obsession', 'Fantasy'),
        (N'Obsession', 'Horror'),
        (N'Obsession', 'Thriller'),
    -- 36. tt22084616 (2026, IMDb 7.8)
        (N'Spider-Man: Brand New Day', 'Action'),
        (N'Spider-Man: Brand New Day', 'Adventure'),
        (N'Spider-Man: Brand New Day', 'Superhero'),
    -- 37. tt1016150 (2022, IMDb 7.8)
        (N'All Quiet on the Western Front', 'Drama'),
        (N'All Quiet on the Western Front', 'War'),
    -- 38. tt8178634 (2022, IMDb 7.8)
        (N'RRR', 'Action'),
        (N'RRR', 'Adventure'),
        (N'RRR', 'Drama'),
    -- 39. tt13238346 (2023, IMDb 7.8)
        (N'Past Lives', 'Drama'),
        (N'Past Lives', 'Romance'),
    -- 40. tt16277242 (2023, IMDb 7.8)
        (N'Society of the Snow', 'Adventure'),
        (N'Society of the Snow', 'Biography'),
        (N'Society of the Snow', 'Drama'),
    -- 41. tt4772188 (2024, IMDb 7.8)
        (N'Flow', 'Adventure'),
        (N'Flow', 'Animation'),
        (N'Flow', 'Family'),
    -- 42. tt14905854 (2025, IMDb 7.8)
        (N'Hamnet', 'Biography'),
        (N'Hamnet', 'Drama'),
        (N'Hamnet', 'History'),
    -- 43. tt12262116 (2022, IMDb 7.8)
        (N'Thirteen Lives', 'Biography'),
        (N'Thirteen Lives', 'Drama'),
        (N'Thirteen Lives', 'Thriller'),
    -- 44. tt14331144 (2021, IMDb 7.8)
        (N'Jujutsu Kaisen 0', 'Action'),
        (N'Jujutsu Kaisen 0', 'Animation'),
        (N'Jujutsu Kaisen 0', 'Fantasy'),
        (N'Jujutsu Kaisen 0', 'Anime'),
    -- 45. tt10083340 (2022, IMDb 7.8)
        (N'Gangubai Kathiawadi', 'Biography'),
        (N'Gangubai Kathiawadi', 'Crime'),
        (N'Gangubai Kathiawadi', 'Drama'),
    -- 46. tt13664684 (2022, IMDb 7.8)
        (N'Karthikeya 2', 'Action'),
        (N'Karthikeya 2', 'Adventure'),
        (N'Karthikeya 2', 'Fantasy'),
    -- 47. tt9660502 (2022, IMDb 7.8)
        (N'Close', 'Drama'),
        (N'Close', 'Coming of Age'),
    -- 48. tt6710474 (2022, IMDb 7.7)
        (N'Everything Everywhere All at Once', 'Action'),
        (N'Everything Everywhere All at Once', 'Adventure'),
        (N'Everything Everywhere All at Once', 'Comedy'),
        (N'Everything Everywhere All at Once', 'Sci-Fi'),
    -- 49. tt14230458 (2023, IMDb 7.7)
        (N'Poor Things', 'Comedy'),
        (N'Poor Things', 'Drama'),
        (N'Poor Things', 'Romance'),
    -- 50. tt26743210 (2025, IMDb 7.7)
        (N'How to Train Your Dragon', 'Action'),
        (N'How to Train Your Dragon', 'Adventure'),
        (N'How to Train Your Dragon', 'Comedy');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
