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
