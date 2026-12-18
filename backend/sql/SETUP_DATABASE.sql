/* =====================================================================
   SETUP_DATABASE.sql  (made from the other files, do not edit here)
   Builds the whole database in one run: open in SSMS and press F5.
   Contents: create database + store_owner_part_all_clean.sql
             + admin_part.sql + chat_part.sql
   ===================================================================== */

IF DB_ID(N'carsserivcedb') IS NULL
    CREATE DATABASE carsserivcedb;
GO

USE carsserivcedb;
GO


/* ===================== store_owner_part_all_clean.sql ===================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.Customer', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Customer (
        customer_id   INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Customer PRIMARY KEY,
        name          VARCHAR(100) NOT NULL,
        email         VARCHAR(150) NULL
            CONSTRAINT UQ_Customer_email UNIQUE,
        phone_number  VARCHAR(20) NULL
    );
END;

IF OBJECT_ID(N'dbo.Vehicle', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Vehicle (
        vehicle_id         INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Vehicle PRIMARY KEY,
        brand              VARCHAR(50) NULL,
        model              VARCHAR(50) NULL,
        publish_year       INT NULL,
        vehicle_number     VARCHAR(30) NULL
            CONSTRAINT UQ_Vehicle_number UNIQUE,
        vehicle_character  VARCHAR(50) NULL,
        customer_id        INT NOT NULL,
        CONSTRAINT FK_Vehicle_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id)
    );
END;

IF OBJECT_ID(N'dbo.Service_Category', N'U') IS NULL
BEGIN

    CREATE TABLE dbo.Service_Category (
        Category_id   INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service_Category PRIMARY KEY,
        Company_name  VARCHAR(50) NOT NULL
    );
END;

IF OBJECT_ID(N'dbo.Administrator', N'U') IS NULL
BEGIN

    CREATE TABLE dbo.Administrator (
        administrator_id  INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Administrator PRIMARY KEY,
        addmin_name       VARCHAR(100) NOT NULL,
        email             VARCHAR(150) NOT NULL
            CONSTRAINT UQ_Administrator_email UNIQUE
    );
END;

IF OBJECT_ID(N'dbo.Service_Provider', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Service_Provider (
        provider_id       INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service_Provider PRIMARY KEY,
        service_name      NVARCHAR(100) NOT NULL,
        email             VARCHAR(150) NOT NULL
            CONSTRAINT UQ_Service_Provider_email UNIQUE,
        password_hash     VARCHAR(255) NOT NULL,
        phone_number      VARCHAR(20) NOT NULL,
        service_address   NVARCHAR(150) NOT NULL,
        category_id       INT NOT NULL,
        description       NVARCHAR(500) NULL,
        logo_url          VARCHAR(300) NULL,

        approval_status   VARCHAR(20) NOT NULL
            CONSTRAINT DF_Service_Provider_status DEFAULT ('Pending'),
        rejection_reason  NVARCHAR(300) NULL,
        approved_at       DATETIME2(0) NULL,
        created_at        DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_Provider_created DEFAULT (SYSDATETIME()),
        updated_at        DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_Provider_updated DEFAULT (SYSDATETIME()),
        is_deleted        BIT NOT NULL
            CONSTRAINT DF_Service_Provider_deleted DEFAULT (0),
        CONSTRAINT FK_Service_Provider_Category
            FOREIGN KEY (category_id) REFERENCES dbo.Service_Category (Category_id),
        CONSTRAINT CK_Service_Provider_status
            CHECK (approval_status IN ('Pending', 'Approved', 'Rejected'))
    );
END;

IF OBJECT_ID(N'dbo.Service_Center', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Service_Center (
        center_id     INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service_Center PRIMARY KEY,
        center_name   NVARCHAR(100) NOT NULL,
        contact_info  VARCHAR(20) NOT NULL,
        provider_id   INT NOT NULL,
        is_active     BIT NOT NULL
            CONSTRAINT DF_Service_Center_active DEFAULT (1),
        created_at    DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_Center_created DEFAULT (SYSDATETIME()),
        updated_at    DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_Center_updated DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Service_Center_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id)
    );
END;

IF OBJECT_ID(N'dbo.Location', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Location (
        location_id  INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Location PRIMARY KEY,
        street       NVARCHAR(150) NOT NULL,
        unit_number  INT NULL,
        city         NVARCHAR(60) NOT NULL,
        area         NVARCHAR(80) NOT NULL,
        center_id    INT NOT NULL,
        is_primary   BIT NOT NULL
            CONSTRAINT DF_Location_primary DEFAULT (1),
        created_at   DATETIME2(0) NOT NULL
            CONSTRAINT DF_Location_created DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Location_Service_Center
            FOREIGN KEY (center_id) REFERENCES dbo.Service_Center (center_id)
    );
END;

IF OBJECT_ID(N'dbo.Mechanic', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Mechanic (
        mechanic_id        INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Mechanic PRIMARY KEY,
        mechanic_name      NVARCHAR(100) NOT NULL,
        specialization     NVARCHAR(100) NULL,
        national_id        VARCHAR(30) NOT NULL
            CONSTRAINT UQ_Mechanic_national_id UNIQUE,
        mechanic_address   NVARCHAR(255) NULL,
        center_id          INT NOT NULL,
        is_active          BIT NOT NULL
            CONSTRAINT DF_Mechanic_active DEFAULT (1),
        created_at         DATETIME2(0) NOT NULL
            CONSTRAINT DF_Mechanic_created DEFAULT (SYSDATETIME()),
        updated_at         DATETIME2(0) NOT NULL
            CONSTRAINT DF_Mechanic_updated DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Mechanic_Service_Center
            FOREIGN KEY (center_id) REFERENCES dbo.Service_Center (center_id)
    );
END;

IF OBJECT_ID(N'dbo.Service', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Service (
        service_id   INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service PRIMARY KEY,
        name         NVARCHAR(100) NOT NULL,
        description  NVARCHAR(MAX) NULL,
        price        DECIMAL(10,2) NOT NULL,
        duration     INT NULL,
        provider_id  INT NOT NULL,
        category_id  INT NOT NULL,
        is_active    BIT NOT NULL
            CONSTRAINT DF_Service_active DEFAULT (1),
        created_at   DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_created DEFAULT (SYSDATETIME()),
        updated_at   DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_updated DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Service_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id),
        CONSTRAINT FK_Service_Category
            FOREIGN KEY (category_id) REFERENCES dbo.Service_Category (Category_id),
        CONSTRAINT CK_Service_price CHECK (price >= 0),
        CONSTRAINT CK_Service_duration CHECK (duration IS NULL OR duration > 0)
    );
END;

IF OBJECT_ID(N'dbo.Service_Availability', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Service_Availability (
        availability_id  INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service_Availability PRIMARY KEY,
        [date]           DATE NOT NULL,
        available_time   TIME(0) NOT NULL,
        provider_id      INT NOT NULL,
        is_booked        BIT NOT NULL
            CONSTRAINT DF_Service_Availability_booked DEFAULT (0),
        is_active        BIT NOT NULL
            CONSTRAINT DF_Service_Availability_active DEFAULT (1),
        created_at       DATETIME2(0) NOT NULL
            CONSTRAINT DF_Service_Availability_created DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Service_Availability_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id),
        CONSTRAINT UQ_Service_Availability_slot
            UNIQUE (provider_id, [date], available_time)
    );
END;

IF OBJECT_ID(N'dbo.Booking', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Booking (
        booking_id           INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Booking PRIMARY KEY,
        customer_id          INT NOT NULL,
        vehicle_id           INT NOT NULL,
        provider_id          INT NOT NULL,
        center_id            INT NOT NULL,
        service_id           INT NOT NULL,

        administrator_id     INT NULL,
        scheduled_date       DATE NOT NULL,
        scheduled_time       TIME(0) NOT NULL,
        price                DECIMAL(10,2) NOT NULL,
        platform_commission  DECIMAL(10,2) NOT NULL
            CONSTRAINT DF_Booking_commission DEFAULT (0),

        status               VARCHAR(20) NOT NULL
            CONSTRAINT DF_Booking_status DEFAULT ('Pending'),
        rejection_reason     NVARCHAR(300) NULL,
        started_at           DATETIME2(0) NULL,
        completed_at         DATETIME2(0) NULL,
        created_at           DATETIME2(0) NOT NULL
            CONSTRAINT DF_Booking_created DEFAULT (SYSDATETIME()),
        updated_at           DATETIME2(0) NOT NULL
            CONSTRAINT DF_Booking_updated DEFAULT (SYSDATETIME()),
        is_deleted           BIT NOT NULL
            CONSTRAINT DF_Booking_deleted DEFAULT (0),
        CONSTRAINT FK_Booking_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id),
        CONSTRAINT FK_Booking_Vehicle
            FOREIGN KEY (vehicle_id) REFERENCES dbo.Vehicle (vehicle_id),
        CONSTRAINT FK_Booking_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id),
        CONSTRAINT FK_Booking_Center
            FOREIGN KEY (center_id) REFERENCES dbo.Service_Center (center_id),
        CONSTRAINT FK_Booking_Service
            FOREIGN KEY (service_id) REFERENCES dbo.Service (service_id),
        CONSTRAINT FK_Booking_Administrator
            FOREIGN KEY (administrator_id) REFERENCES dbo.Administrator (administrator_id),
        CONSTRAINT CK_Booking_status CHECK (status IN
            ('Pending', 'Accepted', 'Rejected', 'In Progress', 'Completed', 'Cancelled')),
        CONSTRAINT CK_Booking_price CHECK (price >= 0),
        CONSTRAINT CK_Booking_commission CHECK (platform_commission >= 0)
    );
END;

IF OBJECT_ID(N'dbo.Appointment', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Appointment (
        appointment_id      INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Appointment PRIMARY KEY,
        appointment_date    DATE NOT NULL,
        appointment_time    TIME(0) NOT NULL,
        appointment_status  VARCHAR(30) NOT NULL
            CONSTRAINT DF_Appointment_status DEFAULT ('Pending'),
        booking_id          INT NOT NULL,
        CONSTRAINT FK_Appointment_Booking
            FOREIGN KEY (booking_id) REFERENCES dbo.Booking (booking_id),
        CONSTRAINT CK_Appointment_status CHECK (appointment_status IN
            ('Pending', 'Confirmed', 'Rejected', 'In Progress', 'Completed', 'Cancelled'))
    );
END;

IF OBJECT_ID(N'dbo.Review', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Review (
        review_id       INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Review PRIMARY KEY,
        rating          INT NOT NULL,
        review_date     DATE NULL,
        review_comment  VARCHAR(MAX) NULL,
        customer_id     INT NOT NULL,
        provider_id     INT NULL,
        service_id      INT NULL,
        booking_id      INT NULL,
        CONSTRAINT FK_Review_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id),
        CONSTRAINT FK_Review_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id),
        CONSTRAINT FK_Review_Service
            FOREIGN KEY (service_id) REFERENCES dbo.Service (service_id),
        CONSTRAINT FK_Review_Booking
            FOREIGN KEY (booking_id) REFERENCES dbo.Booking (booking_id),
        CONSTRAINT CK_Review_rating CHECK (rating BETWEEN 1 AND 5)
    );
END
ELSE
BEGIN

    IF COL_LENGTH(N'dbo.Review', N'provider_id') IS NULL
        ALTER TABLE dbo.Review ADD provider_id INT NULL;
    IF COL_LENGTH(N'dbo.Review', N'service_id') IS NULL
        ALTER TABLE dbo.Review ADD service_id INT NULL;
    IF COL_LENGTH(N'dbo.Review', N'booking_id') IS NULL
        ALTER TABLE dbo.Review ADD booking_id INT NULL;
END;

IF OBJECT_ID(N'dbo.FK_Review_Provider', N'F') IS NULL
    ALTER TABLE dbo.Review ADD CONSTRAINT FK_Review_Provider
        FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id);
IF OBJECT_ID(N'dbo.FK_Review_Service', N'F') IS NULL
    ALTER TABLE dbo.Review ADD CONSTRAINT FK_Review_Service
        FOREIGN KEY (service_id) REFERENCES dbo.Service (service_id);
IF OBJECT_ID(N'dbo.FK_Review_Booking', N'F') IS NULL
    ALTER TABLE dbo.Review ADD CONSTRAINT FK_Review_Booking
        FOREIGN KEY (booking_id) REFERENCES dbo.Booking (booking_id);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Service_Center_provider'
                 AND object_id = OBJECT_ID(N'dbo.Service_Center'))
    CREATE INDEX IX_Service_Center_provider
        ON dbo.Service_Center (provider_id, is_active);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Location_center'
                 AND object_id = OBJECT_ID(N'dbo.Location'))
    CREATE INDEX IX_Location_center ON dbo.Location (center_id);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Mechanic_center'
                 AND object_id = OBJECT_ID(N'dbo.Mechanic'))
    CREATE INDEX IX_Mechanic_center ON dbo.Mechanic (center_id, is_active);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Service_provider'
                 AND object_id = OBJECT_ID(N'dbo.Service'))
    CREATE INDEX IX_Service_provider ON dbo.Service (provider_id, is_active);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Service_Availability_provider_date'
                 AND object_id = OBJECT_ID(N'dbo.Service_Availability'))
    CREATE INDEX IX_Service_Availability_provider_date
        ON dbo.Service_Availability (provider_id, [date], is_booked);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Booking_provider_date'
                 AND object_id = OBJECT_ID(N'dbo.Booking'))
    CREATE INDEX IX_Booking_provider_date
        ON dbo.Booking (provider_id, scheduled_date, status);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Booking_customer'
                 AND object_id = OBJECT_ID(N'dbo.Booking'))
    CREATE INDEX IX_Booking_customer ON dbo.Booking (customer_id);

IF NOT EXISTS (SELECT 1 FROM sys.indexes
               WHERE name = N'IX_Review_provider'
                 AND object_id = OBJECT_ID(N'dbo.Review'))
    CREATE INDEX IX_Review_provider ON dbo.Review (provider_id, service_id);

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider)
BEGIN
    DECLARE @today   DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @hash    VARCHAR(255) = '$2b$10$uIkqN.jQszNrd9iUD.LA2uIAmesm6DVZYNWGUQI/oIW/FWmSTAHn6';
    DECLARE @now     DATETIME2(0) = SYSDATETIME();

    SET IDENTITY_INSERT dbo.Customer ON;
    INSERT INTO dbo.Customer (customer_id, name, email, phone_number) VALUES
        (1, 'Ahmed Hassan', 'ahmed.hassan@example.com', '01012345678'),
        (2, 'Sara Mahmoud', 'sara.mahmoud@example.com', '01123456789'),
        (3, 'Omar Khaled',  'omar.khaled@example.com',  '01234567890'),
        (4, 'Mona Adel',    'mona.adel@example.com',    '01509876543'),
        (5, 'Youssef Ali',  'youssef.ali@example.com',  '01011223344'),
        (6, 'Nour Ibrahim', 'nour.ibrahim@example.com', '01122334455');
    SET IDENTITY_INSERT dbo.Customer OFF;

    SET IDENTITY_INSERT dbo.Vehicle ON;
    INSERT INTO dbo.Vehicle (vehicle_id, brand, model, publish_year, vehicle_number, vehicle_character, customer_id) VALUES
        (1, 'Toyota',    'Corolla',  2019, 'ABC 1234', 'Sedan',     1),
        (2, 'Hyundai',   'Elantra',  2021, 'DEF 5678', 'Sedan',     2),
        (3, 'Kia',       'Sportage', 2020, 'GHI 9012', 'SUV',       3),
        (4, 'Nissan',    'Sunny',    2018, 'JKL 3456', 'Sedan',     4),
        (5, 'Chevrolet', 'Optra',    2016, 'MNO 7890', 'Sedan',     5),
        (6, 'Honda',     'Civic',    2022, 'PQR 1122', 'Sedan',     6),
        (7, 'Fiat',      'Tipo',     2020, 'VWX 5566', 'Hatchback', 2),
        (8, 'Mercedes',  'C200',     2021, 'YZA 7788', 'Sedan',     1);
    SET IDENTITY_INSERT dbo.Vehicle OFF;

    SET IDENTITY_INSERT dbo.Service_Category ON;
    INSERT INTO dbo.Service_Category (Category_id, Company_name) VALUES
        (1, 'General Maintenance'),
        (2, 'Car Wash and Detailing'),
        (3, 'Tires and Batteries'),
        (4, 'Body and Paint');
    SET IDENTITY_INSERT dbo.Service_Category OFF;

    SET IDENTITY_INSERT dbo.Administrator ON;
    INSERT INTO dbo.Administrator (administrator_id, addmin_name, email) VALUES
        (1, 'Hossam Farouk', 'hossam.admin@carapp.com'),
        (2, 'Dina Mansour',  'dina.admin@carapp.com');
    SET IDENTITY_INSERT dbo.Administrator OFF;

    SET IDENTITY_INSERT dbo.Service_Provider ON;
    INSERT INTO dbo.Service_Provider
        (provider_id, service_name, email, password_hash, phone_number,
         service_address, category_id, description, approval_status,
         rejection_reason, approved_at, created_at, updated_at)
    VALUES
        (1, N'QuickFix Auto Care', 'owner@quickfix.example', @hash, '0225551111',
            N'12 Tahrir St, Giza', 1, N'General maintenance and diagnostics for all makes.',
            'Approved', NULL, DATEADD(DAY, -40, @now), DATEADD(DAY, -45, @now), @now),
        (2, N'Sparkle Car Wash', 'owner@sparkle.example', @hash, '0225552222',
            N'45 Pyramids Rd, Giza', 2, N'Hand wash, polishing and interior detailing.',
            'Approved', NULL, DATEADD(DAY, -35, @now), DATEADD(DAY, -42, @now), @now),
        (3, N'TireMax Egypt', 'owner@tiremax.example', @hash, '0225553333',
            N'8 Nasr City Rd, Cairo', 3, N'Tires, alignment and batteries.',
            'Approved', NULL, DATEADD(DAY, -30, @now), DATEADD(DAY, -38, @now), @now),
        (4, N'ProBody Paint Shop', 'owner@probody.example', @hash, '0225554444',
            N'23 Corniche St, Maadi', 4, N'Dent removal and full repaint.',
            'Approved', NULL, DATEADD(DAY, -20, @now), DATEADD(DAY, -26, @now), @now),
        (5, N'AutoPlus Service Hub', 'owner@autoplus.example', @hash, '0225555555',
            N'77 Faisal St, Giza', 1, N'New store, waiting for the admin to review it.',
            'Pending', NULL, NULL, DATEADD(DAY, -2, @now), @now),
        (6, N'Cairo Quick Lube', 'owner@quicklube.example', @hash, '0225556666',
            N'5 Abbas El Akkad St, Cairo', 1, N'Submitted without a commercial registration.',
            'Rejected', N'Commercial registration document is missing. Re-apply with the document attached.',
            NULL, DATEADD(DAY, -10, @now), @now);
    SET IDENTITY_INSERT dbo.Service_Provider OFF;

    SET IDENTITY_INSERT dbo.Service_Center ON;
    INSERT INTO dbo.Service_Center (center_id, center_name, contact_info, provider_id, is_active, created_at, updated_at) VALUES
        (1, N'QuickFix Dokki Branch',  '0225551112', 1, 1, DATEADD(DAY, -40, @now), @now),
        (2, N'QuickFix Haram Branch',  '0225551113', 1, 1, DATEADD(DAY, -30, @now), @now),
        (3, N'Sparkle Maadi Center',   '0225552223', 2, 1, DATEADD(DAY, -35, @now), @now),
        (4, N'TireMax Nasr City',      '0225553334', 3, 1, DATEADD(DAY, -30, @now), @now),
        (5, N'ProBody Maadi Workshop', '0225554445', 4, 1, DATEADD(DAY, -20, @now), @now),
        (6, N'AutoPlus Faisal Center', '0225555556', 5, 1, DATEADD(DAY, -2, @now),  @now);
    SET IDENTITY_INSERT dbo.Service_Center OFF;

    SET IDENTITY_INSERT dbo.Location ON;
    INSERT INTO dbo.Location (location_id, street, unit_number, city, area, center_id, is_primary, created_at) VALUES
        (1, N'Mossadak St',       12, N'Giza',  N'Dokki',     1, 1, DATEADD(DAY, -40, @now)),
        (2, N'Pyramids Rd',       45, N'Giza',  N'Haram',     2, 1, DATEADD(DAY, -30, @now)),
        (3, N'Road 9',             7, N'Cairo', N'Maadi',     3, 1, DATEADD(DAY, -35, @now)),
        (4, N'Abbas El Akkad St', 30, N'Cairo', N'Nasr City', 4, 1, DATEADD(DAY, -30, @now)),
        (5, N'Corniche El Nile',  23, N'Cairo', N'Maadi',     5, 1, DATEADD(DAY, -20, @now)),
        (6, N'Faisal St',         77, N'Giza',  N'Faisal',    6, 1, DATEADD(DAY, -2,  @now));
    SET IDENTITY_INSERT dbo.Location OFF;

    SET IDENTITY_INSERT dbo.Mechanic ON;
    INSERT INTO dbo.Mechanic (mechanic_id, mechanic_name, specialization, national_id, mechanic_address, center_id, is_active, created_at, updated_at) VALUES
        (1, N'Mohamed Said',    N'Engine Repair',    '29001011234567', N'15 Haram St, Giza',   1, 1, DATEADD(DAY, -40, @now), @now),
        (2, N'Hassan Ali',   N'Brakes',           '28505021234568', N'3 Dokki St, Giza',    1, 1, DATEADD(DAY, -38, @now), @now),
        (3, N'Mostafa Adel', N'Electrical',       '29203151234569', N'9 Faisal St, Giza',   2, 1, DATEADD(DAY, -30, @now), @now),
        (4, N'Tarek Nabil',  N'Car Detailing',    '29507201234570', N'21 Maadi St, Cairo',  3, 1, DATEADD(DAY, -35, @now), @now),
        (5, N'Wael Fouad',   N'Tires',            '28811111234571', N'5 Nasr City, Cairo',  4, 1, DATEADD(DAY, -30, @now), @now),
        (6, N'Samir Gamal',  N'Body Work',        '28004041234572', N'18 Maadi, Cairo',     5, 1, DATEADD(DAY, -20, @now), @now),
        (7, N'Khaled Ezzat', N'Painting',         '29109091234573', N'40 Corniche, Cairo',  5, 1, DATEADD(DAY, -20, @now), @now),
        (8, N'Ashraf Lotfy', N'Air Conditioning', '29306061234574', N'11 Faisal St, Giza',  2, 0, DATEADD(DAY, -25, @now), @now);
    SET IDENTITY_INSERT dbo.Mechanic OFF;

    SET IDENTITY_INSERT dbo.Service ON;
    INSERT INTO dbo.Service (service_id, name, description, price, duration, provider_id, category_id, is_active, created_at, updated_at) VALUES
        (1,  N'Oil Change',         N'Engine oil and filter replacement',  350.00,   45, 1, 1, 1, DATEADD(DAY, -40, @now), @now),
        (2,  N'Brake Inspection',   N'Full brake system check',            200.00,   30, 1, 1, 1, DATEADD(DAY, -40, @now), @now),
        (3,  N'Engine Diagnostic',  N'Computer diagnostic of the engine',  500.00,   90, 1, 1, 1, DATEADD(DAY, -35, @now), @now),
        (4,  N'AC Service',         N'AC gas refill and filter cleaning',  600.00,   60, 1, 1, 1, DATEADD(DAY, -35, @now), @now),
        (5,  N'Exterior Wash',      N'Hand wash and dry',                  100.00,   30, 2, 2, 1, DATEADD(DAY, -34, @now), @now),
        (6,  N'Interior Detailing', N'Deep cleaning of seats and carpets', 450.00,  120, 2, 2, 1, DATEADD(DAY, -34, @now), @now),
        (7,  N'Tire Replacement',   N'Replace and balance four tires',    1200.00,   60, 3, 3, 1, DATEADD(DAY, -30, @now), @now),
        (8,  N'Wheel Alignment',    N'Computerized wheel alignment',       300.00,   45, 3, 3, 1, DATEADD(DAY, -30, @now), @now),
        (9,  N'Dent Repair',        N'Paintless dent removal',            1500.00,  180, 4, 4, 1, DATEADD(DAY, -20, @now), @now),
        (10, N'Full Repaint',       N'Complete body repaint',             8000.00, 1440, 4, 4, 0, DATEADD(DAY, -20, @now), @now);
    SET IDENTITY_INSERT dbo.Service OFF;

    ;WITH day_offset AS (
        SELECT TOP (7) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
        FROM sys.all_objects
    ), times AS (
        SELECT CAST(t.value AS TIME(0)) AS t FROM STRING_SPLIT('09:00,11:00,13:00,15:00', ',') AS t
    )
    INSERT INTO dbo.Service_Availability ([date], available_time, provider_id, created_at)
    SELECT DATEADD(DAY, d.n, @today), x.t, 1, @now
    FROM day_offset AS d CROSS JOIN times AS x;

    INSERT INTO dbo.Service_Availability ([date], available_time, provider_id, created_at) VALUES
        (@today,          '10:00', 2, @now),
        (@today,          '12:00', 2, @now),
        (DATEADD(DAY, 1, @today), '10:00', 2, @now),
        (DATEADD(DAY, 1, @today), '14:00', 2, @now);

    SET IDENTITY_INSERT dbo.Booking ON;
    INSERT INTO dbo.Booking
        (booking_id, customer_id, vehicle_id, provider_id, center_id, service_id,
         administrator_id, scheduled_date, scheduled_time, price, platform_commission,
         status, rejection_reason, started_at, completed_at, created_at, updated_at)
    VALUES
        (1, 1, 1, 1, 1, 1, 1, DATEADD(DAY, 4, @today), '09:00',  350.00, 35.00, 'Pending',     NULL, NULL, NULL, DATEADD(DAY, -1, @now), @now),
        (2, 2, 2, 1, 1, 2, 1, DATEADD(DAY, 1, @today), '11:00',  200.00, 20.00, 'Accepted',    NULL, NULL, NULL, DATEADD(DAY, -2, @now), @now),
        (3, 3, 3, 1, 2, 4, 2, @today,                  '10:00',  600.00, 60.00, 'In Progress', NULL, DATEADD(MINUTE, -20, @now), NULL, DATEADD(DAY, -3, @now), @now),
        (4, 4, 4, 1, 1, 1, 1, DATEADD(DAY, -3, @today), '09:00', 350.00, 35.00, 'Completed',   NULL, DATEADD(DAY, -3, @now), DATEADD(DAY, -3, @now), DATEADD(DAY, -6, @now), @now),
        (5, 5, 5, 1, 2, 3, 2, DATEADD(DAY, 2, @today), '13:00',  500.00, 50.00, 'Rejected',    N'No diagnostic bay is free at that hour. Please pick 15:00 or another day.', NULL, NULL, DATEADD(DAY, -1, @now), @now),
        (6, 6, 6, 1, 1, 2, 1, DATEADD(DAY, 3, @today), '09:30',  200.00, 20.00, 'Cancelled',   NULL, NULL, NULL, DATEADD(DAY, -2, @now), @now),
        (7, 2, 7, 1, 1, 1, 1, @today,                  '15:00',  350.00, 35.00, 'Pending',     NULL, NULL, NULL, DATEADD(HOUR, -3, @now), @now),
        (8, 1, 8, 1, 2, 4, 2, DATEADD(DAY, -6, @today), '11:00', 600.00, 60.00, 'Completed',   NULL, DATEADD(DAY, -6, @now), DATEADD(DAY, -6, @now), DATEADD(DAY, -9, @now), @now),
        (9, 3, 3, 2, 3, 6, 1, DATEADD(DAY, 1, @today), '10:00',  450.00, 45.00, 'Accepted',    NULL, NULL, NULL, DATEADD(DAY, -1, @now), @now),
        (10, 5, 5, 2, 3, 5, 1, DATEADD(DAY, -1, @today), '12:00', 100.00, 10.00, 'Completed',   NULL, DATEADD(DAY, -1, @now), DATEADD(DAY, -1, @now), DATEADD(DAY, -4, @now), @now);
    SET IDENTITY_INSERT dbo.Booking OFF;

    SET IDENTITY_INSERT dbo.Appointment ON;
    INSERT INTO dbo.Appointment (appointment_id, appointment_date, appointment_time, appointment_status, booking_id)
    SELECT b.booking_id, b.scheduled_date, b.scheduled_time,
           CASE b.status
                WHEN 'Accepted'    THEN 'Confirmed'
                WHEN 'Rejected'    THEN 'Rejected'
                WHEN 'Cancelled'   THEN 'Cancelled'
                WHEN 'In Progress' THEN 'In Progress'
                WHEN 'Completed'   THEN 'Completed'
                ELSE 'Pending'
           END,
           b.booking_id
    FROM dbo.Booking AS b;
    SET IDENTITY_INSERT dbo.Appointment OFF;

    UPDATE a
       SET a.is_booked = 1
    FROM dbo.Service_Availability AS a
    JOIN dbo.Booking AS b
      ON b.provider_id = a.provider_id
     AND b.scheduled_date = a.[date]
     AND b.scheduled_time = a.available_time
    WHERE b.status IN ('Pending', 'Accepted', 'In Progress', 'Completed');

    SET IDENTITY_INSERT dbo.Review ON;
    INSERT INTO dbo.Review (review_id, rating, review_date, review_comment, customer_id, provider_id, service_id, booking_id) VALUES
        (1, 5, DATEADD(DAY, -3, @today), 'Fast oil change, and they showed me the old filter.', 4, 1, 1, 4),
        (2, 5, DATEADD(DAY, -6, @today), 'AC is cold again. Clean workshop.',                    1, 1, 4, 8),
        (3, 4, DATEADD(DAY, -3, @today), 'Good work, but I waited twenty minutes past my slot.',  4, 1, 1, 4),
        (4, 2, DATEADD(DAY, -12, @today), 'They replaced the brake pads without asking first.',   2, 1, 2, NULL),
        (5, 5, DATEADD(DAY, -1, @today), 'The car came back spotless.',                           5, 2, 5, 10),
        (6, 4, DATEADD(DAY, -8, @today), 'Interior detailing was worth the price.',               3, 2, 6, NULL);
    SET IDENTITY_INSERT dbo.Review OFF;
END;

USE carsserivcedb;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_Register
    @service_name    NVARCHAR(100),
    @email           VARCHAR(150),
    @password_hash   VARCHAR(255),
    @phone_number    VARCHAR(20),
    @service_address NVARCHAR(150),
    @category_id     INT,
    @description     NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @email = LOWER(LTRIM(RTRIM(@email)));

    IF EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'EMAIL_TAKEN' AS reason, CAST(NULL AS INT) AS provider_id;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Category WHERE Category_id = @category_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CATEGORY' AS reason, CAST(NULL AS INT) AS provider_id;
        RETURN;
    END

    INSERT INTO dbo.Service_Provider
        (service_name, email, password_hash, phone_number, service_address,
         category_id, description, approval_status, created_at, updated_at)
    VALUES
        (@service_name, @email, @password_hash, @phone_number, @service_address,
         @category_id, @description, 'Pending', SYSDATETIME(), SYSDATETIME());

    SELECT CAST(1 AS BIT) AS success, 'PENDING_APPROVAL' AS reason,
           CAST(SCOPE_IDENTITY() AS INT) AS provider_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_Login
    @email         VARCHAR(150),
    @password_hash VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.provider_id, p.service_name, p.email, p.phone_number,
           p.service_address, p.category_id, c.Company_name AS category_name,
           p.description, p.logo_url, p.approval_status, p.rejection_reason,
           p.approved_at, p.created_at
    FROM dbo.Service_Provider AS p
    JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
    WHERE p.email = LOWER(LTRIM(RTRIM(@email)))
      AND p.password_hash = @password_hash
      AND p.is_deleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetProfile
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.provider_id, p.service_name, p.email, p.phone_number,
           p.service_address, p.category_id, c.Company_name AS category_name,
           p.description, p.logo_url, p.approval_status, p.rejection_reason,
           p.approved_at, p.created_at, p.updated_at
    FROM dbo.Service_Provider AS p
    JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
    WHERE p.provider_id = @provider_id
      AND p.is_deleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_UpdateProfile
    @provider_id     INT,
    @service_name    NVARCHAR(100),
    @phone_number    VARCHAR(20),
    @service_address NVARCHAR(150),
    @category_id     INT,
    @description     NVARCHAR(500) = NULL,
    @logo_url        VARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Category WHERE Category_id = @category_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CATEGORY' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Provider
       SET service_name = @service_name,
           phone_number = @phone_number,
           service_address = @service_address,
           category_id = @category_id,
           description = @description,
           logo_url = @logo_url,
           updated_at = SYSDATETIME()
     WHERE provider_id = @provider_id
       AND is_deleted = 0;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetDashboard
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @month_start DATE = DATEFROMPARTS(YEAR(SYSDATETIME()), MONTH(SYSDATETIME()), 1);

    SELECT
        (SELECT COUNT(*) FROM dbo.Booking
          WHERE provider_id = @provider_id AND status = 'Pending' AND is_deleted = 0) AS pending_bookings,
        (SELECT COUNT(*) FROM dbo.Booking
          WHERE provider_id = @provider_id AND scheduled_date = @today
            AND status IN ('Accepted', 'In Progress') AND is_deleted = 0) AS today_bookings,
        (SELECT COUNT(*) FROM dbo.Booking
          WHERE provider_id = @provider_id AND status = 'In Progress' AND is_deleted = 0) AS in_progress_bookings,
        (SELECT COUNT(*) FROM dbo.Booking
          WHERE provider_id = @provider_id AND status = 'Completed'
            AND completed_at >= @month_start AND is_deleted = 0) AS completed_this_month,
        (SELECT ISNULL(SUM(price), 0) FROM dbo.Booking
          WHERE provider_id = @provider_id AND status = 'Completed'
            AND completed_at >= @month_start AND is_deleted = 0) AS revenue_this_month,
        (SELECT COUNT(*) FROM dbo.Service_Center
          WHERE provider_id = @provider_id AND is_active = 1) AS active_centers,
        (SELECT COUNT(*) FROM dbo.Mechanic AS m
           JOIN dbo.Service_Center AS sc ON sc.center_id = m.center_id
          WHERE sc.provider_id = @provider_id AND m.is_active = 1) AS active_mechanics,
        (SELECT COUNT(*) FROM dbo.Service
          WHERE provider_id = @provider_id AND is_active = 1) AS active_services,
        (SELECT COUNT(*) FROM dbo.Service_Availability
          WHERE provider_id = @provider_id AND is_booked = 0 AND is_active = 1
            AND [date] >= @today) AS open_slots,
        (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
           FROM dbo.Review AS r WHERE r.provider_id = @provider_id) AS average_rating,
        (SELECT COUNT(*) FROM dbo.Review WHERE provider_id = @provider_id) AS review_count;

    SELECT TOP (8)
           b.booking_id, b.status, b.scheduled_date, b.scheduled_time, b.price,
           s.name AS service_name, cu.name AS customer_name,
           sc.center_name, v.brand + ' ' + v.model AS vehicle
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s        ON s.service_id = b.service_id
    JOIN dbo.Customer AS cu      ON cu.customer_id = b.customer_id
    JOIN dbo.Service_Center AS sc ON sc.center_id = b.center_id
    JOIN dbo.Vehicle AS v        ON v.vehicle_id = b.vehicle_id
    WHERE b.provider_id = @provider_id
      AND b.is_deleted = 0
      AND (b.status = 'Pending' OR (b.scheduled_date = @today AND b.status IN ('Accepted', 'In Progress')))
    ORDER BY CASE WHEN b.status = 'Pending' THEN 0 ELSE 1 END, b.scheduled_date, b.scheduled_time;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListCategories
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Category_id AS category_id, Company_name AS category_name
    FROM dbo.Service_Category
    ORDER BY Company_name;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListCenters
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT sc.center_id, sc.center_name, sc.contact_info, sc.is_active, sc.created_at,
           loc.location_id, loc.street, loc.unit_number, loc.city, loc.area,
           (SELECT COUNT(*) FROM dbo.Mechanic AS m
             WHERE m.center_id = sc.center_id AND m.is_active = 1) AS mechanics_count
    FROM dbo.Service_Center AS sc
    OUTER APPLY (
        SELECT TOP (1) l.location_id, l.street, l.unit_number, l.city, l.area
        FROM dbo.Location AS l
        WHERE l.center_id = sc.center_id
        ORDER BY l.is_primary DESC, l.location_id
    ) AS loc
    WHERE sc.provider_id = @provider_id
    ORDER BY sc.is_active DESC, sc.center_name;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_CreateCenter
    @provider_id INT,
    @center_name NVARCHAR(100),
    @contact_info VARCHAR(20),
    @street      NVARCHAR(150),
    @city        NVARCHAR(60),
    @area        NVARCHAR(80),
    @unit_number INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason,
               CAST(NULL AS INT) AS center_id, CAST(NULL AS INT) AS location_id;
        RETURN;
    END

    DECLARE @center_id INT, @location_id INT;

    BEGIN TRANSACTION;

    INSERT INTO dbo.Service_Center (center_name, contact_info, provider_id, is_active, created_at, updated_at)
    VALUES (@center_name, @contact_info, @provider_id, 1, SYSDATETIME(), SYSDATETIME());
    SET @center_id = CAST(SCOPE_IDENTITY() AS INT);

    INSERT INTO dbo.Location (street, unit_number, city, area, center_id, is_primary, created_at)
    VALUES (@street, @unit_number, @city, @area, @center_id, 1, SYSDATETIME());
    SET @location_id = CAST(SCOPE_IDENTITY() AS INT);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @center_id AS center_id, @location_id AS location_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_UpdateCenter
    @provider_id INT,
    @center_id   INT,
    @center_name NVARCHAR(100),
    @contact_info VARCHAR(20),
    @street      NVARCHAR(150),
    @city        NVARCHAR(60),
    @area        NVARCHAR(80),
    @unit_number INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Center
                    WHERE center_id = @center_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CENTER' AS reason;
        RETURN;
    END

    BEGIN TRANSACTION;

    UPDATE dbo.Service_Center
       SET center_name = @center_name,
           contact_info = @contact_info,
           updated_at = SYSDATETIME()
     WHERE center_id = @center_id AND provider_id = @provider_id;

    IF EXISTS (SELECT 1 FROM dbo.Location WHERE center_id = @center_id)
        UPDATE dbo.Location
           SET street = @street, unit_number = @unit_number, city = @city, area = @area
         WHERE location_id = (SELECT TOP (1) location_id FROM dbo.Location
                               WHERE center_id = @center_id
                               ORDER BY is_primary DESC, location_id);
    ELSE
        INSERT INTO dbo.Location (street, unit_number, city, area, center_id, is_primary, created_at)
        VALUES (@street, @unit_number, @city, @area, @center_id, 1, SYSDATETIME());

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_DeleteCenter
    @provider_id INT,
    @center_id   INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Center
                    WHERE center_id = @center_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CENTER' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Booking
                WHERE center_id = @center_id
                  AND status IN ('Pending', 'Accepted', 'In Progress')
                  AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'HAS_ACTIVE_BOOKINGS' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Center
       SET is_active = 0, updated_at = SYSDATETIME()
     WHERE center_id = @center_id AND provider_id = @provider_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListMechanics
    @provider_id INT,
    @center_id   INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT m.mechanic_id, m.mechanic_name, m.specialization, m.national_id,
           m.mechanic_address, m.center_id, sc.center_name, m.is_active, m.created_at
    FROM dbo.Mechanic AS m
    JOIN dbo.Service_Center AS sc ON sc.center_id = m.center_id
    WHERE sc.provider_id = @provider_id
      AND (@center_id IS NULL OR m.center_id = @center_id)
    ORDER BY m.is_active DESC, sc.center_name, m.mechanic_name;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_CreateMechanic
    @provider_id       INT,
    @center_id         INT,
    @mechanic_name     NVARCHAR(100),
    @specialization    NVARCHAR(100),
    @national_id       VARCHAR(30),
    @mechanic_address  NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Center
                    WHERE center_id = @center_id AND provider_id = @provider_id AND is_active = 1)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CENTER' AS reason, CAST(NULL AS INT) AS mechanic_id;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Mechanic WHERE national_id = @national_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NATIONAL_ID_TAKEN' AS reason, CAST(NULL AS INT) AS mechanic_id;
        RETURN;
    END

    INSERT INTO dbo.Mechanic
        (mechanic_name, specialization, national_id, mechanic_address, center_id, is_active, created_at, updated_at)
    VALUES
        (@mechanic_name, @specialization, @national_id, @mechanic_address, @center_id, 1, SYSDATETIME(), SYSDATETIME());

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, CAST(SCOPE_IDENTITY() AS INT) AS mechanic_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_UpdateMechanic
    @provider_id      INT,
    @mechanic_id      INT,
    @center_id        INT,
    @mechanic_name    NVARCHAR(100),
    @specialization   NVARCHAR(100),
    @mechanic_address NVARCHAR(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Mechanic AS m
        JOIN dbo.Service_Center AS sc ON sc.center_id = m.center_id
        WHERE m.mechanic_id = @mechanic_id AND sc.provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_MECHANIC' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Center
                    WHERE center_id = @center_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CENTER' AS reason;
        RETURN;
    END

    UPDATE dbo.Mechanic
       SET mechanic_name = @mechanic_name,
           specialization = @specialization,
           mechanic_address = @mechanic_address,
           center_id = @center_id,
           updated_at = SYSDATETIME()
     WHERE mechanic_id = @mechanic_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_DeleteMechanic
    @provider_id INT,
    @mechanic_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Mechanic AS m
        JOIN dbo.Service_Center AS sc ON sc.center_id = m.center_id
        WHERE m.mechanic_id = @mechanic_id AND sc.provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_MECHANIC' AS reason;
        RETURN;
    END

    UPDATE dbo.Mechanic
       SET is_active = 0, updated_at = SYSDATETIME()
     WHERE mechanic_id = @mechanic_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListServices
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT s.service_id, s.name, s.description, s.price, s.duration,
           s.category_id, c.Company_name AS category_name, s.is_active, s.created_at,
           (SELECT COUNT(*) FROM dbo.Booking AS b
             WHERE b.service_id = s.service_id AND b.is_deleted = 0) AS bookings_count,
           (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
              FROM dbo.Review AS r WHERE r.service_id = s.service_id) AS average_rating
    FROM dbo.Service AS s
    JOIN dbo.Service_Category AS c ON c.Category_id = s.category_id
    WHERE s.provider_id = @provider_id
    ORDER BY s.is_active DESC, s.name;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_CreateService
    @provider_id INT,
    @name        NVARCHAR(100),
    @description NVARCHAR(MAX) = NULL,
    @price       DECIMAL(10,2),
    @duration    INT = NULL,
    @category_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Category WHERE Category_id = @category_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CATEGORY' AS reason, CAST(NULL AS INT) AS service_id;
        RETURN;
    END

    IF @price < 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_PRICE' AS reason, CAST(NULL AS INT) AS service_id;
        RETURN;
    END

    INSERT INTO dbo.Service (name, description, price, duration, provider_id, category_id, is_active, created_at, updated_at)
    VALUES (@name, @description, @price, @duration, @provider_id, @category_id, 1, SYSDATETIME(), SYSDATETIME());

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, CAST(SCOPE_IDENTITY() AS INT) AS service_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_UpdateService
    @provider_id INT,
    @service_id  INT,
    @name        NVARCHAR(100),
    @description NVARCHAR(MAX) = NULL,
    @price       DECIMAL(10,2),
    @duration    INT = NULL,
    @category_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service WHERE service_id = @service_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_SERVICE' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Category WHERE Category_id = @category_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CATEGORY' AS reason;
        RETURN;
    END

    UPDATE dbo.Service
       SET name = @name,
           description = @description,
           price = @price,
           duration = @duration,
           category_id = @category_id,
           updated_at = SYSDATETIME()
     WHERE service_id = @service_id AND provider_id = @provider_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_DeleteService
    @provider_id INT,
    @service_id  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service WHERE service_id = @service_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_SERVICE' AS reason;
        RETURN;
    END

    UPDATE dbo.Service
       SET is_active = 0, updated_at = SYSDATETIME()
     WHERE service_id = @service_id AND provider_id = @provider_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListAvailability
    @provider_id INT,
    @from_date   DATE = NULL,
    @to_date     DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @from_date = ISNULL(@from_date, CAST(SYSDATETIME() AS DATE));
    SET @to_date   = ISNULL(@to_date, DATEADD(DAY, 13, @from_date));

    SELECT a.availability_id, a.[date], a.available_time, a.is_booked, a.is_active,
           b.booking_id, b.status AS booking_status, cu.name AS customer_name
    FROM dbo.Service_Availability AS a
    LEFT JOIN dbo.Booking AS b
           ON b.provider_id = a.provider_id
          AND b.scheduled_date = a.[date]
          AND b.scheduled_time = a.available_time
          AND b.is_deleted = 0
          AND b.status IN ('Pending', 'Accepted', 'In Progress', 'Completed')
    LEFT JOIN dbo.Customer AS cu ON cu.customer_id = b.customer_id
    WHERE a.provider_id = @provider_id
      AND a.[date] BETWEEN @from_date AND @to_date
    ORDER BY a.[date], a.available_time;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_AddAvailabilitySlot
    @provider_id    INT,
    @date           DATE,
    @available_time TIME(0)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @date < CAST(SYSDATETIME() AS DATE)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'DATE_IN_PAST' AS reason, CAST(NULL AS INT) AS availability_id;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Service_Availability
                WHERE provider_id = @provider_id AND [date] = @date AND available_time = @available_time)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'SLOT_EXISTS' AS reason, CAST(NULL AS INT) AS availability_id;
        RETURN;
    END

    INSERT INTO dbo.Service_Availability ([date], available_time, provider_id, is_booked, is_active, created_at)
    VALUES (@date, @available_time, @provider_id, 0, 1, SYSDATETIME());

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, CAST(SCOPE_IDENTITY() AS INT) AS availability_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_AddAvailabilityWeek
    @provider_id INT,
    @start_date  DATE,
    @times       NVARCHAR(200),
    @day_count   TINYINT = 7
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @day_count < 1 OR @day_count > 31
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_DAY_COUNT' AS reason, 0 AS slots_created;
        RETURN;
    END

    IF @start_date < CAST(SYSDATETIME() AS DATE)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'DATE_IN_PAST' AS reason, 0 AS slots_created;
        RETURN;
    END

    DECLARE @slots TABLE ([date] DATE, available_time TIME(0));

    ;WITH day_offset AS (
        SELECT TOP (@day_count) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
        FROM sys.all_objects
    ), times AS (
        SELECT TRY_CONVERT(TIME(0), LTRIM(RTRIM(value))) AS t
        FROM STRING_SPLIT(@times, ',')
        WHERE LTRIM(RTRIM(value)) <> ''
    )
    INSERT INTO @slots ([date], available_time)
    SELECT DATEADD(DAY, d.n, @start_date), x.t
    FROM day_offset AS d
    CROSS JOIN times AS x
    WHERE x.t IS NOT NULL;

    IF NOT EXISTS (SELECT 1 FROM @slots)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NO_VALID_TIMES' AS reason, 0 AS slots_created;
        RETURN;
    END

    INSERT INTO dbo.Service_Availability ([date], available_time, provider_id, is_booked, is_active, created_at)
    SELECT s.[date], s.available_time, @provider_id, 0, 1, SYSDATETIME()
    FROM @slots AS s
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.Service_Availability AS a
        WHERE a.provider_id = @provider_id
          AND a.[date] = s.[date]
          AND a.available_time = s.available_time);

    DECLARE @created INT = @@ROWCOUNT;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @created AS slots_created;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_DeleteAvailabilitySlot
    @provider_id     INT,
    @availability_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Availability
                    WHERE availability_id = @availability_id AND provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_SLOT' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Service_Availability
                WHERE availability_id = @availability_id AND is_booked = 1)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'SLOT_BOOKED' AS reason;
        RETURN;
    END

    DELETE FROM dbo.Service_Availability
     WHERE availability_id = @availability_id AND provider_id = @provider_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListBookings
    @provider_id INT,
    @status      VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT b.booking_id, b.status, b.scheduled_date, b.scheduled_time,
           b.price, b.platform_commission, b.rejection_reason,
           b.created_at, b.started_at, b.completed_at,
           s.service_id, s.name AS service_name, s.duration,
           sc.center_id, sc.center_name,
           cu.customer_id, cu.name AS customer_name, cu.phone_number AS customer_phone,
           v.vehicle_id, v.brand, v.model, v.publish_year, v.vehicle_number, v.vehicle_character
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s         ON s.service_id = b.service_id
    JOIN dbo.Service_Center AS sc ON sc.center_id = b.center_id
    JOIN dbo.Customer AS cu       ON cu.customer_id = b.customer_id
    JOIN dbo.Vehicle AS v         ON v.vehicle_id = b.vehicle_id
    WHERE b.provider_id = @provider_id
      AND b.is_deleted = 0
      AND (@status IS NULL OR b.status = @status)
    ORDER BY CASE b.status WHEN 'Pending' THEN 0 WHEN 'In Progress' THEN 1 WHEN 'Accepted' THEN 2 ELSE 3 END,
             b.scheduled_date, b.scheduled_time;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetBooking
    @provider_id INT,
    @booking_id  INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT b.booking_id, b.status, b.scheduled_date, b.scheduled_time,
           b.price, b.platform_commission, b.rejection_reason,
           b.created_at, b.started_at, b.completed_at,
           s.service_id, s.name AS service_name, s.description AS service_description, s.duration,
           sc.center_id, sc.center_name, sc.contact_info,
           cu.customer_id, cu.name AS customer_name, cu.phone_number AS customer_phone,
           v.vehicle_id, v.brand, v.model, v.publish_year, v.vehicle_number, v.vehicle_character
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s         ON s.service_id = b.service_id
    JOIN dbo.Service_Center AS sc ON sc.center_id = b.center_id
    JOIN dbo.Customer AS cu       ON cu.customer_id = b.customer_id
    JOIN dbo.Vehicle AS v         ON v.vehicle_id = b.vehicle_id
    WHERE b.booking_id = @booking_id
      AND b.provider_id = @provider_id
      AND b.is_deleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_AcceptBooking
    @provider_id INT,
    @booking_id  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_BOOKING' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND status = 'Pending')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    BEGIN TRANSACTION;

    UPDATE dbo.Booking
       SET status = 'Accepted', rejection_reason = NULL, updated_at = SYSDATETIME()
     WHERE booking_id = @booking_id AND provider_id = @provider_id;

    UPDATE dbo.Appointment
       SET appointment_status = 'Confirmed'
     WHERE booking_id = @booking_id;

    UPDATE dbo.Service_Availability
       SET is_booked = 1
     WHERE provider_id = @provider_id
       AND [date] = (SELECT scheduled_date FROM dbo.Booking WHERE booking_id = @booking_id)
       AND available_time = (SELECT scheduled_time FROM dbo.Booking WHERE booking_id = @booking_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_RejectBooking
    @provider_id INT,
    @booking_id  INT,
    @reason      NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_BOOKING' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND status = 'Pending')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    IF @reason IS NULL OR LTRIM(RTRIM(@reason)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'REASON_REQUIRED' AS reason;
        RETURN;
    END

    BEGIN TRANSACTION;

    UPDATE dbo.Booking
       SET status = 'Rejected', rejection_reason = @reason, updated_at = SYSDATETIME()
     WHERE booking_id = @booking_id AND provider_id = @provider_id;

    UPDATE dbo.Appointment
       SET appointment_status = 'Rejected'
     WHERE booking_id = @booking_id;

    UPDATE dbo.Service_Availability
       SET is_booked = 0
     WHERE provider_id = @provider_id
       AND [date] = (SELECT scheduled_date FROM dbo.Booking WHERE booking_id = @booking_id)
       AND available_time = (SELECT scheduled_time FROM dbo.Booking WHERE booking_id = @booking_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_StartBooking
    @provider_id INT,
    @booking_id  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND status = 'Accepted')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    BEGIN TRANSACTION;

    UPDATE dbo.Booking
       SET status = 'In Progress', started_at = SYSDATETIME(), updated_at = SYSDATETIME()
     WHERE booking_id = @booking_id AND provider_id = @provider_id;

    UPDATE dbo.Appointment
       SET appointment_status = 'In Progress'
     WHERE booking_id = @booking_id;

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_CompleteBooking
    @provider_id INT,
    @booking_id  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Booking
                    WHERE booking_id = @booking_id AND provider_id = @provider_id AND status = 'In Progress')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    BEGIN TRANSACTION;

    UPDATE dbo.Booking
       SET status = 'Completed', completed_at = SYSDATETIME(), updated_at = SYSDATETIME()
     WHERE booking_id = @booking_id AND provider_id = @provider_id;

    UPDATE dbo.Appointment
       SET appointment_status = 'Completed'
     WHERE booking_id = @booking_id;

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetDaySchedule
    @provider_id INT,
    @date        DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SET @date = ISNULL(@date, CAST(SYSDATETIME() AS DATE));

    SELECT b.booking_id, b.scheduled_time, b.status, b.price,
           s.name AS service_name, s.duration,
           sc.center_name,
           cu.name AS customer_name, cu.phone_number AS customer_phone,
           v.brand + ' ' + v.model + ' (' + v.vehicle_number + ')' AS vehicle,
           (SELECT COUNT(*) FROM dbo.Mechanic AS m
             WHERE m.center_id = sc.center_id AND m.is_active = 1) AS mechanics_on_duty
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s         ON s.service_id = b.service_id
    JOIN dbo.Service_Center AS sc ON sc.center_id = b.center_id
    JOIN dbo.Customer AS cu       ON cu.customer_id = b.customer_id
    JOIN dbo.Vehicle AS v         ON v.vehicle_id = b.vehicle_id
    WHERE b.provider_id = @provider_id
      AND b.scheduled_date = @date
      AND b.is_deleted = 0
    ORDER BY b.scheduled_time;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListReviews
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT r.review_id, r.rating, r.review_date, r.review_comment,
           s.service_id, s.name AS service_name,
           cu.name AS customer_name, r.booking_id
    FROM dbo.Review AS r
    LEFT JOIN dbo.Service AS s   ON s.service_id = r.service_id
    LEFT JOIN dbo.Customer AS cu ON cu.customer_id = r.customer_id
    WHERE r.provider_id = @provider_id
    ORDER BY r.review_date DESC, r.review_id DESC;

    SELECT COUNT(*) AS review_count,
           CAST(ISNULL(AVG(CAST(rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2)) AS average_rating,
           SUM(CASE WHEN rating = 5 THEN 1 ELSE 0 END) AS five_star,
           SUM(CASE WHEN rating = 4 THEN 1 ELSE 0 END) AS four_star,
           SUM(CASE WHEN rating = 3 THEN 1 ELSE 0 END) AS three_star,
           SUM(CASE WHEN rating = 2 THEN 1 ELSE 0 END) AS two_star,
           SUM(CASE WHEN rating = 1 THEN 1 ELSE 0 END) AS one_star
    FROM dbo.Review
    WHERE provider_id = @provider_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_ApproveStoreOwner
    @administrator_id INT,
    @provider_id      INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Administrator WHERE administrator_id = @administrator_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_ADMIN' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Provider
       SET approval_status = 'Approved', rejection_reason = NULL,
           approved_at = SYSDATETIME(), updated_at = SYSDATETIME()
     WHERE provider_id = @provider_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_RejectStoreOwner
    @administrator_id INT,
    @provider_id      INT,
    @reason           NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Administrator WHERE administrator_id = @administrator_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_ADMIN' AS reason;
        RETURN;
    END

    IF @reason IS NULL OR LTRIM(RTRIM(@reason)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'REASON_REQUIRED' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Provider
       SET approval_status = 'Rejected', rejection_reason = @reason,
           approved_at = NULL, updated_at = SYSDATETIME()
     WHERE provider_id = @provider_id AND is_deleted = 0;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

GO

/* ===================== admin_part.sql ===================== */
/* =====================================================================
   ADMIN PART (Person 4)
   Admin accounts, platform management, commission, complaints,
   dashboard statistics.

   RUN ORDER:
     1) CREATE DATABASE carsserivcedb (first lines of CARSAPP_DB_CREATION_SQL.sql)
     2) store_owner_part_all_clean.sql   (creates the new table shapes + seed)
     3) admin_part.sql                   (this file)

   Every change here is "add only if missing", so running this file
   twice is safe and it does not break the other parts.
   ===================================================================== */

USE carsserivcedb;
GO

SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   0) Safety check: this file needs the NEW Booking / Service_Provider
      shape from store_owner_part_all_clean.sql. If the old shape is
      there, stop here instead of failing halfway.
   --------------------------------------------------------------------- */
IF COL_LENGTH(N'dbo.Booking', N'platform_commission') IS NULL
   OR COL_LENGTH(N'dbo.Booking', N'customer_id') IS NULL
   OR COL_LENGTH(N'dbo.Service_Provider', N'approval_status') IS NULL
BEGIN
    RAISERROR(N'admin_part.sql: Booking / Service_Provider still have the OLD shape. Run store_owner_part_all_clean.sql on a fresh database first. Nothing was changed.', 16, 1);
    SET NOEXEC ON;
END;
GO


/* =====================================================================
   1) SCHEMA ADDITIONS (only if missing)
   ===================================================================== */

-- 1.1 Administrator: password, super-admin flag, active flag, dates
IF COL_LENGTH(N'dbo.Administrator', N'password_hash') IS NULL
    ALTER TABLE dbo.Administrator ADD password_hash VARCHAR(255) NULL;
IF COL_LENGTH(N'dbo.Administrator', N'is_super_admin') IS NULL
    ALTER TABLE dbo.Administrator ADD is_super_admin BIT NOT NULL
        CONSTRAINT DF_Administrator_super DEFAULT (0);
IF COL_LENGTH(N'dbo.Administrator', N'is_active') IS NULL
    ALTER TABLE dbo.Administrator ADD is_active BIT NOT NULL
        CONSTRAINT DF_Administrator_active DEFAULT (1);
IF COL_LENGTH(N'dbo.Administrator', N'created_at') IS NULL
    ALTER TABLE dbo.Administrator ADD created_at DATETIME2(0) NOT NULL
        CONSTRAINT DF_Administrator_created DEFAULT (SYSDATETIME());
IF COL_LENGTH(N'dbo.Administrator', N'updated_at') IS NULL
    ALTER TABLE dbo.Administrator ADD updated_at DATETIME2(0) NOT NULL
        CONSTRAINT DF_Administrator_updated DEFAULT (SYSDATETIME());
GO

-- 1.2 Customer: password, soft delete, sign-up date, login lock
IF COL_LENGTH(N'dbo.Customer', N'password_hash') IS NULL
    ALTER TABLE dbo.Customer ADD password_hash VARCHAR(255) NULL;
IF COL_LENGTH(N'dbo.Customer', N'is_deleted') IS NULL
    ALTER TABLE dbo.Customer ADD is_deleted BIT NOT NULL
        CONSTRAINT DF_Customer_deleted DEFAULT (0);
IF COL_LENGTH(N'dbo.Customer', N'deleted_at') IS NULL
    ALTER TABLE dbo.Customer ADD deleted_at DATETIME2(0) NULL;
IF COL_LENGTH(N'dbo.Customer', N'created_at') IS NULL
    ALTER TABLE dbo.Customer ADD created_at DATETIME2(0) NOT NULL
        CONSTRAINT DF_Customer_created DEFAULT (SYSDATETIME());
IF COL_LENGTH(N'dbo.Customer', N'failed_login_attempts') IS NULL
    ALTER TABLE dbo.Customer ADD failed_login_attempts INT NOT NULL
        CONSTRAINT DF_Customer_failed DEFAULT (0);
IF COL_LENGTH(N'dbo.Customer', N'locked_until') IS NULL
    ALTER TABLE dbo.Customer ADD locked_until DATETIME2(0) NULL;
GO

-- 1.3 Service_Provider: add "Suspended" status + suspension info
IF COL_LENGTH(N'dbo.Service_Provider', N'suspension_reason') IS NULL
    ALTER TABLE dbo.Service_Provider ADD suspension_reason NVARCHAR(300) NULL;
-- store owner login: lock the account for 15 minutes after 5 wrong passwords
IF COL_LENGTH(N'dbo.Service_Provider', N'failed_login_attempts') IS NULL
    ALTER TABLE dbo.Service_Provider ADD failed_login_attempts INT NOT NULL
        CONSTRAINT DF_Service_Provider_failed_logins DEFAULT (0);
IF COL_LENGTH(N'dbo.Service_Provider', N'locked_until') IS NULL
    ALTER TABLE dbo.Service_Provider ADD locked_until DATETIME2(0) NULL;
IF COL_LENGTH(N'dbo.Service_Provider', N'suspended_at') IS NULL
    ALTER TABLE dbo.Service_Provider ADD suspended_at DATETIME2(0) NULL;

IF EXISTS (SELECT 1 FROM sys.check_constraints
           WHERE name = N'CK_Service_Provider_status'
             AND definition NOT LIKE N'%Suspended%')
    ALTER TABLE dbo.Service_Provider DROP CONSTRAINT CK_Service_Provider_status;

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Service_Provider_status')
    ALTER TABLE dbo.Service_Provider ADD CONSTRAINT CK_Service_Provider_status
        CHECK (approval_status IN ('Pending', 'Approved', 'Rejected', 'Suspended'));
GO

-- 1.4 Booking: the commission percentage used for this booking
IF COL_LENGTH(N'dbo.Booking', N'commission_rate') IS NULL
    ALTER TABLE dbo.Booking ADD commission_rate DECIMAL(5,2) NULL;
GO

-- 1.5 Complaint: create it if missing, otherwise add the new columns
IF OBJECT_ID(N'dbo.Complaint', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Complaint (
        complaint_id          INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Complaint PRIMARY KEY,
        complaint_status      VARCHAR(30) NOT NULL
            CONSTRAINT DF_Complaint_status DEFAULT ('Open'),
        complain_description  NVARCHAR(MAX) NULL,
        customer_id           INT NOT NULL,
        CONSTRAINT FK_Complaint_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id)
    );
END;

IF COL_LENGTH(N'dbo.Complaint', N'booking_id') IS NULL
    ALTER TABLE dbo.Complaint ADD booking_id INT NULL;
IF COL_LENGTH(N'dbo.Complaint', N'resolution_note') IS NULL
    ALTER TABLE dbo.Complaint ADD resolution_note NVARCHAR(500) NULL;
IF COL_LENGTH(N'dbo.Complaint', N'resolved_by') IS NULL
    ALTER TABLE dbo.Complaint ADD resolved_by INT NULL;
IF COL_LENGTH(N'dbo.Complaint', N'resolved_at') IS NULL
    ALTER TABLE dbo.Complaint ADD resolved_at DATETIME2(0) NULL;
IF COL_LENGTH(N'dbo.Complaint', N'created_at') IS NULL
    ALTER TABLE dbo.Complaint ADD created_at DATETIME2(0) NOT NULL
        CONSTRAINT DF_Complaint_created DEFAULT (SYSDATETIME());
IF COL_LENGTH(N'dbo.Complaint', N'updated_at') IS NULL
    ALTER TABLE dbo.Complaint ADD updated_at DATETIME2(0) NOT NULL
        CONSTRAINT DF_Complaint_updated DEFAULT (SYSDATETIME());
GO

IF OBJECT_ID(N'dbo.FK_Complaint_Booking', N'F') IS NULL
    ALTER TABLE dbo.Complaint ADD CONSTRAINT FK_Complaint_Booking
        FOREIGN KEY (booking_id) REFERENCES dbo.Booking (booking_id);
IF OBJECT_ID(N'dbo.FK_Complaint_ResolvedBy', N'F') IS NULL
    ALTER TABLE dbo.Complaint ADD CONSTRAINT FK_Complaint_ResolvedBy
        FOREIGN KEY (resolved_by) REFERENCES dbo.Administrator (administrator_id);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Complaint_status')
   AND NOT EXISTS (SELECT 1 FROM dbo.Complaint
                   WHERE complaint_status NOT IN ('Open', 'In Review', 'Resolved'))
    ALTER TABLE dbo.Complaint ADD CONSTRAINT CK_Complaint_status
        CHECK (complaint_status IN ('Open', 'In Review', 'Resolved'));
GO

-- 1.6 Notification: create it if missing; allow notifications for store owners
IF OBJECT_ID(N'dbo.Notification', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Notification (
        notification_id       INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Notification PRIMARY KEY,
        recipient_id          INT NULL,
        notification_message  NVARCHAR(MAX) NULL,
        notification_status   VARCHAR(30) NULL,
        notification_date     DATETIME NOT NULL
            CONSTRAINT DF_Notification_date DEFAULT (GETDATE()),
        customer_id           INT NULL,
        CONSTRAINT FK_Notification_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id)
    );
END;

-- old table: customer_id was NOT NULL, message was VARCHAR (no Arabic)
IF COLUMNPROPERTY(OBJECT_ID(N'dbo.Notification'), N'customer_id', 'AllowsNull') = 0
    ALTER TABLE dbo.Notification ALTER COLUMN customer_id INT NULL;
IF EXISTS (SELECT 1 FROM sys.columns
           WHERE object_id = OBJECT_ID(N'dbo.Notification')
             AND name = N'notification_message'
             AND system_type_id = TYPE_ID(N'varchar'))
    ALTER TABLE dbo.Notification ALTER COLUMN notification_message NVARCHAR(MAX) NULL;

IF COL_LENGTH(N'dbo.Notification', N'recipient_type') IS NULL
    ALTER TABLE dbo.Notification ADD recipient_type VARCHAR(20) NOT NULL
        CONSTRAINT DF_Notification_recipient_type DEFAULT ('Customer');
IF COL_LENGTH(N'dbo.Notification', N'provider_id') IS NULL
    ALTER TABLE dbo.Notification ADD provider_id INT NULL;
-- what the notification is about, so the app can open the right page:
-- notification_type: StoreStatus / Complaint / Booking / NewStore / NewComplaint / ChatMessage
-- related_id: the provider / complaint / booking / conversation id
IF COL_LENGTH(N'dbo.Notification', N'notification_type') IS NULL
    ALTER TABLE dbo.Notification ADD notification_type VARCHAR(30) NULL;
IF COL_LENGTH(N'dbo.Notification', N'related_id') IS NULL
    ALTER TABLE dbo.Notification ADD related_id INT NULL;
GO

IF OBJECT_ID(N'dbo.FK_Notification_Provider', N'F') IS NULL
    ALTER TABLE dbo.Notification ADD CONSTRAINT FK_Notification_Provider
        FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_Notification_recipient')
    ALTER TABLE dbo.Notification ADD CONSTRAINT CK_Notification_recipient
        CHECK (   (recipient_type = 'Customer' AND customer_id IS NOT NULL)
               OR (recipient_type = 'Provider' AND provider_id IS NOT NULL)
               OR  recipient_type = 'Admin');
GO

-- 1.7 Customer <-> Administrator contact table (create if missing)
IF OBJECT_ID(N'dbo.Customer_Contacts_Administrator', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Customer_Contacts_Administrator (
        administrator_id INT NOT NULL,
        customer_id      INT NOT NULL,
        CONSTRAINT PK_Customer_Contacts_Administrator PRIMARY KEY (administrator_id, customer_id),
        CONSTRAINT FK_CCA_Administrator
            FOREIGN KEY (administrator_id) REFERENCES dbo.Administrator (administrator_id),
        CONSTRAINT FK_CCA_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id)
    );
END;
GO


/* =====================================================================
   2) NEW TABLES
   ===================================================================== */

-- 2.1 Commission rate history. The current rate is the newest row.
--     Old bookings keep the rate saved in Booking.commission_rate.
IF OBJECT_ID(N'dbo.Commission_Rate', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Commission_Rate (
        rate_id          INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Commission_Rate PRIMARY KEY,
        rate_percent     DECIMAL(5,2) NOT NULL,
        effective_from   DATETIME2(0) NOT NULL
            CONSTRAINT DF_Commission_Rate_from DEFAULT (SYSDATETIME()),
        set_by           INT NULL,
        note             NVARCHAR(300) NULL,
        CONSTRAINT FK_Commission_Rate_Admin
            FOREIGN KEY (set_by) REFERENCES dbo.Administrator (administrator_id),
        CONSTRAINT CK_Commission_Rate_range CHECK (rate_percent BETWEEN 0 AND 100)
    );
END;
GO

-- 2.2 What each admin did (approve, suspend, delete, ...)
IF OBJECT_ID(N'dbo.Admin_Action_Log', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Admin_Action_Log (
        log_id            INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Admin_Action_Log PRIMARY KEY,
        administrator_id  INT NULL,
        action_name       VARCHAR(50) NOT NULL,
        target_type       VARCHAR(30) NULL,
        target_id         INT NULL,
        details           NVARCHAR(500) NULL,
        created_at        DATETIME2(0) NOT NULL
            CONSTRAINT DF_Admin_Action_Log_created DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Admin_Action_Log_Admin
            FOREIGN KEY (administrator_id) REFERENCES dbo.Administrator (administrator_id)
    );
END;
GO

-- 2.3 Indexes for the admin screens
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Complaint_status'
               AND object_id = OBJECT_ID(N'dbo.Complaint'))
    CREATE INDEX IX_Complaint_status ON dbo.Complaint (complaint_status, created_at);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Booking_completed'
               AND object_id = OBJECT_ID(N'dbo.Booking'))
    CREATE INDEX IX_Booking_completed ON dbo.Booking (status, completed_at);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Notification_provider'
               AND object_id = OBJECT_ID(N'dbo.Notification'))
    CREATE INDEX IX_Notification_provider ON dbo.Notification (provider_id);
GO


/* =====================================================================
   3) HELPER FUNCTIONS
   ===================================================================== */

CREATE OR ALTER FUNCTION dbo.fn_Admin_IsActive (@administrator_id INT)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.Administrator
                             WHERE administrator_id = @administrator_id AND is_active = 1)
                THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_Admin_IsSuper (@administrator_id INT)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.Administrator
                             WHERE administrator_id = @administrator_id
                               AND is_active = 1 AND is_super_admin = 1)
                THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_CurrentCommissionRate ()
RETURNS DECIMAL(5,2)
AS
BEGIN
    RETURN ISNULL((SELECT TOP (1) rate_percent
                   FROM dbo.Commission_Rate
                   WHERE effective_from <= SYSDATETIME()
                   ORDER BY effective_from DESC, rate_id DESC), 0);
END;
GO


/* =====================================================================
   4) SEED DATA FOR THE ADMIN PART (runs once)
   ===================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.Commission_Rate)
BEGIN
    -- BCrypt hash of the TEST password  Admin@12345  (sample data only)
    DECLARE @hash VARCHAR(255) = '$2b$11$xGIOQris3XTNLdARQLdLru0a5iN1D1.Vvjgu3Fczg.0IfBHi4kRcO';
    DECLARE @now  DATETIME2(0) = SYSDATETIME();
    DECLARE @super_id INT = (SELECT MIN(administrator_id) FROM dbo.Administrator);

    -- admins: test password Admin@12345, first admin is the super admin
    UPDATE dbo.Administrator SET password_hash = @hash WHERE password_hash IS NULL;
    UPDATE dbo.Administrator SET is_super_admin = 1 WHERE administrator_id = @super_id;

    -- starting commission: 10% (matches the store owner seed bookings)
    INSERT INTO dbo.Commission_Rate (rate_percent, effective_from, set_by, note)
    VALUES (10.00, DATEADD(DAY, -60, @now), @super_id, N'Initial platform commission');

    -- save the rate on the bookings that already exist
    UPDATE dbo.Booking
       SET commission_rate = CASE WHEN price > 0
                                  THEN CAST(platform_commission * 100.0 / price AS DECIMAL(5,2))
                                  ELSE 10.00 END
     WHERE commission_rate IS NULL;

    -- spread sign-up dates so "new customers" stats show something
    UPDATE dbo.Customer
       SET created_at = DATEADD(DAY, -((customer_id % 8) * 7 + 3), @now);

    -- one locked customer to try "unlock account"
    UPDATE dbo.Customer
       SET failed_login_attempts = 5, locked_until = DATEADD(DAY, 1, @now)
     WHERE customer_id = (SELECT MAX(customer_id) FROM dbo.Customer);

    -- complaints linked to real bookings
    IF NOT EXISTS (SELECT 1 FROM dbo.Complaint WHERE booking_id IS NOT NULL)
    BEGIN
        INSERT INTO dbo.Complaint (complaint_status, complain_description, customer_id, booking_id, created_at, updated_at)
        SELECT v.complaint_status, v.complain_description, b.customer_id, b.booking_id,
               DATEADD(DAY, v.days_ago, @now), DATEADD(DAY, v.days_ago, @now)
        FROM (VALUES
                (4,  'Open',      N'I waited more than 20 minutes after my slot time.',        -2),
                (8,  'In Review', N'I was charged more than the price shown in the app.',       -5),
                (10, 'Open',      N'I found a scratch on the door after the wash.',              -1),
                (3,  'Open',      N'The service is taking much longer than the stated time.',    0)
             ) AS v (booking_id, complaint_status, complain_description, days_ago)
        JOIN dbo.Booking AS b ON b.booking_id = v.booking_id;

        INSERT INTO dbo.Complaint (complaint_status, complain_description, customer_id, booking_id,
                                   resolution_note, resolved_by, resolved_at, created_at, updated_at)
        SELECT 'Resolved', N'The mechanic was rude on the phone.', b.customer_id, b.booking_id,
               N'We talked to the store owner and the customer got an apology call.', @super_id,
               DATEADD(DAY, -6, @now), DATEADD(DAY, -8, @now), DATEADD(DAY, -6, @now)
        FROM dbo.Booking AS b
        WHERE b.booking_id = 2;
    END;

    -- customers who contacted an admin
    IF NOT EXISTS (SELECT 1 FROM dbo.Customer_Contacts_Administrator)
        INSERT INTO dbo.Customer_Contacts_Administrator (administrator_id, customer_id)
        SELECT a.administrator_id, c.customer_id
        FROM dbo.Administrator AS a
        JOIN dbo.Customer AS c
          ON c.customer_id % 2 = a.administrator_id % 2
        WHERE c.customer_id <= 4;
END;
GO


/* =====================================================================
   5) STORED PROCEDURES
   Every procedure takes @acting_admin_id = the admin who is logged in.
   Actions return one row: success (1/0) + reason, like the store owner part.
   ===================================================================== */

/* ---------------- 5.1 Admin accounts ---------------- */

CREATE OR ALTER PROCEDURE dbo.usp_Admin_Login
    @email         VARCHAR(150),
    @password_hash VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT administrator_id, addmin_name AS admin_name, email,
           is_super_admin, created_at
    FROM dbo.Administrator
    WHERE email = LOWER(LTRIM(RTRIM(@email)))
      AND password_hash = @password_hash
      AND is_active = 1;
END;
GO

-- Used by the API login (POST /api/auth/admin/login): returns the stored hash,
-- and the API checks the password with BCrypt. (usp_Admin_Login above compares
-- hashes directly, which cannot work with BCrypt; kept only for old callers.)
CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetLoginInfo
    @email VARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT administrator_id, addmin_name AS admin_name, email,
           password_hash, is_active, is_super_admin
    FROM dbo.Administrator
    WHERE email = LOWER(LTRIM(RTRIM(@email)));
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_Create
    @acting_admin_id INT,
    @admin_name      VARCHAR(100),
    @email           VARCHAR(150),
    @password_hash   VARCHAR(255),
    @is_super_admin  BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsSuper(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_SUPER_ADMIN' AS reason, CAST(NULL AS INT) AS administrator_id;
        RETURN;
    END

    SET @email = LOWER(LTRIM(RTRIM(@email)));

    IF @admin_name IS NULL OR LTRIM(RTRIM(@admin_name)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NAME_REQUIRED' AS reason, CAST(NULL AS INT) AS administrator_id;
        RETURN;
    END

    IF @password_hash IS NULL OR @password_hash = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'PASSWORD_REQUIRED' AS reason, CAST(NULL AS INT) AS administrator_id;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Administrator WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'EMAIL_TAKEN' AS reason, CAST(NULL AS INT) AS administrator_id;
        RETURN;
    END

    INSERT INTO dbo.Administrator (addmin_name, email, password_hash, is_super_admin, is_active, created_at, updated_at)
    VALUES (@admin_name, @email, @password_hash, ISNULL(@is_super_admin, 0), 1, SYSDATETIME(), SYSDATETIME());

    DECLARE @new_id INT = CAST(SCOPE_IDENTITY() AS INT);

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id, details)
    VALUES (@acting_admin_id, 'CREATE_ADMIN', 'Administrator', @new_id, @email);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @new_id AS administrator_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_List
    @acting_admin_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT administrator_id, addmin_name AS admin_name, email,
           is_super_admin, is_active, created_at, updated_at
    FROM dbo.Administrator
    ORDER BY is_active DESC, is_super_admin DESC, addmin_name;
END;
GO

-- an admin can edit himself; a super admin can edit anyone
CREATE OR ALTER PROCEDURE dbo.usp_Admin_UpdateProfile
    @acting_admin_id  INT,
    @administrator_id INT,
    @admin_name       VARCHAR(100),
    @email            VARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
       OR (@acting_admin_id <> @administrator_id AND dbo.fn_Admin_IsSuper(@acting_admin_id) = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Administrator WHERE administrator_id = @administrator_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_ADMIN' AS reason;
        RETURN;
    END

    SET @email = LOWER(LTRIM(RTRIM(@email)));

    IF @admin_name IS NULL OR LTRIM(RTRIM(@admin_name)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NAME_REQUIRED' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Administrator
               WHERE email = @email AND administrator_id <> @administrator_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'EMAIL_TAKEN' AS reason;
        RETURN;
    END

    UPDATE dbo.Administrator
       SET addmin_name = @admin_name, email = @email, updated_at = SYSDATETIME()
     WHERE administrator_id = @administrator_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- super admin only: turn another admin on / off
CREATE OR ALTER PROCEDURE dbo.usp_Admin_SetActive
    @acting_admin_id  INT,
    @administrator_id INT,
    @is_active        BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsSuper(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_SUPER_ADMIN' AS reason;
        RETURN;
    END

    IF @acting_admin_id = @administrator_id
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'CANNOT_CHANGE_SELF' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Administrator WHERE administrator_id = @administrator_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_ADMIN' AS reason;
        RETURN;
    END

    UPDATE dbo.Administrator
       SET is_active = @is_active, updated_at = SYSDATETIME()
     WHERE administrator_id = @administrator_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id)
    VALUES (@acting_admin_id, CASE WHEN @is_active = 1 THEN 'ACTIVATE_ADMIN' ELSE 'DEACTIVATE_ADMIN' END,
            'Administrator', @administrator_id);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- open an account that was locked after too many wrong passwords
CREATE OR ALTER PROCEDURE dbo.usp_Admin_UnlockCustomer
    @acting_admin_id INT,
    @customer_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CUSTOMER' AS reason;
        RETURN;
    END

    UPDATE dbo.Customer
       SET failed_login_attempts = 0, locked_until = NULL
     WHERE customer_id = @customer_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id)
    VALUES (@acting_admin_id, 'UNLOCK_CUSTOMER', 'Customer', @customer_id);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO


/* ---------------- 5.2 Platform management ---------------- */

CREATE OR ALTER PROCEDURE dbo.usp_Admin_ListCustomers
    @acting_admin_id INT,
    @search          NVARCHAR(100) = NULL,
    @include_deleted BIT = 0,
    @page            INT = 1,
    @page_size       INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @page IS NULL OR @page < 1 SET @page = 1;
    IF @page_size IS NULL OR @page_size NOT BETWEEN 1 AND 100 SET @page_size = 20;
    IF LTRIM(RTRIM(@search)) = '' SET @search = NULL;

    SELECT c.customer_id, c.name, c.email, c.phone_number, c.created_at,
           c.is_deleted, c.deleted_at, c.failed_login_attempts, c.locked_until,
           CAST(CASE WHEN c.locked_until > SYSDATETIME() THEN 1 ELSE 0 END AS BIT) AS is_locked,
           (SELECT COUNT(*) FROM dbo.Vehicle AS v WHERE v.customer_id = c.customer_id) AS vehicles_count,
           (SELECT COUNT(*) FROM dbo.Booking AS b
             WHERE b.customer_id = c.customer_id AND b.is_deleted = 0) AS bookings_count,
           COUNT(*) OVER () AS total_count
    FROM dbo.Customer AS c
    WHERE (@include_deleted = 1 OR c.is_deleted = 0)
      AND (@search IS NULL
           OR c.name LIKE '%' + @search + '%'
           OR c.email LIKE '%' + @search + '%'
           OR c.phone_number LIKE '%' + @search + '%')
    ORDER BY c.created_at DESC, c.customer_id DESC
    OFFSET (@page - 1) * @page_size ROWS
    FETCH NEXT @page_size ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetCustomerBookings
    @acting_admin_id INT,
    @customer_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT b.booking_id, b.status, b.scheduled_date, b.scheduled_time,
           b.price, b.commission_rate, b.platform_commission,
           b.price - b.platform_commission AS provider_earnings,
           b.created_at, b.completed_at, b.rejection_reason,
           s.name AS service_name, p.provider_id, p.service_name AS provider_name,
           sc.center_name, v.brand + ' ' + v.model AS vehicle, v.vehicle_number
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s           ON s.service_id = b.service_id
    JOIN dbo.Service_Provider AS p  ON p.provider_id = b.provider_id
    JOIN dbo.Service_Center AS sc   ON sc.center_id = b.center_id
    JOIN dbo.Vehicle AS v           ON v.vehicle_id = b.vehicle_id
    WHERE b.customer_id = @customer_id
      AND b.is_deleted = 0
    ORDER BY b.scheduled_date DESC, b.scheduled_time DESC;
END;
GO

-- soft delete: the row stays so the booking history stays correct
CREATE OR ALTER PROCEDURE dbo.usp_Admin_SoftDeleteCustomer
    @acting_admin_id INT,
    @customer_id     INT,
    @reason          NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CUSTOMER' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id AND is_deleted = 1)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'ALREADY_DELETED' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Booking
               WHERE customer_id = @customer_id AND is_deleted = 0
                 AND status IN ('Pending', 'Accepted', 'In Progress'))
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'HAS_ACTIVE_BOOKINGS' AS reason;
        RETURN;
    END

    UPDATE dbo.Customer
       SET is_deleted = 1, deleted_at = SYSDATETIME()
     WHERE customer_id = @customer_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id, details)
    VALUES (@acting_admin_id, 'DELETE_CUSTOMER', 'Customer', @customer_id, @reason);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_RestoreCustomer
    @acting_admin_id INT,
    @customer_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id AND is_deleted = 1)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_DELETED' AS reason;
        RETURN;
    END

    UPDATE dbo.Customer
       SET is_deleted = 0, deleted_at = NULL
     WHERE customer_id = @customer_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id)
    VALUES (@acting_admin_id, 'RESTORE_CUSTOMER', 'Customer', @customer_id);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- @status: NULL = all, or Pending / Approved / Rejected / Suspended
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ListProviders
    @acting_admin_id INT,
    @status          VARCHAR(20) = NULL,
    @search          NVARCHAR(100) = NULL,
    @page            INT = 1,
    @page_size       INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @page IS NULL OR @page < 1 SET @page = 1;
    IF @page_size IS NULL OR @page_size NOT BETWEEN 1 AND 100 SET @page_size = 20;
    IF LTRIM(RTRIM(@search)) = '' SET @search = NULL;

    SELECT p.provider_id, p.service_name AS provider_name, p.email, p.phone_number,
           p.service_address, c.Company_name AS category_name,
           p.approval_status, p.rejection_reason, p.suspension_reason,
           p.approved_at, p.suspended_at, p.created_at,
           (SELECT COUNT(*) FROM dbo.Service_Center AS sc
             WHERE sc.provider_id = p.provider_id AND sc.is_active = 1) AS active_centers,
           (SELECT COUNT(*) FROM dbo.Service AS s
             WHERE s.provider_id = p.provider_id AND s.is_active = 1) AS active_services,
           (SELECT COUNT(*) FROM dbo.Booking AS b
             WHERE b.provider_id = p.provider_id AND b.status = 'Completed' AND b.is_deleted = 0) AS completed_bookings,
           (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
              FROM dbo.Review AS r WHERE r.provider_id = p.provider_id) AS average_rating,
           COUNT(*) OVER () AS total_count
    FROM dbo.Service_Provider AS p
    JOIN dbo.Service_Category AS c ON c.Category_id = p.category_id
    WHERE p.is_deleted = 0
      AND (@status IS NULL OR p.approval_status = @status)
      AND (@search IS NULL
           OR p.service_name LIKE '%' + @search + '%'
           OR p.email LIKE '%' + @search + '%')
    ORDER BY CASE p.approval_status WHEN 'Pending' THEN 0 WHEN 'Suspended' THEN 1 ELSE 2 END,
             p.created_at DESC
    OFFSET (@page - 1) * @page_size ROWS
    FETCH NEXT @page_size ROWS ONLY;
END;
GO

-- approve / reject already exist in the store owner part
-- (usp_Admin_ApproveStoreOwner, usp_Admin_RejectStoreOwner)

CREATE OR ALTER PROCEDURE dbo.usp_Admin_SuspendProvider
    @acting_admin_id INT,
    @provider_id     INT,
    @reason          NVARCHAR(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @reason IS NULL OR LTRIM(RTRIM(@reason)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'REASON_REQUIRED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider
                   WHERE provider_id = @provider_id AND approval_status = 'Approved')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Provider
       SET approval_status = 'Suspended', suspension_reason = @reason,
           suspended_at = SYSDATETIME(), updated_at = SYSDATETIME()
     WHERE provider_id = @provider_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id, details)
    VALUES (@acting_admin_id, 'SUSPEND_PROVIDER', 'Provider', @provider_id, @reason);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_ReactivateProvider
    @acting_admin_id INT,
    @provider_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider
                   WHERE provider_id = @provider_id AND approval_status = 'Suspended' AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATE' AS reason;
        RETURN;
    END

    UPDATE dbo.Service_Provider
       SET approval_status = 'Approved', suspension_reason = NULL,
           suspended_at = NULL, updated_at = SYSDATETIME()
     WHERE provider_id = @provider_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id)
    VALUES (@acting_admin_id, 'REACTIVATE_PROVIDER', 'Provider', @provider_id);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- all bookings on the platform; every filter is optional
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ListBookings
    @acting_admin_id INT,
    @status          VARCHAR(20) = NULL,
    @provider_id     INT = NULL,
    @from_date       DATE = NULL,
    @to_date         DATE = NULL,
    @page            INT = 1,
    @page_size       INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @page IS NULL OR @page < 1 SET @page = 1;
    IF @page_size IS NULL OR @page_size NOT BETWEEN 1 AND 100 SET @page_size = 20;

    SELECT b.booking_id, b.status, b.scheduled_date, b.scheduled_time,
           b.price, b.commission_rate, b.platform_commission,
           b.price - b.platform_commission AS provider_earnings,
           b.created_at, b.completed_at,
           cu.customer_id, cu.name AS customer_name,
           p.provider_id, p.service_name AS provider_name,
           s.name AS service_name, sc.center_name,
           COUNT(*) OVER () AS total_count
    FROM dbo.Booking AS b
    JOIN dbo.Customer AS cu         ON cu.customer_id = b.customer_id
    JOIN dbo.Service_Provider AS p  ON p.provider_id = b.provider_id
    JOIN dbo.Service AS s           ON s.service_id = b.service_id
    JOIN dbo.Service_Center AS sc   ON sc.center_id = b.center_id
    WHERE b.is_deleted = 0
      AND (@status IS NULL OR b.status = @status)
      AND (@provider_id IS NULL OR b.provider_id = @provider_id)
      AND (@from_date IS NULL OR b.scheduled_date >= @from_date)
      AND (@to_date IS NULL OR b.scheduled_date <= @to_date)
    ORDER BY b.scheduled_date DESC, b.scheduled_time DESC
    OFFSET (@page - 1) * @page_size ROWS
    FETCH NEXT @page_size ROWS ONLY;
END;
GO

-- record that a customer contacted the logged-in admin
CREATE OR ALTER PROCEDURE dbo.usp_Admin_RecordCustomerContact
    @acting_admin_id INT,
    @customer_id     INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = @customer_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CUSTOMER' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer_Contacts_Administrator
                   WHERE administrator_id = @acting_admin_id AND customer_id = @customer_id)
        INSERT INTO dbo.Customer_Contacts_Administrator (administrator_id, customer_id)
        VALUES (@acting_admin_id, @customer_id);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- @administrator_id NULL = the logged-in admin
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ListContacts
    @acting_admin_id  INT,
    @administrator_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SET @administrator_id = ISNULL(@administrator_id, @acting_admin_id);

    SELECT cca.administrator_id, a.addmin_name AS admin_name,
           c.customer_id, c.name AS customer_name, c.email, c.phone_number
    FROM dbo.Customer_Contacts_Administrator AS cca
    JOIN dbo.Administrator AS a ON a.administrator_id = cca.administrator_id
    JOIN dbo.Customer AS c      ON c.customer_id = cca.customer_id
    WHERE cca.administrator_id = @administrator_id
    ORDER BY c.name;
END;
GO


/* ---------------- 5.3 Commission ---------------- */

CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetCommissionRate
    @acting_admin_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT TOP (1) r.rate_percent AS current_rate, r.effective_from,
           a.addmin_name AS set_by_name, r.note
    FROM dbo.Commission_Rate AS r
    LEFT JOIN dbo.Administrator AS a ON a.administrator_id = r.set_by
    WHERE r.effective_from <= SYSDATETIME()
    ORDER BY r.effective_from DESC, r.rate_id DESC;
END;
GO

-- super admin only. Applies to NEW bookings only; old bookings keep their rate.
CREATE OR ALTER PROCEDURE dbo.usp_Admin_SetCommissionRate
    @acting_admin_id INT,
    @rate_percent    DECIMAL(5,2),
    @note            NVARCHAR(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsSuper(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_SUPER_ADMIN' AS reason;
        RETURN;
    END

    IF @rate_percent IS NULL OR @rate_percent < 0 OR @rate_percent > 100
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_RATE' AS reason;
        RETURN;
    END

    INSERT INTO dbo.Commission_Rate (rate_percent, effective_from, set_by, note)
    VALUES (@rate_percent, SYSDATETIME(), @acting_admin_id, @note);

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, details)
    VALUES (@acting_admin_id, 'SET_COMMISSION', 'Commission',
            CAST(@rate_percent AS NVARCHAR(10)) + N'%');

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetCommissionHistory
    @acting_admin_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT r.rate_id, r.rate_percent, r.effective_from,
           a.addmin_name AS set_by_name, r.note
    FROM dbo.Commission_Rate AS r
    LEFT JOIN dbo.Administrator AS a ON a.administrator_id = r.set_by
    ORDER BY r.effective_from DESC, r.rate_id DESC;
END;
GO

-- platform share and store share of one booking
-- (counted in reports only when the booking is Completed)
CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetBookingCommission
    @acting_admin_id INT,
    @booking_id      INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT b.booking_id, b.status, b.price, b.commission_rate,
           b.platform_commission,
           b.price - b.platform_commission AS provider_earnings,
           CAST(CASE WHEN b.status = 'Completed' THEN 1 ELSE 0 END AS BIT) AS is_counted,
           b.completed_at, p.provider_id, p.service_name AS provider_name
    FROM dbo.Booking AS b
    JOIN dbo.Service_Provider AS p ON p.provider_id = b.provider_id
    WHERE b.booking_id = @booking_id
      AND b.is_deleted = 0;
END;
GO

-- total commission in a period (default: last 30 days)
-- result 1 = totals, result 2 = per store
CREATE OR ALTER PROCEDURE dbo.usp_Admin_CommissionReport
    @acting_admin_id INT,
    @from_date       DATE = NULL,
    @to_date         DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SET @to_date   = ISNULL(@to_date, CAST(SYSDATETIME() AS DATE));
    SET @from_date = ISNULL(@from_date, DATEADD(DAY, -29, @to_date));

    IF @from_date > @to_date
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_RANGE' AS reason;
        RETURN;
    END

    DECLARE @end DATETIME2(0) = DATEADD(DAY, 1, CAST(@to_date AS DATETIME2(0)));

    SELECT @from_date AS from_date, @to_date AS to_date,
           COUNT(*) AS completed_bookings,
           ISNULL(SUM(b.price), 0) AS total_revenue,
           ISNULL(SUM(b.platform_commission), 0) AS total_commission,
           ISNULL(SUM(b.price - b.platform_commission), 0) AS total_provider_earnings
    FROM dbo.Booking AS b
    WHERE b.status = 'Completed' AND b.is_deleted = 0
      AND b.completed_at >= @from_date AND b.completed_at < @end;

    SELECT p.provider_id, p.service_name AS provider_name,
           COUNT(*) AS completed_bookings,
           SUM(b.price) AS revenue,
           SUM(b.platform_commission) AS commission,
           SUM(b.price - b.platform_commission) AS provider_earnings
    FROM dbo.Booking AS b
    JOIN dbo.Service_Provider AS p ON p.provider_id = b.provider_id
    WHERE b.status = 'Completed' AND b.is_deleted = 0
      AND b.completed_at >= @from_date AND b.completed_at < @end
    GROUP BY p.provider_id, p.service_name
    ORDER BY commission DESC;
END;
GO

-- one store's earnings in a period. result 1 = summary, result 2 = bookings
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ProviderEarningsReport
    @acting_admin_id INT,
    @provider_id     INT,
    @from_date       DATE = NULL,
    @to_date         DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason;
        RETURN;
    END

    SET @to_date   = ISNULL(@to_date, CAST(SYSDATETIME() AS DATE));
    SET @from_date = ISNULL(@from_date, DATEADD(DAY, -29, @to_date));

    IF @from_date > @to_date
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_RANGE' AS reason;
        RETURN;
    END

    DECLARE @end DATETIME2(0) = DATEADD(DAY, 1, CAST(@to_date AS DATETIME2(0)));

    SELECT p.provider_id, p.service_name AS provider_name,
           @from_date AS from_date, @to_date AS to_date,
           COUNT(b.booking_id) AS completed_bookings,
           ISNULL(SUM(b.price), 0) AS revenue,
           ISNULL(SUM(b.platform_commission), 0) AS commission,
           ISNULL(SUM(b.price - b.platform_commission), 0) AS provider_earnings
    FROM dbo.Service_Provider AS p
    LEFT JOIN dbo.Booking AS b
           ON b.provider_id = p.provider_id
          AND b.status = 'Completed' AND b.is_deleted = 0
          AND b.completed_at >= @from_date AND b.completed_at < @end
    WHERE p.provider_id = @provider_id
    GROUP BY p.provider_id, p.service_name;

    SELECT b.booking_id, b.completed_at, s.name AS service_name, sc.center_name,
           cu.name AS customer_name, b.price, b.commission_rate,
           b.platform_commission, b.price - b.platform_commission AS provider_earnings
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s         ON s.service_id = b.service_id
    JOIN dbo.Service_Center AS sc ON sc.center_id = b.center_id
    JOIN dbo.Customer AS cu       ON cu.customer_id = b.customer_id
    WHERE b.provider_id = @provider_id
      AND b.status = 'Completed' AND b.is_deleted = 0
      AND b.completed_at >= @from_date AND b.completed_at < @end
    ORDER BY b.completed_at DESC;
END;
GO


/* ---------------- 5.4 Complaints ---------------- */

-- @status: NULL = all, or Open / In Review / Resolved
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ListComplaints
    @acting_admin_id INT,
    @status          VARCHAR(30) = NULL,
    @page            INT = 1,
    @page_size       INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @page IS NULL OR @page < 1 SET @page = 1;
    IF @page_size IS NULL OR @page_size NOT BETWEEN 1 AND 100 SET @page_size = 20;

    SELECT co.complaint_id, co.complaint_status, co.complain_description,
           co.created_at, co.resolved_at,
           cu.customer_id, cu.name AS customer_name,
           co.booking_id, p.provider_id, p.service_name AS provider_name,
           COUNT(*) OVER () AS total_count
    FROM dbo.Complaint AS co
    JOIN dbo.Customer AS cu              ON cu.customer_id = co.customer_id
    LEFT JOIN dbo.Booking AS b           ON b.booking_id = co.booking_id
    LEFT JOIN dbo.Service_Provider AS p  ON p.provider_id = b.provider_id
    WHERE (@status IS NULL OR co.complaint_status = @status)
    ORDER BY CASE co.complaint_status WHEN 'Open' THEN 0 WHEN 'In Review' THEN 1 ELSE 2 END,
             co.created_at DESC
    OFFSET (@page - 1) * @page_size ROWS
    FETCH NEXT @page_size ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetComplaint
    @acting_admin_id INT,
    @complaint_id    INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SELECT co.complaint_id, co.complaint_status, co.complain_description,
           co.created_at, co.updated_at,
           co.resolution_note, co.resolved_at, ra.addmin_name AS resolved_by_name,
           cu.customer_id, cu.name AS customer_name, cu.email AS customer_email,
           cu.phone_number AS customer_phone,
           b.booking_id, b.status AS booking_status, b.scheduled_date, b.scheduled_time, b.price,
           s.name AS service_name, sc.center_name,
           p.provider_id, p.service_name AS provider_name, p.phone_number AS provider_phone
    FROM dbo.Complaint AS co
    JOIN dbo.Customer AS cu              ON cu.customer_id = co.customer_id
    LEFT JOIN dbo.Administrator AS ra    ON ra.administrator_id = co.resolved_by
    LEFT JOIN dbo.Booking AS b           ON b.booking_id = co.booking_id
    LEFT JOIN dbo.Service AS s           ON s.service_id = b.service_id
    LEFT JOIN dbo.Service_Center AS sc   ON sc.center_id = b.center_id
    LEFT JOIN dbo.Service_Provider AS p  ON p.provider_id = b.provider_id
    WHERE co.complaint_id = @complaint_id;
END;
GO

-- move between Open and In Review. To close it use usp_Admin_ResolveComplaint.
CREATE OR ALTER PROCEDURE dbo.usp_Admin_UpdateComplaintStatus
    @acting_admin_id INT,
    @complaint_id    INT,
    @status          VARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @status NOT IN ('Open', 'In Review') OR @status IS NULL
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'INVALID_STATUS' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Complaint WHERE complaint_id = @complaint_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_COMPLAINT' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Complaint
               WHERE complaint_id = @complaint_id AND complaint_status = 'Resolved')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'ALREADY_RESOLVED' AS reason;
        RETURN;
    END

    UPDATE dbo.Complaint
       SET complaint_status = @status, updated_at = SYSDATETIME()
     WHERE complaint_id = @complaint_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id, details)
    VALUES (@acting_admin_id, 'COMPLAINT_STATUS', 'Complaint', @complaint_id, @status);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- close a complaint with a note. The customer gets a notification (trigger).
CREATE OR ALTER PROCEDURE dbo.usp_Admin_ResolveComplaint
    @acting_admin_id INT,
    @complaint_id    INT,
    @resolution_note NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    IF @resolution_note IS NULL OR LTRIM(RTRIM(@resolution_note)) = ''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOTE_REQUIRED' AS reason;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Complaint WHERE complaint_id = @complaint_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_COMPLAINT' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Complaint
               WHERE complaint_id = @complaint_id AND complaint_status = 'Resolved')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'ALREADY_RESOLVED' AS reason;
        RETURN;
    END

    UPDATE dbo.Complaint
       SET complaint_status = 'Resolved', resolution_note = @resolution_note,
           resolved_by = @acting_admin_id, resolved_at = SYSDATETIME(),
           updated_at = SYSDATETIME()
     WHERE complaint_id = @complaint_id;

    INSERT INTO dbo.Admin_Action_Log (administrator_id, action_name, target_type, target_id, details)
    VALUES (@acting_admin_id, 'RESOLVE_COMPLAINT', 'Complaint', @complaint_id, @resolution_note);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO


/* =====================================================================
   6) DASHBOARD VIEWS (all-time numbers)
   ===================================================================== */

-- one row with the main numbers
CREATE OR ALTER VIEW dbo.vw_Admin_DashboardSummary
AS
SELECT
    (SELECT COUNT(*) FROM dbo.Booking WHERE is_deleted = 0) AS total_bookings,
    (SELECT COUNT(*) FROM dbo.Booking WHERE is_deleted = 0 AND status = 'Pending') AS pending_bookings,
    (SELECT COUNT(*) FROM dbo.Booking WHERE is_deleted = 0 AND status IN ('Accepted', 'In Progress')) AS active_bookings,
    (SELECT COUNT(*) FROM dbo.Booking WHERE is_deleted = 0 AND status = 'Completed') AS completed_bookings,
    (SELECT COUNT(*) FROM dbo.Booking WHERE is_deleted = 0 AND status IN ('Cancelled', 'Rejected')) AS cancelled_or_rejected,
    (SELECT COUNT(*) FROM dbo.Customer WHERE is_deleted = 0) AS total_customers,
    (SELECT COUNT(*) FROM dbo.Customer
      WHERE is_deleted = 0 AND created_at >= DATEADD(DAY, -30, SYSDATETIME())) AS new_customers_30_days,
    (SELECT COUNT(*) FROM dbo.Service_Provider WHERE is_deleted = 0 AND approval_status = 'Approved') AS approved_providers,
    (SELECT COUNT(*) FROM dbo.Service_Provider WHERE is_deleted = 0 AND approval_status = 'Pending') AS providers_waiting_approval,
    (SELECT COUNT(*) FROM dbo.Service_Provider WHERE is_deleted = 0 AND approval_status = 'Suspended') AS suspended_providers,
    (SELECT COUNT(*) FROM dbo.Complaint WHERE complaint_status <> 'Resolved') AS open_complaints,
    (SELECT ISNULL(SUM(price), 0) FROM dbo.Booking WHERE is_deleted = 0 AND status = 'Completed') AS total_revenue,
    (SELECT ISNULL(SUM(platform_commission), 0) FROM dbo.Booking WHERE is_deleted = 0 AND status = 'Completed') AS total_commission,
    (SELECT ISNULL(SUM(price - platform_commission), 0) FROM dbo.Booking WHERE is_deleted = 0 AND status = 'Completed') AS total_provider_earnings,
    dbo.fn_CurrentCommissionRate() AS current_commission_rate;
GO

CREATE OR ALTER VIEW dbo.vw_Admin_BookingsByStatus
AS
SELECT status, COUNT(*) AS bookings_count
FROM dbo.Booking
WHERE is_deleted = 0
GROUP BY status;
GO

-- every service with how often it was booked (sort by bookings_count for "top services")
CREATE OR ALTER VIEW dbo.vw_Admin_ServiceStats
AS
SELECT s.service_id, s.name AS service_name, c.Company_name AS category_name,
       p.provider_id, p.service_name AS provider_name, s.price, s.is_active,
       COUNT(b.booking_id) AS bookings_count,
       SUM(CASE WHEN b.status = 'Completed' THEN 1 ELSE 0 END) AS completed_count,
       ISNULL(SUM(CASE WHEN b.status = 'Completed' THEN b.price END), 0) AS revenue,
       (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
          FROM dbo.Review AS r WHERE r.service_id = s.service_id) AS average_rating
FROM dbo.Service AS s
JOIN dbo.Service_Category AS c  ON c.Category_id = s.category_id
JOIN dbo.Service_Provider AS p  ON p.provider_id = s.provider_id
LEFT JOIN dbo.Booking AS b      ON b.service_id = s.service_id AND b.is_deleted = 0
GROUP BY s.service_id, s.name, c.Company_name, p.provider_id, p.service_name, s.price, s.is_active;
GO

-- every store with rating and money (sort by average_rating for "top stores")
CREATE OR ALTER VIEW dbo.vw_Admin_ProviderStats
AS
SELECT p.provider_id, p.service_name AS provider_name, p.approval_status,
       (SELECT COUNT(*) FROM dbo.Review AS r WHERE r.provider_id = p.provider_id) AS review_count,
       (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
          FROM dbo.Review AS r WHERE r.provider_id = p.provider_id) AS average_rating,
       (SELECT COUNT(*) FROM dbo.Booking AS b
         WHERE b.provider_id = p.provider_id AND b.is_deleted = 0 AND b.status = 'Completed') AS completed_bookings,
       (SELECT ISNULL(SUM(b.price), 0) FROM dbo.Booking AS b
         WHERE b.provider_id = p.provider_id AND b.is_deleted = 0 AND b.status = 'Completed') AS revenue,
       (SELECT ISNULL(SUM(b.platform_commission), 0) FROM dbo.Booking AS b
         WHERE b.provider_id = p.provider_id AND b.is_deleted = 0 AND b.status = 'Completed') AS commission,
       (SELECT ISNULL(SUM(b.price - b.platform_commission), 0) FROM dbo.Booking AS b
         WHERE b.provider_id = p.provider_id AND b.is_deleted = 0 AND b.status = 'Completed') AS provider_earnings
FROM dbo.Service_Provider AS p
WHERE p.is_deleted = 0;
GO

CREATE OR ALTER VIEW dbo.vw_Admin_MonthlyRevenue
AS
SELECT YEAR(completed_at)  AS [year],
       MONTH(completed_at) AS [month],
       COUNT(*) AS completed_bookings,
       SUM(price) AS revenue,
       SUM(platform_commission) AS commission,
       SUM(price - platform_commission) AS provider_earnings
FROM dbo.Booking
WHERE is_deleted = 0 AND status = 'Completed' AND completed_at IS NOT NULL
GROUP BY YEAR(completed_at), MONTH(completed_at);
GO

CREATE OR ALTER VIEW dbo.vw_Admin_NewCustomersByMonth
AS
SELECT YEAR(created_at) AS [year], MONTH(created_at) AS [month], COUNT(*) AS new_customers
FROM dbo.Customer
WHERE is_deleted = 0
GROUP BY YEAR(created_at), MONTH(created_at);
GO

-- for the customer search (Person 2): only services of approved, not suspended stores
CREATE OR ALTER VIEW dbo.vw_Public_ActiveServices
AS
SELECT s.service_id, s.name, s.description, s.price, s.duration,
       s.category_id, c.Company_name AS category_name,
       p.provider_id, p.service_name AS provider_name
FROM dbo.Service AS s
JOIN dbo.Service_Provider AS p  ON p.provider_id = s.provider_id
JOIN dbo.Service_Category AS c  ON c.Category_id = s.category_id
WHERE s.is_active = 1
  AND p.is_deleted = 0
  AND p.approval_status = 'Approved';
GO

-- dashboard for a period (default: last 30 days)
-- result 1 = summary, 2 = bookings by status, 3 = top services, 4 = top stores
CREATE OR ALTER PROCEDURE dbo.usp_Admin_GetDashboard
    @acting_admin_id INT,
    @from_date       DATE = NULL,
    @to_date         DATE = NULL,
    @top             INT = 5
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Admin_IsActive(@acting_admin_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason;
        RETURN;
    END

    SET @to_date   = ISNULL(@to_date, CAST(SYSDATETIME() AS DATE));
    SET @from_date = ISNULL(@from_date, DATEADD(DAY, -29, @to_date));
    IF @top IS NULL OR @top NOT BETWEEN 1 AND 50 SET @top = 5;

    DECLARE @start DATETIME2(0) = CAST(@from_date AS DATETIME2(0));
    DECLARE @end   DATETIME2(0) = DATEADD(DAY, 1, CAST(@to_date AS DATETIME2(0)));

    SELECT @from_date AS from_date, @to_date AS to_date,
           (SELECT COUNT(*) FROM dbo.Booking
             WHERE is_deleted = 0 AND created_at >= @start AND created_at < @end) AS new_bookings,
           (SELECT COUNT(*) FROM dbo.Booking
             WHERE is_deleted = 0 AND status = 'Completed'
               AND completed_at >= @start AND completed_at < @end) AS completed_bookings,
           (SELECT ISNULL(SUM(price), 0) FROM dbo.Booking
             WHERE is_deleted = 0 AND status = 'Completed'
               AND completed_at >= @start AND completed_at < @end) AS revenue,
           (SELECT ISNULL(SUM(platform_commission), 0) FROM dbo.Booking
             WHERE is_deleted = 0 AND status = 'Completed'
               AND completed_at >= @start AND completed_at < @end) AS commission,
           (SELECT COUNT(*) FROM dbo.Customer
             WHERE is_deleted = 0 AND created_at >= @start AND created_at < @end) AS new_customers,
           (SELECT COUNT(*) FROM dbo.Complaint
             WHERE created_at >= @start AND created_at < @end) AS new_complaints;

    SELECT status, COUNT(*) AS bookings_count
    FROM dbo.Booking
    WHERE is_deleted = 0 AND created_at >= @start AND created_at < @end
    GROUP BY status
    ORDER BY bookings_count DESC;

    SELECT TOP (@top) s.service_id, s.name AS service_name, p.service_name AS provider_name,
           COUNT(*) AS bookings_count
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s          ON s.service_id = b.service_id
    JOIN dbo.Service_Provider AS p ON p.provider_id = b.provider_id
    WHERE b.is_deleted = 0 AND b.created_at >= @start AND b.created_at < @end
    GROUP BY s.service_id, s.name, p.service_name
    ORDER BY bookings_count DESC, s.name;

    SELECT TOP (@top) provider_id, provider_name, average_rating, review_count, completed_bookings
    FROM dbo.vw_Admin_ProviderStats
    WHERE approval_status = 'Approved' AND review_count > 0
    ORDER BY average_rating DESC, review_count DESC;
END;
GO


/* =====================================================================
   7) TRIGGERS (things that happen by themselves)
   ===================================================================== */

-- 7.1 a new booking takes the current commission rate automatically
CREATE OR ALTER TRIGGER dbo.trg_Booking_SetCommission
ON dbo.Booking
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted WHERE commission_rate IS NULL) RETURN;

    DECLARE @rate DECIMAL(5,2) = dbo.fn_CurrentCommissionRate();

    UPDATE b
       SET commission_rate = @rate,
           platform_commission = ROUND(b.price * @rate / 100.0, 2)
    FROM dbo.Booking AS b
    JOIN inserted AS i ON i.booking_id = b.booking_id
    WHERE i.commission_rate IS NULL;
END;
GO

-- 7.2 tell the customer when an admin starts reviewing or resolves the complaint
CREATE OR ALTER TRIGGER dbo.trg_Complaint_Notify
ON dbo.Complaint
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT i.customer_id,
           CASE i.complaint_status
                WHEN 'Resolved'
                    THEN N'Your complaint #' + CAST(i.complaint_id AS NVARCHAR(10))
                         + N' has been resolved. ' + ISNULL(i.resolution_note, N'')
                ELSE N'Your complaint #' + CAST(i.complaint_id AS NVARCHAR(10))
                     + N' is now being reviewed by our team.'
           END,
           'Unread', GETDATE(), i.customer_id, 'Customer', NULL, 'Complaint', i.complaint_id
    FROM inserted AS i
    JOIN deleted AS d ON d.complaint_id = i.complaint_id
    WHERE i.complaint_status <> d.complaint_status
      AND i.complaint_status IN ('Resolved', 'In Review');
END;
GO

-- 7.3 tell the store owner when his store is approved / rejected / suspended / reactivated
CREATE OR ALTER TRIGGER dbo.trg_Provider_NotifyStatus
ON dbo.Service_Provider
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT i.provider_id,
           CASE
                WHEN i.approval_status = 'Approved' AND d.approval_status = 'Suspended'
                    THEN N'Your store has been reactivated. Your services are visible again.'
                WHEN i.approval_status = 'Approved'
                    THEN N'Your store has been approved. You can now receive bookings.'
                WHEN i.approval_status = 'Rejected'
                    THEN N'Your store application was rejected. Reason: ' + ISNULL(i.rejection_reason, N'-')
                ELSE N'Your store has been suspended. Reason: ' + ISNULL(i.suspension_reason, N'-')
           END,
           'Unread', GETDATE(), NULL, 'Provider', i.provider_id, 'StoreStatus', i.provider_id
    FROM inserted AS i
    JOIN deleted AS d ON d.provider_id = i.provider_id
    WHERE i.approval_status <> d.approval_status
      AND i.approval_status IN ('Approved', 'Rejected', 'Suspended');
END;
GO


/* =====================================================================
   7b) NOTIFICATIONS (the bell in the app) for customers, store owners and admins
       @user_type is 'Customer', 'Provider' or 'Admin', @user_id is their id
       (the API takes both from the login token).
       Unread = any status that is not 'Read' (old rows use 'Sent' / 'Unread').
   ===================================================================== */

CREATE OR ALTER PROCEDURE dbo.usp_Notification_List
    @user_type   VARCHAR(20),
    @user_id     INT,
    @unread_only BIT = 0,
    @page        INT = 1,
    @page_size   INT = 20
AS
BEGIN
    SET NOCOUNT ON;

    IF @page IS NULL OR @page < 1 SET @page = 1;
    IF @page_size IS NULL OR @page_size NOT BETWEEN 1 AND 100 SET @page_size = 20;

    SELECT n.notification_id,
           n.notification_message AS message,
           ISNULL(n.notification_status, 'Unread') AS status,
           CAST(CASE WHEN n.notification_status = 'Read' THEN 1 ELSE 0 END AS BIT) AS is_read,
           n.notification_date AS sent_at,
           n.notification_type AS type,
           n.related_id,
           COUNT(*) OVER () AS total_count
    FROM dbo.Notification AS n
    WHERE ((@user_type = 'Customer' AND n.recipient_type = 'Customer' AND n.customer_id = @user_id)
        OR (@user_type = 'Provider' AND n.recipient_type = 'Provider' AND n.provider_id = @user_id)
        OR (@user_type = 'Admin'    AND n.recipient_type = 'Admin'    AND n.recipient_id = @user_id))
      AND (ISNULL(@unread_only, 0) = 0 OR ISNULL(n.notification_status, '') <> 'Read')
    ORDER BY n.notification_date DESC, n.notification_id DESC
    OFFSET (@page - 1) * @page_size ROWS FETCH NEXT @page_size ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Notification_UnreadCount
    @user_type VARCHAR(20),
    @user_id   INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT COUNT(*) AS unread_count
    FROM dbo.Notification AS n
    WHERE ((@user_type = 'Customer' AND n.recipient_type = 'Customer' AND n.customer_id = @user_id)
        OR (@user_type = 'Provider' AND n.recipient_type = 'Provider' AND n.provider_id = @user_id)
        OR (@user_type = 'Admin'    AND n.recipient_type = 'Admin'    AND n.recipient_id = @user_id))
      AND ISNULL(n.notification_status, '') <> 'Read';
END;
GO

-- @notification_id = NULL marks ALL of this user's notifications as read
CREATE OR ALTER PROCEDURE dbo.usp_Notification_MarkRead
    @user_type       VARCHAR(20),
    @user_id         INT,
    @notification_id INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @notification_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM dbo.Notification AS n
        WHERE n.notification_id = @notification_id
          AND ((@user_type = 'Customer' AND n.recipient_type = 'Customer' AND n.customer_id = @user_id)
            OR (@user_type = 'Provider' AND n.recipient_type = 'Provider' AND n.provider_id = @user_id)
            OR (@user_type = 'Admin'    AND n.recipient_type = 'Admin'    AND n.recipient_id = @user_id)))
    BEGIN
        -- not found, or it belongs to someone else
        SELECT CAST(0 AS BIT) AS success, 'NOT_FOUND' AS reason, 0 AS marked;
        RETURN;
    END

    UPDATE n
       SET notification_status = 'Read'
    FROM dbo.Notification AS n
    WHERE ((@user_type = 'Customer' AND n.recipient_type = 'Customer' AND n.customer_id = @user_id)
        OR (@user_type = 'Provider' AND n.recipient_type = 'Provider' AND n.provider_id = @user_id)
        OR (@user_type = 'Admin'    AND n.recipient_type = 'Admin'    AND n.recipient_id = @user_id))
      AND (@notification_id IS NULL OR n.notification_id = @notification_id)
      AND ISNULL(n.notification_status, '') <> 'Read';

    DECLARE @marked INT = @@ROWCOUNT;
    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @marked AS marked;
END;
GO


-- Bookings: new booking -> the store; status changes -> the customer
-- (Cancelled goes to both). Works whoever changes the booking (app, SSMS, ...).
CREATE OR ALTER TRIGGER dbo.trg_Booking_Notify
ON dbo.Booking
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- new booking -> store owner
    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT i.provider_id,
           N'New booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' from ' + ISNULL(c.name, N'a customer')
             + N': ' + ISNULL(s.name, N'service') + N' on ' + CONVERT(NVARCHAR(10), i.scheduled_date, 23)
             + N' at ' + LEFT(CONVERT(NVARCHAR(8), i.scheduled_time, 108), 5) + N'.',
           'Unread', GETDATE(), NULL, 'Provider', i.provider_id, 'Booking', i.booking_id
    FROM inserted AS i
    LEFT JOIN deleted AS d ON d.booking_id = i.booking_id
    LEFT JOIN dbo.Customer AS c ON c.customer_id = i.customer_id
    LEFT JOIN dbo.Service  AS s ON s.service_id  = i.service_id
    WHERE d.booking_id IS NULL AND i.is_deleted = 0;

    -- status changed -> customer
    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT i.customer_id,
           CASE i.status
                WHEN 'Accepted'    THEN N'Your booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' at ' + ISNULL(p.service_name, N'the store')
                                        + N' was accepted. See you on ' + CONVERT(NVARCHAR(10), i.scheduled_date, 23)
                                        + N' at ' + LEFT(CONVERT(NVARCHAR(8), i.scheduled_time, 108), 5) + N'.'
                WHEN 'Rejected'    THEN N'Your booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' at ' + ISNULL(p.service_name, N'the store')
                                        + N' was rejected. Reason: ' + ISNULL(i.rejection_reason, N'-')
                WHEN 'In Progress' THEN N'Work on your car has started (booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N').'
                WHEN 'Completed'   THEN N'Your booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' at ' + ISNULL(p.service_name, N'the store')
                                        + N' is completed. Please rate the service.'
                ELSE                    N'Your booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' was cancelled.'
           END,
           'Unread', GETDATE(), i.customer_id, 'Customer', NULL, 'Booking', i.booking_id
    FROM inserted AS i
    JOIN deleted AS d ON d.booking_id = i.booking_id
    LEFT JOIN dbo.Service_Provider AS p ON p.provider_id = i.provider_id
    WHERE i.status <> d.status
      AND i.status IN ('Accepted', 'Rejected', 'In Progress', 'Completed', 'Cancelled');

    -- cancelled -> store owner too
    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT i.provider_id,
           N'Booking #' + CAST(i.booking_id AS NVARCHAR(10)) + N' from ' + ISNULL(c.name, N'a customer') + N' was cancelled.',
           'Unread', GETDATE(), NULL, 'Provider', i.provider_id, 'Booking', i.booking_id
    FROM inserted AS i
    JOIN deleted AS d ON d.booking_id = i.booking_id
    LEFT JOIN dbo.Customer AS c ON c.customer_id = i.customer_id
    WHERE i.status = 'Cancelled' AND d.status <> 'Cancelled';
END;
GO

-- A store owner signs up (Pending) -> every active admin
CREATE OR ALTER TRIGGER dbo.trg_Provider_NotifyAdmins
ON dbo.Service_Provider
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT a.administrator_id,
           N'New store request: ' + i.service_name + N' (' + i.email + N') is waiting for approval.',
           'Unread', GETDATE(), NULL, 'Admin', NULL, 'NewStore', i.provider_id
    FROM inserted AS i
    CROSS JOIN dbo.Administrator AS a
    WHERE i.approval_status = 'Pending' AND a.is_active = 1;
END;
GO

-- A customer sends a complaint -> every active admin
CREATE OR ALTER TRIGGER dbo.trg_Complaint_NotifyAdmins
ON dbo.Complaint
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT a.administrator_id,
           N'New complaint #' + CAST(i.complaint_id AS NVARCHAR(10)) + N' from ' + ISNULL(c.name, N'a customer')
             + N': ' + LEFT(ISNULL(i.complain_description, N''), 120),
           'Unread', GETDATE(), NULL, 'Admin', NULL, 'NewComplaint', i.complaint_id
    FROM inserted AS i
    LEFT JOIN dbo.Customer AS c ON c.customer_id = i.customer_id
    CROSS JOIN dbo.Administrator AS a
    WHERE a.is_active = 1;
END;
GO


/* =====================================================================
   7c) STORE OWNER SIGN-UP AND LOGIN (used by the API: POST /api/auth/provider/register
       and /api/auth/provider/login). Sign-up itself is usp_StoreOwner_Register
       (store owner file); the API hashes the password with BCrypt first.
       A store that is Pending / Rejected / Suspended CAN log in (to see its status
       and the reason), but it does not appear to customers or get bookings.
   ===================================================================== */

CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetLoginInfo
    @email VARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.provider_id, p.service_name, p.email, p.password_hash,
           p.approval_status, p.rejection_reason, p.suspension_reason,
           p.failed_login_attempts, p.locked_until
    FROM dbo.Service_Provider AS p
    WHERE p.email = LOWER(LTRIM(RTRIM(@email)))
      AND p.is_deleted = 0;
END;
GO

-- After each login try: @success = 1 clears the counter; 0 adds one and,
-- at 5 wrong tries in a row, locks the account for 15 minutes.
CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_RecordLoginResult
    @provider_id INT,
    @success     BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF @success = 1
        UPDATE dbo.Service_Provider
           SET failed_login_attempts = 0, locked_until = NULL
         WHERE provider_id = @provider_id;
    ELSE
        UPDATE dbo.Service_Provider
           SET failed_login_attempts = CASE WHEN failed_login_attempts + 1 >= 5 THEN 0
                                            ELSE failed_login_attempts + 1 END,
               locked_until = CASE WHEN failed_login_attempts + 1 >= 5
                                   THEN DATEADD(MINUTE, 15, SYSDATETIME()) ELSE locked_until END
         WHERE provider_id = @provider_id;

    SELECT failed_login_attempts, locked_until
    FROM dbo.Service_Provider WHERE provider_id = @provider_id;
END;
GO

-- The store's status right now (Pending / Approved / Rejected / Suspended) + reasons
CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_GetStatus
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.provider_id, p.service_name, p.approval_status,
           p.rejection_reason, p.suspension_reason, p.approved_at, p.suspended_at
    FROM dbo.Service_Provider AS p
    WHERE p.provider_id = @provider_id AND p.is_deleted = 0;
END;
GO


/* =====================================================================
   8) TEST (everything runs inside a transaction and is rolled back,
      so the data stays as it was). Set @run_tests = 0 to skip.
   ===================================================================== */
DECLARE @run_tests BIT = 1;

IF @run_tests = 1
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;

    DECLARE @hash VARCHAR(255) = '$2b$11$xGIOQris3XTNLdARQLdLru0a5iN1D1.Vvjgu3Fczg.0IfBHi4kRcO';
    DECLARE @super INT = (SELECT MIN(administrator_id) FROM dbo.Administrator WHERE is_super_admin = 1);
    DECLARE @normal INT = (SELECT MIN(administrator_id) FROM dbo.Administrator WHERE is_super_admin = 0);
    DECLARE @complaint INT = (SELECT MIN(complaint_id) FROM dbo.Complaint WHERE complaint_status <> 'Resolved');
    DECLARE @locked INT = (SELECT MAX(customer_id) FROM dbo.Customer);

    PRINT '--- login as super admin (expect 1 row)';
    EXEC dbo.usp_Admin_Login 'hossam.admin@carapp.com', @hash;

    PRINT '--- normal admin tries to create an admin (expect NOT_SUPER_ADMIN)';
    EXEC dbo.usp_Admin_Create @normal, 'Test Admin', 'test.admin@carapp.com', @hash;

    PRINT '--- super admin creates an admin (expect OK)';
    EXEC dbo.usp_Admin_Create @super, 'Test Admin', 'test.admin@carapp.com', @hash;

    PRINT '--- dashboard';
    SELECT * FROM dbo.vw_Admin_DashboardSummary;
    EXEC dbo.usp_Admin_GetDashboard @super;

    PRINT '--- commission: 10% -> 12.5% (expect OK, then 12.50)';
    EXEC dbo.usp_Admin_SetCommissionRate @super, 12.5, N'Test change';
    EXEC dbo.usp_Admin_GetCommissionRate @super;
    EXEC dbo.usp_Admin_CommissionReport @super;

    PRINT '--- suspend store 2 (expect OK + a provider notification)';
    EXEC dbo.usp_Admin_SuspendProvider @super, 2, N'Test suspension';
    SELECT TOP (1) * FROM dbo.Notification WHERE recipient_type = 'Provider' ORDER BY notification_id DESC;
    EXEC dbo.usp_Admin_ReactivateProvider @super, 2;

    PRINT '--- resolve a complaint (expect OK + a customer notification)';
    EXEC dbo.usp_Admin_ResolveComplaint @super, @complaint, N'Refund issued to the customer.';
    SELECT TOP (1) * FROM dbo.Notification WHERE recipient_type = 'Customer' ORDER BY notification_id DESC;

    PRINT '--- store 2 notifications: list, unread count, mark all read (expect unread 0 at the end)';
    EXEC dbo.usp_Notification_List 'Provider', 2;
    EXEC dbo.usp_Notification_UnreadCount 'Provider', 2;
    EXEC dbo.usp_Notification_MarkRead 'Provider', 2;
    EXEC dbo.usp_Notification_UnreadCount 'Provider', 2;

    PRINT '--- store 2 tries to read a customer notification (expect NOT_FOUND)';
    DECLARE @cust_note INT = (SELECT TOP (1) notification_id FROM dbo.Notification WHERE recipient_type = 'Customer');
    EXEC dbo.usp_Notification_MarkRead 'Provider', 2, @cust_note;

    PRINT '--- unlock the locked customer (expect OK)';
    EXEC dbo.usp_Admin_UnlockCustomer @super, @locked;

    PRINT '--- lists';
    EXEC dbo.usp_Admin_ListCustomers @super;
    EXEC dbo.usp_Admin_ListProviders @super, @status = 'Pending';
    EXEC dbo.usp_Admin_ListComplaints @super;

    ROLLBACK TRANSACTION;
    PRINT '--- tests finished, all test changes were rolled back';
END;
GO

SET NOEXEC OFF;
GO


/* =====================================================================
   NOTES FOR THE FRONT END / .NET (what to call)

   Every admin procedure's first parameter is @acting_admin_id
   (the admin who is logged in). If that admin is not allowed, it
   returns one row: success = 0, reason = NOT_ALLOWED / NOT_SUPER_ADMIN.

   Login ............ POST /api/auth/admin/login  (uses usp_Admin_GetLoginInfo + BCrypt)
                      Store owners: POST /api/auth/provider/register, /api/auth/provider/login,
                      GET /api/auth/provider/status (usp_StoreOwner_GetLoginInfo /
                      usp_StoreOwner_RecordLoginResult / usp_StoreOwner_GetStatus)
                      Test admins: hossam.admin@carapp.com / dina.admin@carapp.com, password Admin@12345
   Admins ........... usp_Admin_Create, usp_Admin_List, usp_Admin_UpdateProfile,
                      usp_Admin_SetActive (super admin only)
   Customers ........ usp_Admin_ListCustomers (search, paging), usp_Admin_GetCustomerBookings,
                      usp_Admin_SoftDeleteCustomer, usp_Admin_RestoreCustomer,
                      usp_Admin_UnlockCustomer
   Stores ........... usp_Admin_ListProviders (status filter), usp_Admin_SuspendProvider,
                      usp_Admin_ReactivateProvider
                      (approve / reject: usp_Admin_ApproveStoreOwner /
                       usp_Admin_RejectStoreOwner in the store owner file)
   Bookings ......... usp_Admin_ListBookings (status, store, dates, paging)
   Contacts ......... usp_Admin_RecordCustomerContact, usp_Admin_ListContacts
   Commission ....... usp_Admin_GetCommissionRate, usp_Admin_SetCommissionRate (super),
                      usp_Admin_GetCommissionHistory, usp_Admin_GetBookingCommission,
                      usp_Admin_CommissionReport, usp_Admin_ProviderEarningsReport
   Complaints ....... usp_Admin_ListComplaints, usp_Admin_GetComplaint,
                      usp_Admin_UpdateComplaintStatus (Open / In Review),
                      usp_Admin_ResolveComplaint
   Notifications .... (customers, store owners and admins: the bell in the app)
                      sent by triggers: store status, complaint status, bookings,
                      new store request + new complaint (admins), chat messages (chat_part.sql)
                      usp_Notification_List, usp_Notification_UnreadCount,
                      usp_Notification_MarkRead (one, or all when the id is NULL)
                      API: GET /api/notifications, GET /api/notifications/unread-count,
                           PUT /api/notifications/{id}/read, PUT /api/notifications/read-all
   Dashboard ........ usp_Admin_GetDashboard (period) and the views:
                      vw_Admin_DashboardSummary, vw_Admin_BookingsByStatus,
                      vw_Admin_ServiceStats, vw_Admin_ProviderStats,
                      vw_Admin_MonthlyRevenue, vw_Admin_NewCustomersByMonth

   For other team members:
   - New bookings get their commission automatically (trigger), so the
     booking insert does not need to calculate it. Use SCOPE_IDENTITY()
     to get the new booking id (an OUTPUT clause without INTO fails on
     a table with a trigger).
   - Customer search should read from vw_Public_ActiveServices so that
     suspended stores do not show up.
   - Customer.is_deleted = 1 means the account was deleted by an admin.
   - Complaint now has booking_id; pass it when a customer submits a complaint.
   ===================================================================== */

GO

/* ===================== chat_part.sql ===================== */
/* =====================================================================
   CHAT PART
   Chat between a customer and a store owner (service provider),
   plus the data the AI needs to suggest replies or answer by itself.

   RUN ORDER:
     1) CREATE DATABASE carsserivcedb (first lines of CARSAPP_DB_CREATION_SQL.sql)
     2) store_owner_part_all_clean.sql
     3) admin_part.sql
     4) chat_part.sql          (this file)

   Every change is "add only if missing", so running it twice is safe.
   ===================================================================== */

USE carsserivcedb;
GO

SET NOCOUNT ON;
GO

/* ---------------------------------------------------------------------
   0) Safety check: needs the new Booking / Service_Provider shape.
   --------------------------------------------------------------------- */
IF COL_LENGTH(N'dbo.Booking', N'customer_id') IS NULL
   OR COL_LENGTH(N'dbo.Service_Provider', N'approval_status') IS NULL
   OR COL_LENGTH(N'dbo.Customer', N'is_deleted') IS NULL
BEGIN
    RAISERROR(N'chat_part.sql: run store_owner_part_all_clean.sql and admin_part.sql first. Nothing was changed.', 16, 1);
    SET NOEXEC ON;
END;
GO


/* =====================================================================
   1) TABLES
   ===================================================================== */

-- One conversation per (customer, store)
IF OBJECT_ID(N'dbo.Chat_Conversation', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Chat_Conversation (
        conversation_id  INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Chat_Conversation PRIMARY KEY,
        customer_id      INT NOT NULL,
        provider_id      INT NOT NULL,
        created_at       DATETIME2(0) NOT NULL
            CONSTRAINT DF_Chat_Conversation_created DEFAULT (SYSDATETIME()),
        last_message_at  DATETIME2(0) NULL,
        CONSTRAINT FK_Chat_Conversation_Customer
            FOREIGN KEY (customer_id) REFERENCES dbo.Customer (customer_id),
        CONSTRAINT FK_Chat_Conversation_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id),
        CONSTRAINT UQ_Chat_Conversation_pair UNIQUE (customer_id, provider_id)
    );
END;
GO

-- sender_type: Customer / Provider / AI (AI = automatic reply for the store)
IF OBJECT_ID(N'dbo.Chat_Message', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Chat_Message (
        message_id       INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Chat_Message PRIMARY KEY,
        conversation_id  INT NOT NULL,
        sender_type      VARCHAR(10) NOT NULL,
        sender_id        INT NOT NULL,
        message_text     NVARCHAR(2000) NOT NULL,
        booking_id       INT NULL,
        is_ai_generated  BIT NOT NULL
            CONSTRAINT DF_Chat_Message_ai DEFAULT (0),
        is_read          BIT NOT NULL
            CONSTRAINT DF_Chat_Message_read DEFAULT (0),
        sent_at          DATETIME2(0) NOT NULL
            CONSTRAINT DF_Chat_Message_sent DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Chat_Message_Conversation
            FOREIGN KEY (conversation_id) REFERENCES dbo.Chat_Conversation (conversation_id),
        CONSTRAINT FK_Chat_Message_Booking
            FOREIGN KEY (booking_id) REFERENCES dbo.Booking (booking_id),
        CONSTRAINT CK_Chat_Message_sender
            CHECK (sender_type IN ('Customer', 'Provider', 'AI')),
        CONSTRAINT CK_Chat_Message_text
            CHECK (LEN(message_text) > 0)
    );
END;
GO

-- The store owner's "AI replies for me" switch
IF OBJECT_ID(N'dbo.Chat_Provider_Settings', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Chat_Provider_Settings (
        provider_id         INT NOT NULL
            CONSTRAINT PK_Chat_Provider_Settings PRIMARY KEY,
        auto_reply_enabled  BIT NOT NULL
            CONSTRAINT DF_Chat_Provider_Settings_auto DEFAULT (0),
        updated_at          DATETIME2(0) NOT NULL
            CONSTRAINT DF_Chat_Provider_Settings_updated DEFAULT (SYSDATETIME()),
        CONSTRAINT FK_Chat_Provider_Settings_Provider
            FOREIGN KEY (provider_id) REFERENCES dbo.Service_Provider (provider_id)
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Chat_Message_conversation'
               AND object_id = OBJECT_ID(N'dbo.Chat_Message'))
    CREATE INDEX IX_Chat_Message_conversation
        ON dbo.Chat_Message (conversation_id, message_id);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Chat_Conversation_provider'
               AND object_id = OBJECT_ID(N'dbo.Chat_Conversation'))
    CREATE INDEX IX_Chat_Conversation_provider
        ON dbo.Chat_Conversation (provider_id, last_message_at);
GO


/* =====================================================================
   2) HELPER: is this user part of this conversation?
      @user_type: 'Customer' or 'Provider'
   ===================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_Chat_IsMember
    (@conversation_id INT, @user_type VARCHAR(10), @user_id INT)
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (
                    SELECT 1 FROM dbo.Chat_Conversation
                    WHERE conversation_id = @conversation_id
                      AND ((@user_type = 'Customer' AND customer_id = @user_id)
                        OR (@user_type = 'Provider' AND provider_id = @user_id)))
                THEN 1 ELSE 0 END;
END;
GO


/* =====================================================================
   3) PROCEDURES
   Actions return one row: success (1/0) + reason, like the other parts.
   ===================================================================== */

-- Open the conversation between a customer and a store (create it if missing)
CREATE OR ALTER PROCEDURE dbo.usp_Chat_OpenConversation
    @customer_id INT,
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Customer
                   WHERE customer_id = @customer_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_CUSTOMER' AS reason, CAST(NULL AS INT) AS conversation_id;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider
                   WHERE provider_id = @provider_id AND is_deleted = 0 AND approval_status = 'Approved')
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason, CAST(NULL AS INT) AS conversation_id;
        RETURN;
    END

    DECLARE @id INT = (SELECT conversation_id FROM dbo.Chat_Conversation
                       WHERE customer_id = @customer_id AND provider_id = @provider_id);

    IF @id IS NULL
    BEGIN
        BEGIN TRY
            INSERT INTO dbo.Chat_Conversation (customer_id, provider_id)
            VALUES (@customer_id, @provider_id);
            SET @id = CAST(SCOPE_IDENTITY() AS INT);
        END TRY
        BEGIN CATCH
            -- opened at the same moment by another request
            SET @id = (SELECT conversation_id FROM dbo.Chat_Conversation
                       WHERE customer_id = @customer_id AND provider_id = @provider_id);
        END CATCH
    END

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @id AS conversation_id;
END;
GO

-- Conversation list for a customer or a store, newest first, with unread count
CREATE OR ALTER PROCEDURE dbo.usp_Chat_ListConversations
    @user_type VARCHAR(10),
    @user_id   INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT c.conversation_id, c.customer_id, cu.name AS customer_name,
           c.provider_id, p.service_name AS provider_name,
           c.created_at, c.last_message_at,
           lm.message_text AS last_message_text, lm.sender_type AS last_message_sender,
           (SELECT COUNT(*) FROM dbo.Chat_Message AS m
             WHERE m.conversation_id = c.conversation_id
               AND m.is_read = 0
               AND ((@user_type = 'Customer' AND m.sender_type IN ('Provider', 'AI'))
                 OR (@user_type = 'Provider' AND m.sender_type = 'Customer'))) AS unread_count
    FROM dbo.Chat_Conversation AS c
    JOIN dbo.Customer AS cu         ON cu.customer_id = c.customer_id
    JOIN dbo.Service_Provider AS p  ON p.provider_id = c.provider_id
    OUTER APPLY (SELECT TOP (1) m.message_text, m.sender_type
                 FROM dbo.Chat_Message AS m
                 WHERE m.conversation_id = c.conversation_id
                 ORDER BY m.message_id DESC) AS lm
    WHERE (@user_type = 'Customer' AND c.customer_id = @user_id)
       OR (@user_type = 'Provider' AND c.provider_id = @user_id)
    ORDER BY ISNULL(c.last_message_at, c.created_at) DESC;
END;
GO

-- One conversation's header (only for its customer or store)
CREATE OR ALTER PROCEDURE dbo.usp_Chat_GetConversation
    @conversation_id INT,
    @user_type       VARCHAR(10),
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT c.conversation_id, c.customer_id, cu.name AS customer_name,
           c.provider_id, p.service_name AS provider_name,
           c.created_at, c.last_message_at,
           CAST(ISNULL(s.auto_reply_enabled, 0) AS BIT) AS auto_reply_enabled
    FROM dbo.Chat_Conversation AS c
    JOIN dbo.Customer AS cu         ON cu.customer_id = c.customer_id
    JOIN dbo.Service_Provider AS p  ON p.provider_id = c.provider_id
    LEFT JOIN dbo.Chat_Provider_Settings AS s ON s.provider_id = c.provider_id
    WHERE c.conversation_id = @conversation_id
      AND dbo.fn_Chat_IsMember(@conversation_id, @user_type, @user_id) = 1;
END;
GO

-- Messages of a conversation, oldest first.
-- @before_message_id: load older messages (paging up). NULL = the latest ones.
CREATE OR ALTER PROCEDURE dbo.usp_Chat_GetMessages
    @conversation_id   INT,
    @user_type         VARCHAR(10),
    @user_id           INT,
    @before_message_id INT = NULL,
    @limit             INT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Chat_IsMember(@conversation_id, @user_type, @user_id) = 0 RETURN;
    IF @limit IS NULL OR @limit NOT BETWEEN 1 AND 200 SET @limit = 50;

    SELECT x.message_id, x.conversation_id, x.sender_type, x.sender_id,
           x.message_text, x.booking_id, x.is_ai_generated, x.is_read, x.sent_at
    FROM (SELECT TOP (@limit) m.*
          FROM dbo.Chat_Message AS m
          WHERE m.conversation_id = @conversation_id
            AND (@before_message_id IS NULL OR m.message_id < @before_message_id)
          ORDER BY m.message_id DESC) AS x
    ORDER BY x.message_id;
END;
GO

-- Send a message.
-- @sender_type 'Customer' / 'Provider', or 'AI' (automatic reply; @sender_id = the store id)
-- @is_ai_generated = 1 when the store owner sent an AI suggestion
CREATE OR ALTER PROCEDURE dbo.usp_Chat_SendMessage
    @conversation_id INT,
    @sender_type     VARCHAR(10),
    @sender_id       INT,
    @message_text    NVARCHAR(2000),
    @booking_id      INT = NULL,
    @is_ai_generated BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @member_type VARCHAR(10) = CASE WHEN @sender_type = 'AI' THEN 'Provider' ELSE @sender_type END;

    IF @sender_type NOT IN ('Customer', 'Provider', 'AI')
       OR dbo.fn_Chat_IsMember(@conversation_id, @member_type, @sender_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason, CAST(NULL AS INT) AS message_id;
        RETURN;
    END

    SET @message_text = LTRIM(RTRIM(@message_text));
    IF @message_text IS NULL OR @message_text = N''
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'EMPTY_MESSAGE' AS reason, CAST(NULL AS INT) AS message_id;
        RETURN;
    END

    -- a booking can be mentioned only if it is between this customer and this store
    IF @booking_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM dbo.Booking AS b
        JOIN dbo.Chat_Conversation AS c
          ON c.customer_id = b.customer_id AND c.provider_id = b.provider_id
        WHERE b.booking_id = @booking_id AND c.conversation_id = @conversation_id)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_BOOKING' AS reason, CAST(NULL AS INT) AS message_id;
        RETURN;
    END

    INSERT INTO dbo.Chat_Message
        (conversation_id, sender_type, sender_id, message_text, booking_id, is_ai_generated)
    VALUES
        (@conversation_id, @sender_type, @sender_id, @message_text, @booking_id,
         CASE WHEN @sender_type = 'AI' THEN 1 ELSE ISNULL(@is_ai_generated, 0) END);

    DECLARE @message_id INT = CAST(SCOPE_IDENTITY() AS INT);

    UPDATE dbo.Chat_Conversation
       SET last_message_at = SYSDATETIME()
     WHERE conversation_id = @conversation_id;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, m.message_id, m.conversation_id,
           m.sender_type, m.sender_id, m.message_text, m.booking_id,
           m.is_ai_generated, m.is_read, m.sent_at
    FROM dbo.Chat_Message AS m
    WHERE m.message_id = @message_id;
END;
GO

-- Mark the other side's messages as read
CREATE OR ALTER PROCEDURE dbo.usp_Chat_MarkAsRead
    @conversation_id INT,
    @user_type       VARCHAR(10),
    @user_id         INT
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_Chat_IsMember(@conversation_id, @user_type, @user_id) = 0
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'NOT_ALLOWED' AS reason, 0 AS marked_count;
        RETURN;
    END

    UPDATE dbo.Chat_Message
       SET is_read = 1
     WHERE conversation_id = @conversation_id
       AND is_read = 0
       AND ((@user_type = 'Customer' AND sender_type IN ('Provider', 'AI'))
         OR (@user_type = 'Provider' AND sender_type = 'Customer'));

    DECLARE @marked INT = @@ROWCOUNT;

    -- the "new message" notification for this conversation is read too
    IF COL_LENGTH(N'dbo.Notification', N'notification_type') IS NOT NULL
        UPDATE dbo.Notification
           SET notification_status = 'Read'
         WHERE notification_type = 'ChatMessage'
           AND related_id = @conversation_id
           AND recipient_type = @user_type
           AND ((@user_type = 'Customer' AND customer_id = @user_id)
             OR (@user_type = 'Provider' AND provider_id = @user_id))
           AND ISNULL(notification_status, '') <> 'Read';

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason, @marked AS marked_count;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Chat_GetAutoReply
    @provider_id INT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT @provider_id AS provider_id,
           CAST(ISNULL((SELECT auto_reply_enabled FROM dbo.Chat_Provider_Settings
                        WHERE provider_id = @provider_id), 0) AS BIT) AS auto_reply_enabled;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Chat_SetAutoReply
    @provider_id INT,
    @enabled     BIT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = @provider_id AND is_deleted = 0)
    BEGIN
        SELECT CAST(0 AS BIT) AS success, 'UNKNOWN_PROVIDER' AS reason;
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM dbo.Chat_Provider_Settings WHERE provider_id = @provider_id)
        UPDATE dbo.Chat_Provider_Settings
           SET auto_reply_enabled = @enabled, updated_at = SYSDATETIME()
         WHERE provider_id = @provider_id;
    ELSE
        INSERT INTO dbo.Chat_Provider_Settings (provider_id, auto_reply_enabled)
        VALUES (@provider_id, @enabled);

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

-- Everything the AI needs to answer for the store in this conversation.
-- result 1 = store + customer, 2 = services, 3 = free slots,
-- 4 = centers, 5 = customer's cars, 6 = customer's bookings with this store,
-- 7 = last messages (oldest first)
CREATE OR ALTER PROCEDURE dbo.usp_Chat_GetAiContext
    @conversation_id INT,
    @message_count   INT = 12
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @customer_id INT, @provider_id INT;
    SELECT @customer_id = customer_id, @provider_id = provider_id
    FROM dbo.Chat_Conversation WHERE conversation_id = @conversation_id;

    IF @provider_id IS NULL RETURN;
    IF @message_count IS NULL OR @message_count NOT BETWEEN 1 AND 50 SET @message_count = 12;

    DECLARE @today DATE = CAST(SYSDATETIME() AS DATE);

    -- 1
    SELECT p.provider_id, p.service_name AS provider_name, p.phone_number AS provider_phone,
           p.service_address AS provider_address, p.description AS provider_description,
           cat.Company_name AS category_name,
           (SELECT CAST(ISNULL(AVG(CAST(r.rating AS DECIMAL(4,2))), 0) AS DECIMAL(3,2))
              FROM dbo.Review AS r WHERE r.provider_id = p.provider_id) AS average_rating,
           cu.customer_id, cu.name AS customer_name
    FROM dbo.Service_Provider AS p
    JOIN dbo.Service_Category AS cat ON cat.Category_id = p.category_id
    CROSS JOIN dbo.Customer AS cu
    WHERE p.provider_id = @provider_id AND cu.customer_id = @customer_id;

    -- 2
    SELECT s.name, s.description, s.price, s.duration
    FROM dbo.Service AS s
    WHERE s.provider_id = @provider_id AND s.is_active = 1
    ORDER BY s.name;

    -- 3
    SELECT TOP (20) a.[date] AS slot_date, a.available_time AS slot_time
    FROM dbo.Service_Availability AS a
    WHERE a.provider_id = @provider_id AND a.is_booked = 0 AND a.is_active = 1
      AND (a.[date] > @today
           OR (a.[date] = @today AND a.available_time > CAST(SYSDATETIME() AS TIME(0))))
    ORDER BY a.[date], a.available_time;

    -- 4
    SELECT sc.center_name, sc.contact_info, l.street, l.city, l.area
    FROM dbo.Service_Center AS sc
    OUTER APPLY (SELECT TOP (1) street, city, area FROM dbo.Location
                 WHERE center_id = sc.center_id ORDER BY is_primary DESC, location_id) AS l
    WHERE sc.provider_id = @provider_id AND sc.is_active = 1;

    -- 5
    SELECT v.brand, v.model, v.publish_year, v.vehicle_character
    FROM dbo.Vehicle AS v
    WHERE v.customer_id = @customer_id;

    -- 6
    SELECT TOP (5) b.booking_id, b.status, b.scheduled_date, b.scheduled_time,
           s.name AS service_name, b.price
    FROM dbo.Booking AS b
    JOIN dbo.Service AS s ON s.service_id = b.service_id
    WHERE b.customer_id = @customer_id AND b.provider_id = @provider_id AND b.is_deleted = 0
    ORDER BY b.scheduled_date DESC, b.scheduled_time DESC;

    -- 7
    SELECT x.sender_type, x.message_text, x.sent_at
    FROM (SELECT TOP (@message_count) m.message_id, m.sender_type, m.message_text, m.sent_at
          FROM dbo.Chat_Message AS m
          WHERE m.conversation_id = @conversation_id
          ORDER BY m.message_id DESC) AS x
    ORDER BY x.message_id;
END;
GO


/* =====================================================================
   4) SEED DATA (runs once, only if there are no conversations yet)
   Customer 1 <-> Store 1 is the pair the API uses for testing.
   ===================================================================== */
IF NOT EXISTS (SELECT 1 FROM dbo.Chat_Conversation)
   AND EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = 1)
   AND EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = 1)
BEGIN
    DECLARE @now DATETIME2(0) = SYSDATETIME();
    DECLARE @c1 INT, @c2 INT, @c3 INT;

    INSERT INTO dbo.Chat_Conversation (customer_id, provider_id, created_at, last_message_at)
    VALUES (1, 1, DATEADD(DAY, -2, @now), DATEADD(MINUTE, -30, @now));
    SET @c1 = CAST(SCOPE_IDENTITY() AS INT);

    INSERT INTO dbo.Chat_Message (conversation_id, sender_type, sender_id, message_text, is_read, sent_at) VALUES
        (@c1, 'Customer', 1, N'السلام عليكم، العربية الكورولا بتاعتي بتعمل صوت في الفرامل لما بدوس جامد.', 1, DATEADD(DAY, -2, @now)),
        (@c1, 'Provider', 1, N'وعليكم السلام يا أستاذ أحمد، غالباً محتاجة فحص فرامل. الفحص عندنا بـ 200 جنيه وبياخد نص ساعة.', 1, DATEADD(MINUTE, 20, DATEADD(DAY, -2, @now))),
        (@c1, 'Customer', 1, N'تمام، وهل فيه مواعيد بكرة الصبح؟', 0, DATEADD(MINUTE, -30, @now));

    IF EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = 2)
    BEGIN
        INSERT INTO dbo.Chat_Conversation (customer_id, provider_id, created_at, last_message_at)
        VALUES (2, 1, DATEADD(DAY, -5, @now), DATEADD(DAY, -4, @now));
        SET @c2 = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO dbo.Chat_Message (conversation_id, sender_type, sender_id, message_text, is_read, sent_at) VALUES
            (@c2, 'Customer', 2, N'Hi, how long does an oil change take?', 1, DATEADD(DAY, -5, @now)),
            (@c2, 'Provider', 1, N'Hello Sara, about 45 minutes, and it costs 350 EGP.', 1, DATEADD(DAY, -4, @now));
    END

    IF EXISTS (SELECT 1 FROM dbo.Customer WHERE customer_id = 3)
       AND EXISTS (SELECT 1 FROM dbo.Service_Provider WHERE provider_id = 2 AND approval_status = 'Approved')
    BEGIN
        INSERT INTO dbo.Chat_Conversation (customer_id, provider_id, created_at, last_message_at)
        VALUES (3, 2, DATEADD(DAY, -1, @now), DATEADD(HOUR, -20, @now));
        SET @c3 = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO dbo.Chat_Message (conversation_id, sender_type, sender_id, message_text, is_read, sent_at) VALUES
            (@c3, 'Customer', 3, N'التنظيف الداخلي بيشمل الشنطة؟', 1, DATEADD(DAY, -1, @now)),
            (@c3, 'Provider', 2, N'أيوه بيشمل الكراسي والدواسات والشنطة.', 0, DATEADD(HOUR, -20, @now));
    END
END;
GO

/* =====================================================================
   5) NOTIFICATION FOR A NEW CHAT MESSAGE
   One unread "new message" notification per conversation: if there is
   already one, it is updated (newest text) instead of adding many.
   Opening the conversation (usp_Chat_MarkAsRead) marks it as read.
   ===================================================================== */
CREATE OR ALTER TRIGGER dbo.trg_ChatMessage_Notify
ON dbo.Chat_Message
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- who gets it: the other side of the conversation
    DECLARE @msg TABLE (conversation_id INT PRIMARY KEY, to_type VARCHAR(10), to_id INT, text NVARCHAR(400));

    INSERT INTO @msg (conversation_id, to_type, to_id, text)
    SELECT x.conversation_id, x.to_type, x.to_id, x.text
    FROM (
        SELECT i.conversation_id,
               CASE WHEN i.sender_type = 'Customer' THEN 'Provider' ELSE 'Customer' END AS to_type,
               CASE WHEN i.sender_type = 'Customer' THEN cv.provider_id ELSE cv.customer_id END AS to_id,
               N'New message from '
                 + CASE WHEN i.sender_type = 'Customer' THEN ISNULL(c.name, N'a customer')
                        ELSE ISNULL(p.service_name, N'the store') END
                 + N': ' + LEFT(i.message_text, 120) AS text,
               ROW_NUMBER() OVER (PARTITION BY i.conversation_id ORDER BY i.message_id DESC) AS rn
        FROM inserted AS i
        JOIN dbo.Chat_Conversation AS cv ON cv.conversation_id = i.conversation_id
        LEFT JOIN dbo.Customer AS c ON c.customer_id = cv.customer_id
        LEFT JOIN dbo.Service_Provider AS p ON p.provider_id = cv.provider_id
    ) AS x
    WHERE x.rn = 1;

    -- already an unread one for this conversation -> refresh it
    UPDATE n
       SET notification_message = m.text, notification_date = GETDATE()
    FROM dbo.Notification AS n
    JOIN @msg AS m ON n.notification_type = 'ChatMessage' AND n.related_id = m.conversation_id
                  AND n.recipient_type = m.to_type
                  AND ((m.to_type = 'Customer' AND n.customer_id = m.to_id)
                    OR (m.to_type = 'Provider' AND n.provider_id = m.to_id))
    WHERE ISNULL(n.notification_status, '') <> 'Read';

    -- otherwise add a new one
    INSERT INTO dbo.Notification
        (recipient_id, notification_message, notification_status, notification_date,
         customer_id, recipient_type, provider_id, notification_type, related_id)
    SELECT m.to_id, m.text, 'Unread', GETDATE(),
           CASE WHEN m.to_type = 'Customer' THEN m.to_id END, m.to_type,
           CASE WHEN m.to_type = 'Provider' THEN m.to_id END,
           'ChatMessage', m.conversation_id
    FROM @msg AS m
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.Notification AS n
        WHERE n.notification_type = 'ChatMessage' AND n.related_id = m.conversation_id
          AND n.recipient_type = m.to_type
          AND ((m.to_type = 'Customer' AND n.customer_id = m.to_id)
            OR (m.to_type = 'Provider' AND n.provider_id = m.to_id))
          AND ISNULL(n.notification_status, '') <> 'Read');
END;
GO

SET NOEXEC OFF;
GO

GO
