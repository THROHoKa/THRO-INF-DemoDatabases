-- SQL Server setup. Creates the Zoo database if needed and rebuilds its demo tables.
-- Run the entire script in SSMS, Azure Data Studio, or sqlcmd.

USE [master];
GO
IF DB_ID(N'Zoo') IS NULL
    EXEC (N'CREATE DATABASE [Zoo];');
GO
USE [Zoo];
GO
IF DB_NAME() <> N'Zoo'
    THROW 51000, 'This setup must run in the Zoo database.', 1;

SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    -- Drop the certificate link first because Animal and HealthCertificate reference each other.
    EXEC sys.sp_executesql N'
        IF OBJECT_ID(N''dbo.FK_Animal_HealthCertificate'', N''F'') IS NOT NULL
            ALTER TABLE dbo.Animal DROP CONSTRAINT FK_Animal_HealthCertificate;

        DROP TABLE IF EXISTS dbo.Relishes;
        DROP TABLE IF EXISTS dbo.Eats;
        DROP TABLE IF EXISTS dbo.Stable;
        DROP TABLE IF EXISTS dbo.HealthCertificate;
        DROP TABLE IF EXISTS dbo.Animal;
        DROP TABLE IF EXISTS dbo.Food;
        DROP TABLE IF EXISTS dbo.Compound;
        DROP TABLE IF EXISTS dbo.Keeper;
    ';

    CREATE TABLE dbo.Keeper (
        Name varchar(80) NOT NULL,
        CONSTRAINT PK_Keeper PRIMARY KEY (Name)
    );

    CREATE TABLE dbo.Compound (
        Name varchar(80) NOT NULL,
        Size decimal(10, 2) NOT NULL, -- Square metres
        KeeperName varchar(80) NOT NULL,
        CONSTRAINT PK_Compound PRIMARY KEY (Name),
        CONSTRAINT CK_Compound_PositiveSize CHECK (Size > 0),
        CONSTRAINT FK_Compound_Keeper FOREIGN KEY (KeeperName) REFERENCES dbo.Keeper (Name)
    );

    CREATE TABLE dbo.Stable (
        CompoundName varchar(80) NOT NULL,
        StableNumber int NOT NULL,
        CONSTRAINT PK_Stable PRIMARY KEY (CompoundName, StableNumber),
        CONSTRAINT CK_Stable_PositiveNumber CHECK (StableNumber > 0),
        CONSTRAINT FK_Stable_Compound FOREIGN KEY (CompoundName) REFERENCES dbo.Compound (Name)
    );

    CREATE TABLE dbo.Animal (
        Name varchar(80) NOT NULL,
        Birthday date NOT NULL,
        CompoundName varchar(80) NOT NULL, -- Lives In
        HealthCertificateID int NULL,
        CONSTRAINT PK_Animal PRIMARY KEY (Name),
        CONSTRAINT FK_Animal_Compound FOREIGN KEY (CompoundName) REFERENCES dbo.Compound (Name)
    );

    CREATE TABLE dbo.HealthCertificate (
        CertID int NOT NULL,
        CreatedOn date NOT NULL,
        AnimalName varchar(80) NOT NULL,
        CONSTRAINT PK_HealthCertificate PRIMARY KEY (CertID),
        CONSTRAINT UQ_HealthCertificate_Animal UNIQUE (AnimalName),
        CONSTRAINT FK_HealthCertificate_Animal FOREIGN KEY (AnimalName) REFERENCES dbo.Animal (Name)
    );

    ALTER TABLE dbo.Animal
        ADD CONSTRAINT FK_Animal_HealthCertificate
        FOREIGN KEY (HealthCertificateID) REFERENCES dbo.HealthCertificate (CertID)
        ON DELETE SET NULL;

    -- Enter a certificate through HealthCertificate. Maintain the stored reference on Animal.
    EXEC sys.sp_executesql N'
        CREATE TRIGGER dbo.TR_HealthCertificate_UpdateAnimal
        ON dbo.HealthCertificate
        AFTER INSERT, UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            UPDATE a
            SET HealthCertificateID = h.CertID
            FROM dbo.Animal AS a
            INNER JOIN (
                SELECT AnimalName FROM inserted
                UNION
                SELECT AnimalName FROM deleted
            ) AS affected ON affected.AnimalName = a.Name
            LEFT JOIN dbo.HealthCertificate AS h ON h.AnimalName = a.Name;
        END;
    ';

    -- The nullable ID on Animal must always agree with the certificate's owner.
    EXEC sys.sp_executesql N'
        CREATE TRIGGER dbo.TR_Animal_CheckHealthCertificate
        ON dbo.Animal
        AFTER INSERT, UPDATE
        AS
        BEGIN
            SET NOCOUNT ON;

            IF EXISTS (
                SELECT 1
                FROM inserted AS a
                LEFT JOIN dbo.HealthCertificate AS h ON h.AnimalName = a.Name
                WHERE a.HealthCertificateID <> h.CertID
                   OR (a.HealthCertificateID IS NULL AND h.CertID IS NOT NULL)
                   OR (a.HealthCertificateID IS NOT NULL AND h.CertID IS NULL)
            )
                THROW 51001, ''Assign health certificates through HealthCertificate.'', 1;
        END;
    ';

    CREATE TABLE dbo.Food (
        Name varchar(80) NOT NULL,
        Category varchar(40) NOT NULL,
        CONSTRAINT PK_Food PRIMARY KEY (Name)
    );

    CREATE TABLE dbo.Eats (
        AnimalName varchar(80) NOT NULL,
        FoodName varchar(80) NOT NULL,
        CONSTRAINT PK_Eats PRIMARY KEY (AnimalName, FoodName),
        CONSTRAINT FK_Eats_Animal FOREIGN KEY (AnimalName) REFERENCES dbo.Animal (Name),
        CONSTRAINT FK_Eats_Food FOREIGN KEY (FoodName) REFERENCES dbo.Food (Name)
    );

    CREATE TABLE dbo.Relishes (
        HunterName varchar(80) NOT NULL,
        PreyName varchar(80) NOT NULL,
        CONSTRAINT PK_Relishes PRIMARY KEY (HunterName, PreyName),
        CONSTRAINT FK_Relishes_Hunter FOREIGN KEY (HunterName) REFERENCES dbo.Animal (Name),
        CONSTRAINT FK_Relishes_Prey FOREIGN KEY (PreyName) REFERENCES dbo.Animal (Name),
        CONSTRAINT CK_Relishes_DifferentAnimals CHECK (HunterName <> PreyName)
    );

    INSERT INTO dbo.Keeper (Name) VALUES
        ('Avery Brooks'), ('Robin Chen'), ('Morgan Reed'), ('Jordan Patel'),
        ('Taylor Ellis'), ('Casey Shaw'), ('Sam Carter');

    INSERT INTO dbo.Compound (Name, Size, KeeperName) VALUES
        ('Savannah', 1800.00, 'Avery Brooks'),
        ('Grassland Paddock', 1500.00, 'Avery Brooks'),
        ('Bird House', 420.00, 'Robin Chen'),
        ('Nocturnal House', 220.00, 'Robin Chen'),
        ('Primate House', 580.00, 'Morgan Reed'),
        ('Reptile House', 310.00, 'Jordan Patel'),
        ('Pony Yard', 1100.00, 'Taylor Ellis'),
        ('Wetlands', 950.00, 'Casey Shaw'),
        ('Meadow Reserve', 750.00, 'Casey Shaw');

    INSERT INTO dbo.Stable (CompoundName, StableNumber) VALUES
        ('Grassland Paddock', 1), ('Grassland Paddock', 2),
        ('Bird House', 1), ('Bird House', 2),
        ('Primate House', 1), ('Primate House', 2), ('Primate House', 3),
        ('Reptile House', 1),
        ('Pony Yard', 1), ('Pony Yard', 2), ('Pony Yard', 3);

    INSERT INTO dbo.Animal (Name, Birthday, CompoundName) VALUES
        ('Atlas the Lion', '20170614', 'Savannah'),
        ('Pearl the Lion', '20190427', 'Savannah'),
        ('Milo the Meerkat', '20210303', 'Savannah'),
        ('Maple the Zebra', '20200604', 'Grassland Paddock'),
        ('Fern the Antelope', '20210924', 'Grassland Paddock'),
        ('Skye the Golden Eagle', '20180408', 'Bird House'),
        ('Echo the Barn Owl', '20210417', 'Bird House'),
        ('Pip the Quail', '20240910', 'Bird House'),
        ('Nibbles the Mouse', '20250320', 'Nocturnal House'),
        ('Soot the Rat', '20241201', 'Nocturnal House'),
        ('Dot the Field Cricket', '20260512', 'Nocturnal House'),
        ('Olive the Capuchin', '20190803', 'Primate House'),
        ('Fig the Capuchin', '20220811', 'Primate House'),
        ('Flick the Rat Snake', '20200714', 'Reptile House'),
        ('Jade the Gecko', '20230622', 'Reptile House'),
        ('Moss the Tortoise', '20060414', 'Reptile House'),
        ('Willow the Pony', '20160402', 'Pony Yard'),
        ('Clover the Pony', '20170411', 'Pony Yard'),
        ('Bramble the Rabbit', '20230328', 'Pony Yard'),
        ('Brook the Otter', '20200516', 'Wetlands'),
        ('Reed the Heron', '20220428', 'Wetlands'),
        ('Ripple the Perch', '20230723', 'Wetlands'),
        ('Ginger the Red Deer', '20210508', 'Meadow Reserve'),
        ('Hopper the Hare', '20230518', 'Meadow Reserve');

    INSERT INTO dbo.HealthCertificate (CertID, CreatedOn, AnimalName) VALUES
        (101, '20260112', 'Atlas the Lion'),
        (102, '20260208', 'Maple the Zebra'),
        (103, '20260302', 'Skye the Golden Eagle'),
        (104, '20260302', 'Echo the Barn Owl'),
        (105, '20260504', 'Olive the Capuchin'),
        (106, '20260520', 'Flick the Rat Snake'),
        (107, '20260612', 'Willow the Pony'),
        (108, '20260612', 'Clover the Pony'),
        (109, '20260808', 'Brook the Otter'),
        (110, '20260909', 'Ginger the Red Deer');

    INSERT INTO dbo.Food (Name, Category) VALUES
        ('Apple', 'Produce'), ('Carrot', 'Produce'), ('Banana', 'Produce'),
        ('Leafy Greens', 'Produce'), ('Hay', 'Forage'), ('Grass', 'Forage'),
        ('Oats', 'Grain'), ('Seeds', 'Grain'), ('Beef', 'Meat'), ('Quail', 'Meat'),
        ('Mouse', 'Meat'), ('Freshwater Fish', 'Fish'), ('Cricket', 'Invertebrate'),
        ('Mealworm', 'Invertebrate'), ('Seaweed', 'Aquatic Plant');

    -- Recorded food preferences. An animal may have no recorded preference yet.
    INSERT INTO dbo.Eats (AnimalName, FoodName) VALUES
        ('Atlas the Lion', 'Beef'), ('Pearl the Lion', 'Beef'),
        ('Milo the Meerkat', 'Cricket'), ('Milo the Meerkat', 'Mealworm'),
        ('Maple the Zebra', 'Hay'), ('Maple the Zebra', 'Grass'),
        ('Fern the Antelope', 'Grass'), ('Fern the Antelope', 'Hay'),
        ('Skye the Golden Eagle', 'Quail'), ('Skye the Golden Eagle', 'Mouse'),
        ('Echo the Barn Owl', 'Mouse'),
        ('Pip the Quail', 'Seeds'), ('Pip the Quail', 'Mealworm'),
        ('Nibbles the Mouse', 'Seeds'), ('Nibbles the Mouse', 'Cricket'),
        ('Soot the Rat', 'Oats'), ('Soot the Rat', 'Cricket'),
        ('Dot the Field Cricket', 'Leafy Greens'),
        ('Olive the Capuchin', 'Apple'), ('Olive the Capuchin', 'Banana'),
        ('Olive the Capuchin', 'Mealworm'),
        ('Fig the Capuchin', 'Apple'), ('Fig the Capuchin', 'Banana'),
        ('Flick the Rat Snake', 'Mouse'), ('Flick the Rat Snake', 'Quail'),
        ('Jade the Gecko', 'Cricket'), ('Jade the Gecko', 'Mealworm'),
        ('Moss the Tortoise', 'Leafy Greens'), ('Moss the Tortoise', 'Carrot'),
        ('Willow the Pony', 'Hay'), ('Willow the Pony', 'Apple'),
        ('Willow the Pony', 'Carrot'), ('Willow the Pony', 'Oats'),
        ('Clover the Pony', 'Hay'), ('Clover the Pony', 'Apple'),
        ('Clover the Pony', 'Carrot'),
        ('Bramble the Rabbit', 'Hay'), ('Bramble the Rabbit', 'Carrot'),
        ('Brook the Otter', 'Freshwater Fish'), ('Reed the Heron', 'Freshwater Fish'),
        ('Ripple the Perch', 'Mealworm'),
        ('Ginger the Red Deer', 'Grass'), ('Ginger the Red Deer', 'Apple');

    -- Example predator-prey relationships for querying, independent of feeding records.
    INSERT INTO dbo.Relishes (HunterName, PreyName) VALUES
        ('Atlas the Lion', 'Maple the Zebra'),
        ('Atlas the Lion', 'Fern the Antelope'),
        ('Pearl the Lion', 'Fern the Antelope'),
        ('Skye the Golden Eagle', 'Flick the Rat Snake'),
        ('Skye the Golden Eagle', 'Pip the Quail'),
        ('Flick the Rat Snake', 'Nibbles the Mouse'),
        ('Flick the Rat Snake', 'Pip the Quail'),
        ('Nibbles the Mouse', 'Dot the Field Cricket'),
        ('Pip the Quail', 'Dot the Field Cricket'),
        ('Echo the Barn Owl', 'Nibbles the Mouse'),
        ('Echo the Barn Owl', 'Soot the Rat'),
        ('Soot the Rat', 'Dot the Field Cricket'),
        ('Milo the Meerkat', 'Dot the Field Cricket'),
        ('Jade the Gecko', 'Dot the Field Cricket'),
        ('Brook the Otter', 'Ripple the Perch'),
        ('Reed the Heron', 'Ripple the Perch');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

