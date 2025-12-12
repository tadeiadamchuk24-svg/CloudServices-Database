/*
Процедура для dbo.users
*/

USE CloudServices;
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetUsers
    @Id         INT = NULL,
    @FullName   NVARCHAR(150) = NULL,
    @Email      NVARCHAR(254) = NULL,
    @UserType   NVARCHAR(20) = NULL,
    @Status     NVARCHAR(20) = NULL,
    @RoleId     INT = NULL,
    @PageSize   INT = 20,
    @PageNumber INT = 1,
    @SortColumn VARCHAR(128) = 'id',     
    @SortDirection BIT = 0            
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageSize <= 0 SET @PageSize = 20;
    IF @PageNumber <= 0 SET @PageNumber = 1;

    IF @Id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM dbo.users WHERE id = @Id)
    BEGIN
        PRINT 'Incorrect value of @Id';
        RETURN;
    END;

    SELECT
        id,
        full_name,
        email,
        phone,
        registered_at,
        user_type,
        role_id,
        status
    FROM dbo.users
    WHERE
        (@Id IS NULL OR id = @Id)
        AND (@RoleId IS NULL OR role_id = @RoleId)
        AND (@UserType IS NULL OR user_type = @UserType)
        AND (@Status IS NULL OR status = @Status)
        AND (
            @FullName IS NULL
            OR full_name LIKE @FullName + '%'
        )
        AND (
            @Email IS NULL
            OR email LIKE @Email + '%'
        )
    ORDER BY
        CASE WHEN @SortDirection = 0 THEN
            CASE @SortColumn
                WHEN 'id'            THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
                WHEN 'full_name'     THEN full_name
                WHEN 'email'         THEN email
                WHEN 'registered_at' THEN CONVERT(NVARCHAR(30), registered_at, 126)
                WHEN 'user_type'     THEN user_type
                WHEN 'status'        THEN status
            END
        END ASC,
        CASE WHEN @SortDirection = 1 THEN
            CASE @SortColumn
                WHEN 'id'            THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
                WHEN 'full_name'     THEN full_name
                WHEN 'email'         THEN email
                WHEN 'registered_at' THEN CONVERT(NVARCHAR(30), registered_at, 126)
                WHEN 'user_type'     THEN user_type
                WHEN 'status'        THEN status
            END
        END DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END;
GO


/*
Процедури до dbo.user_balance
*/

CREATE OR ALTER PROCEDURE dbo.sp_GetUserBalance
    @UserBalanceId INT = NULL,
    @UserId        INT = NULL,
    @MinAmount     DECIMAL(14,2) = NULL,
    @MaxAmount     DECIMAL(14,2) = NULL,
    @FromDate      DATETIME2 = NULL,
    @ToDate        DATETIME2 = NULL,
    @PageSize      INT = 20,
    @PageNumber    INT = 1,
    @SortColumn    VARCHAR(128) = 'user_balance_id',
    @SortDirection BIT = 0              
AS
BEGIN
    SET NOCOUNT ON;

    IF @PageSize <= 0 SET @PageSize = 20;
    IF @PageNumber <= 0 SET @PageNumber = 1;

    IF @UserBalanceId IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @UserBalanceId)
    BEGIN
        PRINT 'Incorrect value of @UserBalanceId';
        RETURN;
    END;

    SELECT
        user_balance_id,
        user_id,
        amount_usd,
        updated_at
    FROM dbo.user_balance
    WHERE
        (@UserBalanceId IS NULL OR user_balance_id = @UserBalanceId)
        AND (@UserId IS NULL OR user_id = @UserId)
        AND (@MinAmount IS NULL OR amount_usd >= @MinAmount)
        AND (@MaxAmount IS NULL OR amount_usd <= @MaxAmount)
        AND (@FromDate IS NULL OR updated_at >= @FromDate)
        AND (@ToDate   IS NULL OR updated_at <= @ToDate)
    ORDER BY
        CASE WHEN @SortDirection = 0 THEN
            CASE @SortColumn
                WHEN 'user_balance_id' THEN RIGHT(REPLICATE('0',10) + CAST(user_balance_id AS NVARCHAR(10)),10)
                WHEN 'user_id'         THEN RIGHT(REPLICATE('0',10) + CAST(user_id AS NVARCHAR(10)),10)
                WHEN 'amount_usd'      THEN RIGHT(REPLICATE('0',20) + CAST(amount_usd AS NVARCHAR(20)),20)
                WHEN 'updated_at'      THEN CONVERT(NVARCHAR(30), updated_at, 126)
            END
        END ASC,
        CASE WHEN @SortDirection = 1 THEN
            CASE @SortColumn
                WHEN 'user_balance_id' THEN RIGHT(REPLICATE('0',10) + CAST(user_balance_id AS NVARCHAR(10)),10)
                WHEN 'user_id'         THEN RIGHT(REPLICATE('0',10) + CAST(user_id AS NVARCHAR(10)),10)
                WHEN 'amount_usd'      THEN RIGHT(REPLICATE('0',20) + CAST(amount_usd AS NVARCHAR(20)),20)
                WHEN 'updated_at'      THEN CONVERT(NVARCHAR(30), updated_at, 126)
            END
        END DESC
    OFFSET (@PageNumber - 1) * @PageSize ROWS
    FETCH NEXT @PageSize ROWS ONLY;
END;
GO


/*
Процедура для dbo.services
*/


CREATE OR ALTER PROCEDURE dbo.sp_GetServices
@Id INT = NULL,
@Name NVARCHAR(100) = NULL,       
@ServiceType NVARCHAR(20) = NULL, 
@PageSize INT = 20,
@PageNumber INT = 1,
@SortColumn VARCHAR(128) = 'id',  
@SortDirection BIT = 0           
AS
BEGIN
   SET NOCOUNT ON;


   IF @PageSize <= 0 SET @PageSize = 20;
   IF @PageNumber <= 0 SET @PageNumber = 1;


   IF @Id IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.services WHERE id = @Id)
   BEGIN
       PRINT 'Incorrect value of @Id';
       RETURN;
   END;


   SELECT
       id,
       name,
       service_type,
       description
   FROM dbo.services
   WHERE
       (@Id IS NULL OR id = @Id)
       AND (@ServiceType IS NULL OR service_type = @ServiceType)
       AND (
           @Name IS NULL
           OR name LIKE @Name + '%'
           OR description LIKE '%' + @Name + '%'
       )
   ORDER BY
       CASE WHEN @SortDirection = 0 THEN
           CASE @SortColumn
               WHEN 'id'           THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'name'         THEN name
               WHEN 'service_type' THEN service_type
           END
       END ASC,
       CASE WHEN @SortDirection = 1 THEN
           CASE @SortColumn
               WHEN 'id'           THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'name'         THEN name
               WHEN 'service_type' THEN service_type
           END
       END DESC
   OFFSET (@PageNumber - 1) * @PageSize ROWS
   FETCH NEXT @PageSize ROWS ONLY;
END;
GO


/*
Процедура для dbo.subscription_plans
*/


CREATE OR ALTER PROCEDURE dbo.sp_GetSubscriptionPlans
@Id INT = NULL,
@ServiceId INT = NULL,
@PlanName NVARCHAR(100) = NULL,
@MinPrice DECIMAL(12,2) = NULL,
@MaxPrice DECIMAL(12,2) = NULL,
@PageSize INT = 20,
@PageNumber INT = 1,
@SortColumn VARCHAR(128) = 'id',     
@SortDirection BIT = 0              
AS
BEGIN
   SET NOCOUNT ON;


   IF @PageSize <= 0 SET @PageSize = 20;
   IF @PageNumber <= 0 SET @PageNumber = 1;


   IF @Id IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.subscription_plans WHERE id = @Id)
   BEGIN
       PRINT 'Incorrect value of @Id';
       RETURN;
   END;


   SELECT
       id,
       service_id,
       plan_name,
       price_usd,
       period_months
   FROM dbo.subscription_plans
   WHERE
       (@Id IS NULL OR id = @Id)
       AND (@ServiceId IS NULL OR service_id = @ServiceId)
       AND (@PlanName IS NULL OR plan_name LIKE @PlanName + '%')
       AND (@MinPrice IS NULL OR price_usd >= @MinPrice)
       AND (@MaxPrice IS NULL OR price_usd <= @MaxPrice)
   ORDER BY
       CASE WHEN @SortDirection = 0 THEN
           CASE @SortColumn
               WHEN 'id'             THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'plan_name'      THEN plan_name
               WHEN 'price_usd'      THEN RIGHT(REPLICATE('0',20) + CAST(price_usd AS NVARCHAR(20)),20)
               WHEN 'period_months'  THEN RIGHT(REPLICATE('0',3) + CAST(period_months AS NVARCHAR(3)),3)
           END
       END ASC,
       CASE WHEN @SortDirection = 1 THEN
           CASE @SortColumn
               WHEN 'id'             THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'plan_name'      THEN plan_name
               WHEN 'price_usd'      THEN RIGHT(REPLICATE('0',20) + CAST(price_usd AS NVARCHAR(20)),20)
               WHEN 'period_months'  THEN RIGHT(REPLICATE('0',3) + CAST(period_months AS NVARCHAR(3)),3)
           END
       END DESC
   OFFSET (@PageNumber - 1) * @PageSize ROWS
   FETCH NEXT @PageSize ROWS ONLY;
END;
GO




/*
Процедура для dbo.one_time_services
*/


CREATE OR ALTER PROCEDURE dbo.sp_GetOneTimeServices
@Id INT = NULL,
@ServiceId INT = NULL,
@ItemName NVARCHAR(100) = NULL,
@MinPrice DECIMAL(12,2) = NULL,
@MaxPrice DECIMAL(12,2) = NULL,
@PageSize INT = 20,
@PageNumber INT = 1,
@SortColumn VARCHAR(128) = 'id',     
@SortDirection BIT = 0                
AS
BEGIN
   SET NOCOUNT ON;


   IF @PageSize <= 0 SET @PageSize = 20;
   IF @PageNumber <= 0 SET @PageNumber = 1;


   IF @Id IS NOT NULL
      AND NOT EXISTS (SELECT 1 FROM dbo.one_time_services WHERE id = @Id)
   BEGIN
       PRINT 'Incorrect value of @Id';
       RETURN;
   END;


   SELECT
       id,
       service_id,
       item_name,
       price_usd
   FROM dbo.one_time_services
   WHERE
       (@Id IS NULL OR id = @Id)
       AND (@ServiceId IS NULL OR service_id = @ServiceId)
       AND (@ItemName IS NULL OR item_name LIKE @ItemName + '%')
       AND (@MinPrice IS NULL OR price_usd >= @MinPrice)
       AND (@MaxPrice IS NULL OR price_usd <= @MaxPrice)
   ORDER BY
       CASE WHEN @SortDirection = 0 THEN
           CASE @SortColumn
               WHEN 'id'        THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'item_name' THEN item_name
               WHEN 'price_usd' THEN RIGHT(REPLICATE('0',20) + CAST(price_usd AS NVARCHAR(20)),20)
           END
       END ASC,
       CASE WHEN @SortDirection = 1 THEN
           CASE @SortColumn
               WHEN 'id'        THEN RIGHT(REPLICATE('0',10) + CAST(id AS NVARCHAR(10)),10)
               WHEN 'item_name' THEN item_name
               WHEN 'price_usd' THEN RIGHT(REPLICATE('0',20) + CAST(price_usd AS NVARCHAR(20)),20)
           END
       END DESC
   OFFSET (@PageNumber - 1) * @PageSize ROWS




   FETCH NEXT @PageSize ROWS ONLY;
END;
GO




USE CloudServices;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SetRole
    @id          INT = NULL OUTPUT,
    @name        NVARCHAR(50) = NULL,
    @description NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @id IS NULL
        BEGIN
            IF (@name IS NULL OR LTRIM(RTRIM(@name)) = N'')
            BEGIN
                RAISERROR(N'Role name is required for insert.', 16, 1);
                RETURN;
            END;

            IF (@name LIKE '%[0-9]%')
            BEGIN
                RAISERROR(N'Role name must not contain digits.', 16, 1);
                RETURN;
            END;

            SELECT @id = ISNULL(MAX(id), 0) + 1
            FROM dbo.roles;

            INSERT INTO dbo.roles (id, name, description)
            VALUES (@id, @name, @description);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.roles WHERE id = @id)
            BEGIN
                RAISERROR(N'Role with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@name IS NOT NULL AND @name LIKE '%[0-9]%')
            BEGIN
                RAISERROR(N'Role name must not contain digits.', 16, 1);
                RETURN;
            END;

            UPDATE TOP (1) dbo.roles
            SET
                name        = ISNULL(@name,        name),
                description = ISNULL(@description, description)
            WHERE id = @id;
        END;
    END TRY
    BEGIN CATCH
        PRINT ERROR_MESSAGE();
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SetUserBalance
    @user_balance_id INT = NULL OUTPUT,
    @user_id         INT = NULL,
    @amount_usd      DECIMAL(14,2) = NULL,
    @updated_at      DATETIME2     = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @user_balance_id IS NULL
        BEGIN
            IF @user_id IS NULL
            BEGIN
                RAISERROR(N'user_id is required for insert.', 16, 1);
                RETURN;
            END;

            IF NOT EXISTS (SELECT 1 FROM dbo.users WHERE id = @user_id)
            BEGIN
                RAISERROR(N'User with this user_id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NULL OR @amount_usd < 0)
            BEGIN
                RAISERROR(N'amount_usd must be >= 0.', 16, 1);
                RETURN;
            END;

            IF @updated_at IS NULL
                SET @updated_at = SYSUTCDATETIME();

            SELECT @user_balance_id = ISNULL(MAX(user_balance_id), 0) + 1
            FROM dbo.user_balance;

            INSERT INTO dbo.user_balance (user_balance_id, user_id, amount_usd, updated_at)
            VALUES (@user_balance_id, @user_id, @amount_usd, @updated_at);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @user_balance_id)
            BEGIN
                RAISERROR(N'user_balance with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.users WHERE id = @user_id))
            BEGIN
                RAISERROR(N'User with this user_id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NOT NULL AND @amount_usd < 0)
            BEGIN
                RAISERROR(N'amount_usd must be >= 0.', 16, 1);
                RETURN;
            END;

            IF @updated_at IS NULL
                SET @updated_at = SYSUTCDATETIME();

            UPDATE TOP (1) dbo.user_balance
            SET
                user_id    = ISNULL(@user_id,    user_id),
                amount_usd = ISNULL(@amount_usd, amount_usd),
                updated_at = @updated_at
            WHERE user_balance_id = @user_balance_id;
        END;
    END TRY
    BEGIN CATCH
        PRINT ERROR_MESSAGE();
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SetBalanceTransaction
    @id             INT = NULL OUTPUT,
    @user_service_id INT = NULL, 
    @user_balance_id INT = NULL,
    @op_type        NVARCHAR(20) = NULL,
    @amount_usd     DECIMAL(14,2) = NULL,
    @created_at     DATETIME2     = NULL,
    @note           NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @id IS NULL
        BEGIN
            IF @user_balance_id IS NULL
            BEGIN
                RAISERROR(N'user_balance_id is required for insert.', 16, 1);
                RETURN;
            END;

            IF NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @user_balance_id)
            BEGIN
                RAISERROR(N'user_balance with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@user_service_id IS NOT NULL AND
                NOT EXISTS (SELECT 1 FROM dbo.user_services WHERE id = @user_service_id))
            BEGIN
                RAISERROR(N'user_service with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@op_type NOT IN ('top_up','withdraw','charge','refund'))
            BEGIN
                RAISERROR(N'op_type must be top_up/withdraw/charge/refund.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NULL OR @amount_usd <= 0)
            BEGIN
                RAISERROR(N'amount_usd must be > 0.', 16, 1);
                RETURN;
            END;

            IF @created_at IS NULL
                SET @created_at = SYSUTCDATETIME();

            SELECT @id = ISNULL(MAX(id), 0) + 1
            FROM dbo.balance_transactions;

            INSERT INTO dbo.balance_transactions
                (id, user_service_id, user_balance_id, op_type, amount_usd, created_at, note)
            VALUES
                (@id, @user_service_id, @user_balance_id, @op_type, @amount_usd, @created_at, @note);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.balance_transactions WHERE id = @id)
            BEGIN
                RAISERROR(N'balance_transaction with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@user_balance_id IS NOT NULL AND
                NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @user_balance_id))
            BEGIN
                RAISERROR(N'user_balance with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@user_service_id IS NOT NULL AND
                NOT EXISTS (SELECT 1 FROM dbo.user_services WHERE id = @user_service_id))
            BEGIN
                RAISERROR(N'user_service with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@op_type IS NOT NULL AND @op_type NOT IN ('top_up','withdraw','charge','refund'))
            BEGIN
                RAISERROR(N'op_type must be top_up/withdraw/charge/refund.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NOT NULL AND @amount_usd <= 0)
            BEGIN
                RAISERROR(N'amount_usd must be > 0.', 16, 1);
                RETURN;
            END;

            IF @created_at IS NULL
                SET @created_at = SYSUTCDATETIME();

            UPDATE TOP (1) dbo.balance_transactions
            SET
                user_service_id = ISNULL(@user_service_id, user_service_id),
                user_balance_id = ISNULL(@user_balance_id, user_balance_id),
                op_type         = ISNULL(@op_type,         op_type),
                amount_usd      = ISNULL(@amount_usd,      amount_usd),
                created_at      = @created_at,
                note            = ISNULL(@note,            note)
            WHERE id = @id;
        END;
    END TRY
    BEGIN CATCH
        PRINT ERROR_MESSAGE();
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SetPayment
    @id            INT = NULL OUTPUT,
    @user_balance_id INT = NULL,
    @amount_usd    DECIMAL(14,2) = NULL,
    @method        NVARCHAR(30)  = NULL,
    @status        NVARCHAR(20)  = NULL,
    @paid_at       DATETIME2     = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @id IS NULL
        BEGIN
            IF @user_balance_id IS NULL
            BEGIN
                RAISERROR(N'user_balance_id is required for insert.', 16, 1);
                RETURN;
            END;

            IF NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @user_balance_id)
            BEGIN
                RAISERROR(N'user_balance with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NULL OR @amount_usd <= 0)
            BEGIN
                RAISERROR(N'amount_usd must be > 0.', 16, 1);
                RETURN;
            END;

            IF (@method NOT IN ('card','paypal','crypto','apple_pay','google_pay'))
            BEGIN
                RAISERROR(N'Invalid method.', 16, 1);
                RETURN;
            END;

            IF (@status NOT IN ('pending','success','failed','cancelled'))
            BEGIN
                RAISERROR(N'Invalid status.', 16, 1);
                RETURN;
            END;

            IF @paid_at IS NULL
                SET @paid_at = SYSUTCDATETIME();

            SELECT @id = ISNULL(MAX(id), 0) + 1
            FROM dbo.payments;

            INSERT INTO dbo.payments
                (id, user_balance_id, amount_usd, method, status, paid_at)
            VALUES
                (@id, @user_balance_id, @amount_usd, @method, @status, @paid_at);
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.payments WHERE id = @id)
            BEGIN
                RAISERROR(N'Payment with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@user_balance_id IS NOT NULL AND
                NOT EXISTS (SELECT 1 FROM dbo.user_balance WHERE user_balance_id = @user_balance_id))
            BEGIN
                RAISERROR(N'user_balance with this id does not exist.', 16, 1);
                RETURN;
            END;

            IF (@amount_usd IS NOT NULL AND @amount_usd <= 0)
            BEGIN
                RAISERROR(N'amount_usd must be > 0.', 16, 1);
                RETURN;
            END;

            IF (@method IS NOT NULL AND
                @method NOT IN ('card','paypal','crypto','apple_pay','google_pay'))
            BEGIN
                RAISERROR(N'Invalid method.', 16, 1);
                RETURN;
            END;

            IF (@status IS NOT NULL AND
                @status NOT IN ('pending','success','failed','cancelled'))
            BEGIN
                RAISERROR(N'Invalid status.', 16, 1);
                RETURN;
            END;

            IF @paid_at IS NULL
                SET @paid_at = SYSUTCDATETIME();

            UPDATE TOP (1) dbo.payments
            SET
                user_balance_id = ISNULL(@user_balance_id, user_balance_id),
                amount_usd      = ISNULL(@amount_usd,      amount_usd),
                method          = ISNULL(@method,          method),
                status          = ISNULL(@status,          status),
                paid_at         = @paid_at
            WHERE id = @id;
        END;
    END TRY
    BEGIN CATCH
        PRINT ERROR_MESSAGE();
    END CATCH;
END;
GO