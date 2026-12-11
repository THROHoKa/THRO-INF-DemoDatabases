-- Addresses | Advanced SQL exercises
-- Run Addresses.sql and select the Addresses database.

USE [Addresses];

-- Exercise 01. Count the places of each type.
-- Return: Place type, Places.
-- Write your query here.

-- Exercise 02. Sum street lengths in metres for each street type.
-- Return: Street type, Total metres.
-- Write your query here.

-- Exercise 03. Calculate the average place population per state and display two decimal places.
-- Return: State, Average place population.
-- Write your query here.

-- Exercise 04. Join places to streets using the full place key. Show the street count and average
-- street length by place type.
-- Return: Place type, Streets, Average street length in metres.
-- Write your query here.

-- Exercise 05. Join all three tables and sum street length by state and street type.
-- Return: State, Street type, Total metres.
-- Write your query here.

-- Exercise 06. Sum street lengths per place using both parts of the place key, then average those
-- totals. Include only places with recorded streets.
-- Return: Average street network length in metres.
-- Write your query here.

-- Exercise 07. Count places for every state, including states with zero places, then average the
-- state counts.
-- Return: Average places per state.
-- Write your query here.

-- Exercise 08. List every place with its street count and total street length. Use zeros for
-- places with no recorded streets.
-- Return: State, Place, Streets, Total metres.
-- Write your query here.

-- Exercise 09. List every place and attach its Main Street and length if present. Keep places
-- without Main Street in the result.
-- Return: State, Place, Main Street, Metres.
-- Write your query here.

-- Exercise 10. Use a LEFT JOIN to find states that have no recorded places.
-- Return: State, Government.
-- Write your query here.

-- Exercise 11. Use two EXCEPT operations to find places with all three street names: Main Street,
-- Market Street, and Station Road. Carry both components of the place key through the division.
-- Return: State, Place.
-- Write your query here.

