-- Flights | Advanced SQL Queries
-- Run Flights.sql first. All departure and arrival times are UTC.
-- Expected output lists every row. Prices are in EUR.

USE [Flights];

-- Exercise 01. Find scheduled Munich-to-New York itineraries departing on 10 April 2027 UTC.
-- Allow at most three flights, 45 to 360 minutes between flights and no repeated
-- city. Use relational division to find free seats that have all properties in
-- requested_booking_properties. Every leg must offer at least one such seat.
-- Return each itinerary once with flight numbers, route, departure, arrival,
-- flying minutes and elapsed minutes. Sort by arrival and flight numbers.
WITH AvailableSeats AS (
    SELECT s.flight, s.id, s.price
    FROM dbo.seats AS s
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.bookings AS b
        WHERE b.flight = s.flight AND b.seat = s.id
    )
),
RequiredProperties AS (
    SELECT property FROM dbo.requested_booking_properties
),
MissingProperties AS (
    SELECT s.flight, s.id, r.property
    FROM AvailableSeats AS s
    CROSS JOIN RequiredProperties AS r

    EXCEPT

    SELECT p.flight, p.seat, p.property
    FROM dbo.bookingProperty AS p
),
MatchingSeats AS (
    SELECT flight, id FROM AvailableSeats

    EXCEPT

    SELECT flight, id FROM MissingProperties
),
EligibleFlights AS (
    SELECT f.*
    FROM dbo.flights AS f
    WHERE EXISTS (SELECT 1 FROM MatchingSeats AS m WHERE m.flight = f.no)
),
Routes AS (
    SELECT f.destination, 1 AS Legs, f.departure_time AS Departure, f.arrival_time AS Arrival,
           DATEDIFF(MINUTE, f.departure_time, f.arrival_time) AS FlyingMinutes,
           CAST(CONCAT(f.start, ' > ', f.destination) AS varchar(max)) AS RouteText,
           CAST(f.no AS varchar(max)) AS FlightNumbers,
           CAST(CONCAT('|', f.start, '|', f.destination, '|') AS varchar(max)) AS Visited
    FROM EligibleFlights AS f
    WHERE f.start = 'Munich'
      AND f.departure_time >= '2027-04-10T00:00:00'
      AND f.departure_time < '2027-04-11T00:00:00'

    UNION ALL

    SELECT f.destination, r.Legs + 1, r.Departure, f.arrival_time,
           r.FlyingMinutes + DATEDIFF(MINUTE, f.departure_time, f.arrival_time),
           CAST(CONCAT(r.RouteText, ' > ', f.destination) AS varchar(max)),
           CAST(CONCAT(r.FlightNumbers, ' > ', f.no) AS varchar(max)),
           CAST(CONCAT(r.Visited, f.destination, '|') AS varchar(max))
    FROM Routes AS r
    INNER JOIN EligibleFlights AS f
        ON f.start = r.destination
       AND f.departure_time >= DATEADD(MINUTE, 45, r.Arrival)
       AND f.departure_time <= DATEADD(MINUTE, 360, r.Arrival)
    WHERE r.Legs < 3
      AND CHARINDEX(CONCAT('|', f.destination, '|'), r.Visited) = 0
      AND r.destination <> 'New York'
)
SELECT FlightNumbers AS [Flights], RouteText AS [Route], Departure, Arrival,
       FlyingMinutes AS [Flying minutes],
       DATEDIFF(MINUTE, Departure, Arrival) AS [Elapsed minutes]
FROM Routes
WHERE destination = 'New York'
ORDER BY Arrival, FlightNumbers
OPTION (MAXRECURSION 100);
-- Expected result with the demo data (5 rows)
-- Flights | Route | Departure | Arrival | Flying minutes | Elapsed minutes
-- 1 > 5 | Munich > Berlin > New York | 2027-04-10T06:00:00 | 2027-04-10T17:20:00 | 590 | 680
-- 3 > 10 | Munich > London > New York | 2027-04-10T07:15:00 | 2027-04-10T18:50:00 | 625 | 695
-- 3 > 12 > 13 | Munich > London > Lisbon > New York | 2027-04-10T07:15:00 | 2027-04-10T22:05:00 | 750 | 890
-- 2 > 8 > 17 | Munich > Amsterdam > Toronto > New York | 2027-04-10T06:20:00 | 2027-04-10T23:20:00 | 685 | 1020
-- 3 > 11 > 17 | Munich > London > Toronto > New York | 2027-04-10T07:15:00 | 2027-04-10T23:20:00 | 710 | 965

-- Exercise 02. Use the same Munich-to-New York travel rules with a new request: a row 2
-- aisle seat with a vegetarian meal on every flight. Put these three properties
-- in an inline VALUES list and use division. Choose the cheapest eligible
-- seat on each flight, breaking price ties with the smaller seat ID. Return
-- flight numbers, route, arrival, total fare in EUR and a booking plan listing
-- flight/seat pairs. Sort by total fare, arrival and flight numbers.
WITH AvailableSeats AS (
    SELECT s.flight, s.id, s.price
    FROM dbo.seats AS s
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.bookings AS b
        WHERE b.flight = s.flight AND b.seat = s.id
    )
),
RequiredProperties AS (
    SELECT property
    FROM (VALUES ('row 2'), ('aisle'), ('vegetarian')) AS requirements(property)
),
MissingProperties AS (
    SELECT s.flight, s.id, r.property
    FROM AvailableSeats AS s
    CROSS JOIN RequiredProperties AS r

    EXCEPT

    SELECT p.flight, p.seat, p.property
    FROM dbo.bookingProperty AS p
),
MatchingSeats AS (
    SELECT flight, id FROM AvailableSeats

    EXCEPT

    SELECT flight, id FROM MissingProperties
),
RankedSeats AS (
    SELECT s.flight, s.id, s.price,
           ROW_NUMBER() OVER (PARTITION BY s.flight ORDER BY s.price, s.id) AS SeatRank
    FROM AvailableSeats AS s
    INNER JOIN MatchingSeats AS m ON m.flight = s.flight AND m.id = s.id
),
EligibleFlights AS (
    SELECT f.*, s.id, s.price
    FROM dbo.flights AS f
    INNER JOIN RankedSeats AS s ON s.flight = f.no
    WHERE s.SeatRank = 1
),
Routes AS (
    SELECT f.destination, 1 AS Legs, f.departure_time AS Departure, f.arrival_time AS Arrival,
           DATEDIFF(MINUTE, f.departure_time, f.arrival_time) AS FlyingMinutes,
           CAST(CONCAT(f.start, ' > ', f.destination) AS varchar(max)) AS RouteText,
           CAST(f.no AS varchar(max)) AS FlightNumbers,
           CAST(CONCAT('|', f.start, '|', f.destination, '|') AS varchar(max)) AS Visited,
           CAST(f.price AS decimal(12,2)) AS TotalFare,
           CAST(CONCAT(f.no, '/', f.id) AS varchar(max)) AS SeatPlan
    FROM EligibleFlights AS f
    WHERE f.start = 'Munich'
      AND f.departure_time >= '2027-04-10T00:00:00'
      AND f.departure_time < '2027-04-11T00:00:00'

    UNION ALL

    SELECT f.destination, r.Legs + 1, r.Departure, f.arrival_time,
           r.FlyingMinutes + DATEDIFF(MINUTE, f.departure_time, f.arrival_time),
           CAST(CONCAT(r.RouteText, ' > ', f.destination) AS varchar(max)),
           CAST(CONCAT(r.FlightNumbers, ' > ', f.no) AS varchar(max)),
           CAST(CONCAT(r.Visited, f.destination, '|') AS varchar(max)),
           CAST(r.TotalFare + f.price AS decimal(12,2)),
           CAST(CONCAT(r.SeatPlan, ' > ', f.no, '/', f.id) AS varchar(max))
    FROM Routes AS r
    INNER JOIN EligibleFlights AS f
        ON f.start = r.destination
       AND f.departure_time >= DATEADD(MINUTE, 45, r.Arrival)
       AND f.departure_time <= DATEADD(MINUTE, 360, r.Arrival)
    WHERE r.Legs < 3
      AND CHARINDEX(CONCAT('|', f.destination, '|'), r.Visited) = 0
      AND r.destination <> 'New York'
)
SELECT FlightNumbers AS [Flights], RouteText AS [Route], Arrival,
       TotalFare AS [Total fare EUR], SeatPlan AS [Booking plan]
FROM Routes
WHERE destination = 'New York'
ORDER BY TotalFare, Arrival, FlightNumbers
OPTION (MAXRECURSION 100);
-- Expected result with the demo data (7 rows)
-- Flights | Route | Arrival | Total fare EUR | Booking plan
-- 2 > 7 | Munich > Amsterdam > New York | 2027-04-10T18:55:00 | 545.00 | 2/22 > 7/23
-- 1 > 5 | Munich > Berlin > New York | 2027-04-10T17:20:00 | 555.00 | 1/22 > 5/22
-- 3 > 10 | Munich > London > New York | 2027-04-10T18:50:00 | 557.50 | 3/22 > 10/23
-- 1 > 6 > 7 | Munich > Berlin > Amsterdam > New York | 2027-04-10T18:55:00 | 687.50 | 1/22 > 6/23 > 7/23
-- 2 > 8 > 17 | Munich > Amsterdam > Toronto > New York | 2027-04-10T23:20:00 | 732.50 | 2/22 > 8/22 > 17/22
-- 3 > 11 > 17 | Munich > London > Toronto > New York | 2027-04-10T23:20:00 | 745.00 | 3/22 > 11/22 > 17/22
-- 3 > 12 > 13 | Munich > London > Lisbon > New York | 2027-04-10T22:05:00 | 750.00 | 3/22 > 12/22 > 13/23
