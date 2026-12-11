USE carsserivcedb;
GO


select * from Vehicle;
---REGESTIR USER DATA
INSERT INTO Customer (name, email, phone_number)
VALUES
('Ahmed Mohamed', 'ahmed@gmail.com', '01012345678');

INSERT INTO Vehicle (brand, model, publish_year, vehicle_number, vehicle_character, customer_id)
VALUES
('Toyota', 'Corolla', 2022, 'ABC-1234', 'Sedan', 1);

--- GET Customer Details
SELECT C.name, C.email, C.phone_number,brand, model, V.publish_year, V.vehicle_number, V.vehicle_character FROM CUSTOMER C
JOIN Vehicle V ON V.customer_id = C.customer_id;

-- UPDATE CUSTOMER NAME
UPDATE Customer
SET name = 'Mostafa Mohamed'

WHERE phone_number = '01012345678';


-- UPDATE CUSTOMER EMAIL
UPDATE Customer
SET email = 'mostafa321@gmail.com'
WHERE phone_number = '01012345678';


-- UPDATE CUSTOMER PHONE NUMBER
UPDATE Customer
SET phone_number = '01098765432'
WHERE email = 'mostafa321@gmail.com';


-- UPDATE VEHICLE BRAND
UPDATE Vehicle 
SET brand = 'Hyundai'
FROM Vehicle V
JOIN Customer c ON c.customer_id = v.vehicle_id
WHERE email = 'omar.khaled@example.com'



-- UPDATE VEHICLE MODEL
UPDATE Vehicle
SET model = 'Corolla'
FROM Vehicle V
JOIN Customer c ON c.customer_id = v.customer_id
WHERE email = 'omar.khaled@example.com'

-- UPDATE VEHICLE PUBLISH YEAR
UPDATE Vehicle
SET publish_year = 2024
FROM Vehicle V
JOIN Customer c ON c.customer_id = v.customer_id
WHERE email = 'omar.khaled@example.com'


-- UPDATE VEHICLE NUMBER
UPDATE Vehicle
SET vehicle_number = 'ABC1234'
FROM Vehicle V
JOIN Customer c ON c.customer_id = v.customer_id
WHERE email = 'omar.khaled@example.com'


-- UPDATE VEHICLE CHARACTER
UPDATE Vehicle
SET vehicle_character = 'sd'
FROM Vehicle V
JOIN Customer c ON c.customer_id = v.customer_id
WHERE email = 'omar.khaled@example.com'

