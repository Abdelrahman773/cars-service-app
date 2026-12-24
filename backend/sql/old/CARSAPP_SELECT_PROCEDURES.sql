USE carsserivcedb;
GO

/* =====================================================================
   Read-only procedures. No schema changes, no INSERT/UPDATE/DELETE.
   Works on the original schema from CARSAPP_DB_CREATION_SQL.sql.
   ===================================================================== */

-- 1 - Search Services
CREATE OR ALTER PROCEDURE SearchServices
    @Keyword    NVARCHAR(100),
    @MinPrice   DECIMAL(10,2),
    @MaxPrice   DECIMAL(10,2),
    @CategoryID INT,
    @Page       INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT service_id, name, description, price, duration, provider_id, category_id
    FROM Service
    WHERE name LIKE '%' + @Keyword + '%'
      AND price BETWEEN @MinPrice AND @MaxPrice
      AND category_id = @CategoryID
    ORDER BY service_id
    OFFSET (@Page - 1) * 10 ROWS
    FETCH NEXT 10 ROWS ONLY;
END;
GO

-- 2 - Sort Services
CREATE OR ALTER PROCEDURE SortServices
    @SortBy VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @SortBy = 'Price'
        SELECT * FROM Service ORDER BY price ASC;
    ELSE IF @SortBy = 'Duration'
        SELECT * FROM Service ORDER BY duration ASC;
    ELSE IF @SortBy = 'Name'
        SELECT * FROM Service ORDER BY name ASC;
    ELSE
        SELECT * FROM Service ORDER BY service_id DESC;
END;
GO

-- 3 - Get Service By Id
CREATE OR ALTER PROCEDURE GetServiceById
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Service
    WHERE service_id = @ID;
END;
GO

-- 4 - Get Services By Category
CREATE OR ALTER PROCEDURE GetServicesByCategory
    @CategoryID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Service
    WHERE category_id = @CategoryID;
END;
GO

-- 5 - Search Centers (City / Area live in the Location table)
CREATE OR ALTER PROCEDURE SearchCentersByCity
    @City NVARCHAR(100),
    @Area NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT sc.center_id, sc.center_name, sc.contact_info, sc.provider_id,
           l.street, l.unit_number, l.City, l.area
    FROM Service_Center sc
    JOIN Location l ON l.center_id = sc.center_id
    WHERE l.City = @City
       OR l.area = @Area;
END;
GO

-- 6 - Get Center Details
CREATE OR ALTER PROCEDURE GetCenterDetails
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT sc.center_id, sc.center_name, sc.contact_info, sc.locations, sc.provider_id,
           l.street, l.unit_number, l.City, l.area
    FROM Service_Center sc
    LEFT JOIN Location l ON l.center_id = sc.center_id
    WHERE sc.center_id = @ID;
END;
GO

-- 7 - Get Provider Public Profile
CREATE OR ALTER PROCEDURE GetProviderPublicProfile
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT sp.Provider_id, sp.service_name, sp.phone_number, sp.service_address,
           sp.category_id, sc.Company_name AS category_name
    FROM Service_Provider sp
    JOIN Service_Category sc ON sc.Category_id = sp.category_id
    WHERE sp.Provider_id = @ID;
END;
GO

-- 8 - Get Availability By Provider
-- A slot is free when no non-cancelled appointment exists for that provider
-- at the same date and time.
CREATE OR ALTER PROCEDURE GetAvailabilityByProvider
    @ProviderID INT,
    @Date       DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT sa.availability_id, sa.[date], sa.available_time, sa.provider_id
    FROM Service_Availability sa
    WHERE sa.provider_id = @ProviderID
      AND sa.[date] = @Date
      AND NOT EXISTS (
            SELECT 1
            FROM Appointment a
            JOIN Booking b ON b.booking_id = a.booking_id
            WHERE b.provider_id = sa.provider_id
              AND a.appointment_date = sa.[date]
              AND a.appointment_time = sa.available_time
              AND a.appointment_status <> 'Cancelled'
      );
END;
GO

-- 10 - Validate Vehicle Ownership (returns a row only if the vehicle is the customer's)
CREATE OR ALTER PROCEDURE ValidateVehicleOwnership
    @VehicleID  INT,
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Vehicle
    WHERE vehicle_id = @VehicleID
      AND customer_id = @CustomerID;
END;
GO

-- 14 - Get Appointment By Id
CREATE OR ALTER PROCEDURE GetAppointmentById
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Appointment
    WHERE appointment_id = @ID;
END;
GO

-- 17 - Get Notifications By Customer
CREATE OR ALTER PROCEDURE GetNotificationsByCustomer
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Notification
    WHERE customer_id = @CustomerID
    ORDER BY notification_date DESC;
END;
GO

-- 20 - Get Reviews By Customer
CREATE OR ALTER PROCEDURE GetReviewsByCustomer
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Review
    WHERE customer_id = @CustomerID;
END;
GO

-- 22 - Get Complaints By Customer
CREATE OR ALTER PROCEDURE GetComplaintsByCustomer
    @CustomerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT *
    FROM Complaint
    WHERE customer_id = @CustomerID;
END;
GO
