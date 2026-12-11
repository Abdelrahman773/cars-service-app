/* =====================================================
   Store owner part - schema, data and queries
   Run top to bottom on SQL Server
   ===================================================== */

/* ------------------- 1. Schema ------------------- */
/* ==========================================================================
   CSAI202 - Database Systems | Car service booking platform
   Store owner part - File 1 of 3: schema

   SQL Server 2019 or newer (Azure SQL works too).

   How to run
     1. Run 00_create_database.sql once, or open the database yourself.
     2. Run this file inside that database.
     3. Run 02_seed.sql for demo data, then 03_queries.sql for the queries.

   This file is safe to run twice: every object is created only if missing.
   There are no GO batch separators, so it runs in any client.

   What changed compared with the team script, and why
     * Location had no primary key, so two centers could share an address row
       and nothing could reference a location. It now has location_id as key.
       (Its missing comma before FOREIGN KEY is accepted by SQL Server, but it
       is a real error in MySQL and PostgreSQL, so it is written with the
       comma here.)
     * Service_Provider had no email, password or approval status, so store
       owner registration and admin approval had nowhere to live. Added.
     * Service_Provider.service_address was VARCHAR(50); widened, because a
       full address does not fit in 50 characters.
     * Service_Center.locations was free text that duplicated the Location
       table. Dropped, Location is the single source for an address.
     * Booking only knew a provider and an admin: no customer, vehicle,
       service, price, time or status. All added, with a status flow.
     * Review was linked to the customer only, so a review could not belong to
       a store or a service. Added provider_id, service_id, booking_id.
     * Added created_at / updated_at, is_active / is_deleted, checks and
       indexes, which the team script had none of.

   Shared tables (Customer, Vehicle, Service_Category, Administrator,
   Appointment, Review) are created only when they do not exist, so this file
   also runs on top of the team database without touching what is there.
   ========================================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;

/* ==========================================================================
   1. Shared tables owned by the customer and admin side
   ========================================================================== */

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
    -- Categories are created and maintained by the admin side only.
    CREATE TABLE dbo.Service_Category (
        Category_id   INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service_Category PRIMARY KEY,
        Company_name  VARCHAR(50) NOT NULL
    );
END;

IF OBJECT_ID(N'dbo.Administrator', N'U') IS NULL
BEGIN
    -- addmin_name is spelled the way the team script spells it, so the two
    -- scripts stay compatible. Rename it in one place if the team agrees.
    CREATE TABLE dbo.Administrator (
        administrator_id  INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Administrator PRIMARY KEY,
        addmin_name       VARCHAR(100) NOT NULL,
        email             VARCHAR(150) NOT NULL
            CONSTRAINT UQ_Administrator_email UNIQUE
    );
END;

/* ==========================================================================
   2. Store owner account and profile
   ========================================================================== */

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
        -- Registration puts the account in Pending. An admin moves it to
        -- Approved or Rejected, and only Approved accounts can log in.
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

/* ==========================================================================
   3. Centers and their addresses
   ========================================================================== */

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

/* ==========================================================================
   4. Mechanics, one row per mechanic working at a center
   ========================================================================== */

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

/* ==========================================================================
   5. Services the store sells, under admin-made categories
   ========================================================================== */

IF OBJECT_ID(N'dbo.Service', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Service (
        service_id   INT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Service PRIMARY KEY,
        name         NVARCHAR(100) NOT NULL,
        description  NVARCHAR(MAX) NULL,
        price        DECIMAL(10,2) NOT NULL,
        duration     INT NULL,               -- minutes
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

/* ==========================================================================
   6. Availability slots the store opens for booking
   ========================================================================== */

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

/* ==========================================================================
   7. Bookings: the store side of an appointment
   ========================================================================== */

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
        -- The admin who handles the booking, kept from the team design.
        administrator_id     INT NULL,
        scheduled_date       DATE NOT NULL,
        scheduled_time       TIME(0) NOT NULL,
        price                DECIMAL(10,2) NOT NULL,
        platform_commission  DECIMAL(10,2) NOT NULL
            CONSTRAINT DF_Booking_commission DEFAULT (0),
        -- Pending -> Accepted -> In Progress -> Completed
        -- Pending -> Rejected (with a reason), Pending/Accepted -> Cancelled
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

/* ==========================================================================
   8. Appointment, kept from the team design as the calendar row of a booking
      The status here always mirrors Booking.status (03_queries.sql updates
      both in the same statement, so they cannot drift).
   ========================================================================== */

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

/* ==========================================================================
   9. Review, extended so a review belongs to a store, a service and a booking
   ========================================================================== */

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
    -- The team table already exists: add the three columns the store side
    -- needs, without touching the columns that are already there.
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

/* ==========================================================================
   10. Indexes for the screens the store owner uses
   ========================================================================== */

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


/* ------------------- 2. Data --------------------- */
/* ==========================================================================
   CSAI202 - Database Systems | Car service booking platform
   Store owner part - File 2 of 3: demo data

   Run after 01_schema.sql, inside the same database.
   Safe to run twice: the whole block is skipped when the store owner table
   already has rows.

   Dates are relative to the day you run it, so "today's schedule" always has
   something in it. Demo login for every approved store: owner@<store>.example
   with the password Store@1234 (the hash below is a real BCrypt hash, so an
   ASP.NET Core backend with BCrypt.Verify accepts it).
   ========================================================================== */

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF NOT EXISTS (SELECT 1 FROM dbo.Service_Provider)
BEGIN
    DECLARE @today   DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @hash    VARCHAR(255) = '$2b$10$uIkqN.jQszNrd9iUD.LA2uIAmesm6DVZYNWGUQI/oIW/FWmSTAHn6'; -- Store@1234
    DECLARE @now     DATETIME2(0) = SYSDATETIME();

    /* ---------- customers and their cars (customer side, for bookings) ---- */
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

    /* ---------- categories (admin side) and admins ------------------------ */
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

    /* ---------- store owner accounts -------------------------------------- */
    -- Four approved stores, one waiting for approval, one rejected.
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

    /* ---------- centers and their addresses -------------------------------- */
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

    /* ---------- mechanics -------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Mechanic ON;
    INSERT INTO dbo.Mechanic (mechanic_id, mechanic_name, specialization, national_id, mechanic_address, center_id, is_active, created_at, updated_at) VALUES
        (1, N'محمد سعيد',    N'Engine Repair',    '29001011234567', N'15 Haram St, Giza',   1, 1, DATEADD(DAY, -40, @now), @now),
        (2, N'Hassan Ali',   N'Brakes',           '28505021234568', N'3 Dokki St, Giza',    1, 1, DATEADD(DAY, -38, @now), @now),
        (3, N'Mostafa Adel', N'Electrical',       '29203151234569', N'9 Faisal St, Giza',   2, 1, DATEADD(DAY, -30, @now), @now),
        (4, N'Tarek Nabil',  N'Car Detailing',    '29507201234570', N'21 Maadi St, Cairo',  3, 1, DATEADD(DAY, -35, @now), @now),
        (5, N'Wael Fouad',   N'Tires',            '28811111234571', N'5 Nasr City, Cairo',  4, 1, DATEADD(DAY, -30, @now), @now),
        (6, N'Samir Gamal',  N'Body Work',        '28004041234572', N'18 Maadi, Cairo',     5, 1, DATEADD(DAY, -20, @now), @now),
        (7, N'Khaled Ezzat', N'Painting',         '29109091234573', N'40 Corniche, Cairo',  5, 1, DATEADD(DAY, -20, @now), @now),
        (8, N'Ashraf Lotfy', N'Air Conditioning', '29306061234574', N'11 Faisal St, Giza',  2, 0, DATEADD(DAY, -25, @now), @now);
    SET IDENTITY_INSERT dbo.Mechanic OFF;

    /* ---------- services ---------------------------------------------------- */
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

    /* ---------- availability: a full week for QuickFix, two days for Sparkle */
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

    /* ---------- bookings, one in every status ------------------------------- */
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

    -- The calendar row of each booking, status kept in sync with the booking.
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

    -- Slots that a live booking already took are marked as booked.
    UPDATE a
       SET a.is_booked = 1
    FROM dbo.Service_Availability AS a
    JOIN dbo.Booking AS b
      ON b.provider_id = a.provider_id
     AND b.scheduled_date = a.[date]
     AND b.scheduled_time = a.available_time
    WHERE b.status IN ('Pending', 'Accepted', 'In Progress', 'Completed');

    /* ---------- reviews of the stores' services ----------------------------- */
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


/* ------------------- 3. Queries ------------------ */
/* ==========================================================================
   CSAI202 - Database Systems | Car service booking platform
   Store owner part - File 3 of 3: the named queries

   Every screen of the store owner app maps to one procedure below, so the
   .NET backend only has to call EXEC dbo.usp_... with the parameters.

   Run after 01_schema.sql and 02_seed.sql, inside the same database.
   Run this file in SSMS or Azure Data Studio: CREATE PROCEDURE must be the
   first statement of its batch, so the procedures are separated by GO, which
   those clients understand. Everything is CREATE OR ALTER, so re-running the
   file just replaces the procedures.

   Convention used by every procedure
     * the first parameter is always @provider_id, so one store can never read
       or change another store's rows
     * a change returns one row: success (bit), reason (text), and the id
     * 'INVALID_STATE' means the booking is not in the status that step needs
   ========================================================================== */

USE carsserivcedb;
GO

/* --------------------------------------------------------------------------
   1. Registration: creates the store account in Pending, waiting for an admin
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   2. Login: returns the store when email and password hash match.
      No row means wrong email or password. A row whose approval_status is not
      Approved means the account exists but is still Pending or was Rejected.
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   3. Store profile of the signed-in owner
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   4. Edit the store profile (name, phone, address, description, category)
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   5. Dashboard: one row of counters, then the next few bookings to handle
      -------------------------------------------------------------------------- */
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

    -- What needs the owner today: pending requests and today's appointments.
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

/* --------------------------------------------------------------------------
   6. Categories the admin side created. The store picks from these only.
      -------------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_StoreOwner_ListCategories
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Category_id AS category_id, Company_name AS category_name
    FROM dbo.Service_Category
    ORDER BY Company_name;
END;
GO

/* --------------------------------------------------------------------------
   7. Centers of this store, each with its main address and mechanic count
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   8. Add a center together with its address (both rows in one transaction)
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   9. Edit a center and its main address
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   10. Close a center. Refused while it still has live bookings, because the
       customers would lose their appointment.
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   11. Mechanics of the store, optionally for one center
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   12. Hire a mechanic into one of the store's centers
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   13. Edit a mechanic, or move him to another center of the same store
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   14. Take a mechanic off the roster (row is kept, is_active goes to 0)
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   15. Services of the store, with how often each one was booked and its rating
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   16. Add a service under a category the admin side created
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   17. Edit a service: name, description, price, duration, category
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   18. Take a service off the menu (row is kept, is_active goes to 0)
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   19. Availability slots between two dates, with the booking that took each
       slot when there is one
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   20. Open one slot for one day
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   21. Open a whole week at once: the same times on consecutive days.
       @times is a comma separated list, e.g. '09:00,11:00,13:00'.
       Slots that already exist are skipped, not duplicated.
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   22. Close a slot that nobody has booked yet
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   23. Incoming bookings, newest first, optionally filtered by status
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   24. One booking in full, before the owner accepts or rejects it
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   25. Accept a pending booking. Booking and calendar row change together.
      -------------------------------------------------------------------------- */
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

    -- The slot this booking sits on is no longer free.
    UPDATE dbo.Service_Availability
       SET is_booked = 1
     WHERE provider_id = @provider_id
       AND [date] = (SELECT scheduled_date FROM dbo.Booking WHERE booking_id = @booking_id)
       AND available_time = (SELECT scheduled_time FROM dbo.Booking WHERE booking_id = @booking_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

/* --------------------------------------------------------------------------
   26. Reject a pending booking, with the reason the customer will read
      -------------------------------------------------------------------------- */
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

    -- Free the slot again so another customer can take it.
    UPDATE dbo.Service_Availability
       SET is_booked = 0
     WHERE provider_id = @provider_id
       AND [date] = (SELECT scheduled_date FROM dbo.Booking WHERE booking_id = @booking_id)
       AND available_time = (SELECT scheduled_time FROM dbo.Booking WHERE booking_id = @booking_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS BIT) AS success, 'OK' AS reason;
END;
GO

/* --------------------------------------------------------------------------
   27. Start the work: Accepted -> In Progress
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   28. Finish the work: In Progress -> Completed
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   29. The day's schedule: every booking at every center of this store on one
       date, in time order
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   30. Reviews of this store's services, newest first, plus the summary
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   31. Admin side: approve a store, which lets it log in
      -------------------------------------------------------------------------- */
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

/* --------------------------------------------------------------------------
   32. Admin side: reject a store with a reason the owner will see on login
      -------------------------------------------------------------------------- */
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

/* ==========================================================================
   Example calls, to try each one by hand
   ==========================================================================
   EXEC dbo.usp_StoreOwner_Login @email = 'owner@quickfix.example',
        @password_hash = '<the hash from 02_seed.sql>';
   EXEC dbo.usp_StoreOwner_GetDashboard @provider_id = 1;
   EXEC dbo.usp_StoreOwner_CreateCenter @provider_id = 1,
        @center_name = N'QuickFix Zamalek', @contact_info = '0225551114',
        @street = N'26 July St', @city = N'Cairo', @area = N'Zamalek', @unit_number = 4;
   EXEC dbo.usp_StoreOwner_AddAvailabilityWeek @provider_id = 1,
        @start_date = '2026-12-14', @times = '09:00,11:00,15:00';
   EXEC dbo.usp_StoreOwner_AcceptBooking @provider_id = 1, @booking_id = 1;
   EXEC dbo.usp_StoreOwner_RejectBooking @provider_id = 1, @booking_id = 1,
        @reason = N'No lift free at that time.';
   EXEC dbo.usp_StoreOwner_GetDaySchedule @provider_id = 1, @date = NULL;
   ========================================================================== */
