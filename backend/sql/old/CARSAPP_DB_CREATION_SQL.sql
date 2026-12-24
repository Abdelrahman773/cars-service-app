CREATE DATABASE carsserivcedb;
GO

USE carsserivcedb;
GO

CREATE TABLE Customer (
    customer_id   INT IDENTITY(1,1) PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(150) UNIQUE,
    phone_number  VARCHAR(20)  UNIQUE
);
ALTER TABLE Customer
ADD password_hash VARCHAR(255) NOT NULL DEFAULT '';

GO

CREATE TABLE Vehicle (
    vehicle_id        INT IDENTITY(1,1) PRIMARY KEY,
    brand             VARCHAR(50),
    model             VARCHAR(50),
    publish_year      INT,
    vehicle_number    VARCHAR(30) UNIQUE,
    vehicle_character VARCHAR(50),
    customer_id       INT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
);
GO

CREATE TABLE Service_Category (
    Category_id INT IDENTITY(1,1) PRIMARY KEY,
    Company_name VARCHAR(50) NOT NULL
);
GO

CREATE TABLE Service_Provider (
    Provider_id INT IDENTITY(1,1) PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    service_address VARCHAR(50) NOT NULL,
    category_id INT NOT NULL,
    FOREIGN KEY (category_id) REFERENCES Service_Category(Category_id)
);


ALTER TABLE Service_Provider
ADD
    email VARCHAR(255) NOT NULL DEFAULT '',
    password_hash VARCHAR(255) NOT NULL DEFAULT '';


ALTER TABLE Service_Provider
ADD account_status VARCHAR(20) NOT NULL
    CONSTRAINT AccountStatus DEFAULT 'Pending';
GO

ALTER TABLE Service_Provider
ADD CONSTRAINT contraint_check
CHECK (account_status IN ('Pending', 'Active', 'Rejected', 'Suspended'));


CREATE TABLE Service_Center  (
    center_id INT IDENTITY(1,1) PRIMARY KEY,
    center_name VARCHAR(100) NOT NULL,
    contact_info VARCHAR(20) NOT NULL,
    locations VARCHAR(50) NOT NULL,
    provider_id INT NOT NULL,
    FOREIGN KEY (provider_id) REFERENCES Service_Provider(Provider_id)
);
CREATE TABLE Location  (
    street VARCHAR(100) NOT NULL,
    unit_number INT NOT NULL,
    City VARCHAR(20) NOT NULL,
    area VARCHAR(30) NOT NULL,
    center_id INT NOT NULL,
    FOREIGN KEY (center_id) REFERENCES Service_Center(center_id)
);

CREATE TABLE Mechanic (
    mechanic_id    INT IDENTITY(1,1) PRIMARY KEY,
    mechanic_name           NVARCHAR(100) NOT NULL,
    specialization NVARCHAR(100),
    national_id    VARCHAR(30) NOT NULL UNIQUE,
    mechanic_address VARCHAR(255),
    center_id      INT NOT NULL,
    FOREIGN KEY (center_id) REFERENCES Service_Center(center_id)
);


CREATE TABLE Service (
    service_id   INT IDENTITY(1,1) PRIMARY KEY,
    name         NVARCHAR(100) NOT NULL,
    description  NVARCHAR(MAX),
    price        DECIMAL(10,2) NOT NULL,
    duration     INT, 
    provider_id  INT NOT NULL,
    category_id  INT NOT NULL,
    FOREIGN KEY (provider_id) REFERENCES Service_Provider(provider_id),
    FOREIGN KEY (category_id) REFERENCES Service_Category(category_id)
);

CREATE TABLE Service_Availability (
    availability_id INT IDENTITY(1,1) PRIMARY KEY,
    date            DATE NOT NULL,
    available_time  TIME NOT NULL,
    provider_id     INT NOT NULL,
    FOREIGN KEY (provider_id) REFERENCES Service_Provider(provider_id)
);

CREATE TABLE Administrator (
    administrator_id INT IDENTITY(1,1) PRIMARY KEY,
    addmin_name             VARCHAR(100) NOT NULL,
    email            VARCHAR(150) NOT NULL UNIQUE
);

CREATE TABLE Booking (
    booking_id       INT IDENTITY(1,1) PRIMARY KEY,
    provider_id      INT NOT NULL,
    administrator_id INT NOT NULL,
    FOREIGN KEY (provider_id)      REFERENCES Service_Provider(provider_id),
    FOREIGN KEY (administrator_id) REFERENCES Administrator(administrator_id)
);

CREATE TABLE Appointment (
    appointment_id INT IDENTITY(1,1) PRIMARY KEY,
    appointment_date           DATE NOT NULL,
    appointment_time           TIME NOT NULL,
    appointment_status         VARCHAR(30) DEFAULT 'Pending',
    booking_id     INT NOT NULL,
    FOREIGN KEY (booking_id) REFERENCES Booking(booking_id)
);


CREATE TABLE Review (
    review_id   INT IDENTITY(1,1) PRIMARY KEY,
    rating      INT CHECK (rating BETWEEN 1 AND 5),
    review_date DATE,
    review_comment     VARCHAR(MAX),
    customer_id INT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
);

CREATE TABLE Complaint (
    complaint_id     INT IDENTITY(1,1) PRIMARY KEY,
    complaint_status VARCHAR(30) DEFAULT 'Open',
    complain_description      NVARCHAR(MAX),
    customer_id      INT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
);

CREATE TABLE Notification (
    notification_id INT IDENTITY(1,1) PRIMARY KEY,
    recipient_id    INT,
    notification_message         VARCHAR(MAX),
    notification_status          VARCHAR(30),
    notification_date            DATETIME DEFAULT GETDATE(),
    customer_id     INT NOT NULL,
    FOREIGN KEY (customer_id) REFERENCES Customer(customer_id)
);


CREATE TABLE Customer_Contacts_Administrator (
    administrator_id INT NOT NULL,
    customer_id      INT NOT NULL,
    PRIMARY KEY (administrator_id, customer_id),
    FOREIGN KEY (administrator_id) REFERENCES Administrator(administrator_id),
    FOREIGN KEY (customer_id)      REFERENCES Customer(customer_id)
);

CREATE TABLE Mechanic_Fixes_Vehicle (
    mechanic_id INT NOT NULL,
    vehicle_id  INT NOT NULL,
    PRIMARY KEY (mechanic_id, vehicle_id),
    FOREIGN KEY (mechanic_id) REFERENCES Mechanic(mechanic_id),
    FOREIGN KEY (vehicle_id)  REFERENCES Vehicle(vehicle_id)
);
GO


