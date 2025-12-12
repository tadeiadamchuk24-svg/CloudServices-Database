USE master;
GO

IF DB_ID('CloudServices') IS NULL
    CREATE DATABASE CloudServices;
GO

USE CloudServices;
GO

IF OBJECT_ID('dbo.payments', 'U') IS NOT NULL DROP TABLE dbo.payments;
IF OBJECT_ID('dbo.balance_transactions', 'U') IS NOT NULL DROP TABLE dbo.balance_transactions;
IF OBJECT_ID('dbo.user_services', 'U') IS NOT NULL DROP TABLE dbo.user_services;
IF OBJECT_ID('dbo.user_balance', 'U') IS NOT NULL DROP TABLE dbo.user_balance;
IF OBJECT_ID('dbo.one_time_services', 'U') IS NOT NULL DROP TABLE dbo.one_time_services;
IF OBJECT_ID('dbo.subscription_plans', 'U') IS NOT NULL DROP TABLE dbo.subscription_plans;
IF OBJECT_ID('dbo.services', 'U') IS NOT NULL DROP TABLE dbo.services;
IF OBJECT_ID('dbo.users', 'U') IS NOT NULL DROP TABLE dbo.users;
IF OBJECT_ID('dbo.roles', 'U') IS NOT NULL DROP TABLE dbo.roles;
GO

IF OBJECT_ID('dbo.roles', 'U') IS NULL
CREATE TABLE dbo.roles (
    id INT NOT NULL,
    name NVARCHAR(50) NOT NULL,
    description NVARCHAR(200),
    CONSTRAINT PK_roles PRIMARY KEY (id),
    CONSTRAINT CHK_roles_name CHECK (name NOT LIKE '%[0-9]%')
);
GO

IF OBJECT_ID('dbo.users', 'U') IS NULL
CREATE TABLE dbo.users (
    id INT NOT NULL,
    full_name NVARCHAR(150) NOT NULL,
    email NVARCHAR(254) NOT NULL,
    phone NVARCHAR(30) NULL,
    registered_at DATETIME2 NOT NULL,
    user_type NVARCHAR(20) NOT NULL,
    role_id INT NOT NULL,
    status NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_users PRIMARY KEY (id),
    CONSTRAINT FK_users_roles FOREIGN KEY (role_id)
        REFERENCES dbo.roles(id),
    CONSTRAINT CHK_users_full_name CHECK (full_name NOT LIKE '%[0-9]%'),
    CONSTRAINT CHK_users_email CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT CHK_users_phone CHECK (
        phone IS NULL OR phone NOT LIKE '%[^0-9+]%'
    ),
    CONSTRAINT CHK_users_type CHECK (user_type IN ('individual','business')),
    CONSTRAINT CHK_users_status CHECK (status IN ('active','inactive','banned'))
);
GO

ALTER TABLE dbo.users ADD
    ValidFrom DATETIME2 GENERATED ALWAYS AS ROW START HIDDEN
        CONSTRAINT DF_users_ValidFrom DEFAULT SYSUTCDATETIME(),
    ValidTo   DATETIME2 GENERATED ALWAYS AS ROW END HIDDEN
        CONSTRAINT DF_users_ValidTo   DEFAULT CONVERT(DATETIME2, '9999-12-31 23:59:59.9999999'),
    PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo);
GO

ALTER TABLE dbo.users
    SET (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.users_history));
GO

IF OBJECT_ID('dbo.services', 'U') IS NULL
CREATE TABLE dbo.services (
    id INT NOT NULL,
    name NVARCHAR(100) NOT NULL,
    service_type NVARCHAR(20) NOT NULL,
    description NVARCHAR(300),
    CONSTRAINT PK_services PRIMARY KEY (id),
    CONSTRAINT UQ_services_name UNIQUE (name),
    CONSTRAINT CHK_services_name CHECK (name NOT LIKE '%[0-9]%'),
    CONSTRAINT CHK_services_type CHECK (service_type IN ('monthly','one_time','lifetime'))
);
GO



IF OBJECT_ID('dbo.subscription_plans', 'U') IS NULL
CREATE TABLE dbo.subscription_plans (
    id INT NOT NULL,
    service_id INT NOT NULL,
    plan_name NVARCHAR(100) NOT NULL,
    price_usd DECIMAL(12,2) NOT NULL,
    period_months TINYINT NOT NULL,
    CONSTRAINT PK_subscription_plans PRIMARY KEY (id),
    CONSTRAINT FK_subscription_plans_services FOREIGN KEY (service_id)
        REFERENCES dbo.services(id),
    CONSTRAINT CHK_subscription_plan_name CHECK (plan_name NOT LIKE '%[0-9]%'),
    CONSTRAINT CHK_subscription_price CHECK (price_usd > 0),
    CONSTRAINT CHK_subscription_period CHECK (period_months IN (1,3,6,12,24))
);
GO

ALTER TABLE dbo.subscription_plans ADD
    ValidFrom DATETIME2 GENERATED ALWAYS AS ROW START HIDDEN
        CONSTRAINT DF_subscription_plans_ValidFrom DEFAULT SYSUTCDATETIME(),
    ValidTo   DATETIME2 GENERATED ALWAYS AS ROW END HIDDEN
        CONSTRAINT DF_subscription_plans_ValidTo   DEFAULT CONVERT(DATETIME2, '9999-12-31 23:59:59.9999999'),
    PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo);
GO

ALTER TABLE dbo.subscription_plans
    SET (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.subscription_plans_history));
GO

IF OBJECT_ID('dbo.one_time_services', 'U') IS NULL
CREATE TABLE dbo.one_time_services (
    id INT NOT NULL,
    service_id INT NOT NULL,
    item_name NVARCHAR(100) NOT NULL,
    price_usd DECIMAL(12,2) NOT NULL,
    CONSTRAINT PK_one_time_services PRIMARY KEY (id),
    CONSTRAINT FK_one_time_services_services FOREIGN KEY (service_id)
        REFERENCES dbo.services(id),
    CONSTRAINT CHK_one_time_services_name CHECK (item_name NOT LIKE '%[0-9]%'),
    CONSTRAINT CHK_one_time_services_price CHECK (price_usd > 0)
);
GO

IF OBJECT_ID('dbo.user_balance', 'U') IS NULL
CREATE TABLE dbo.user_balance (
    user_balance_id INT NOT NULL,
    user_id INT NOT NULL,
    amount_usd DECIMAL(14,2) NOT NULL,
    updated_at DATETIME2 NOT NULL,
    CONSTRAINT PK_user_balance PRIMARY KEY (user_balance_id),
    CONSTRAINT FK_user_balance_users FOREIGN KEY (user_id)
        REFERENCES dbo.users(id),
    CONSTRAINT CHK_user_balance_amount CHECK (amount_usd >= 0)
);
GO

IF OBJECT_ID('dbo.user_services', 'U') IS NULL
CREATE TABLE dbo.user_services (
    id INT NOT NULL,
    user_id INT NOT NULL,
    subscription_plan_id INT NULL,
    one_time_service_id INT NULL,
    start_at DATETIME2 NOT NULL,
    end_at DATETIME2 NULL,
    status NVARCHAR(20) NOT NULL,
    price_usd DECIMAL(12,2) NULL,
    CONSTRAINT PK_user_services PRIMARY KEY (id),
    CONSTRAINT FK_user_services_users FOREIGN KEY (user_id)
        REFERENCES dbo.users(id),
    CONSTRAINT FK_user_services_subscription_plans FOREIGN KEY (subscription_plan_id)
        REFERENCES dbo.subscription_plans(id),
    CONSTRAINT FK_user_services_one_time_services FOREIGN KEY (one_time_service_id)
        REFERENCES dbo.one_time_services(id),
    CONSTRAINT CHK_user_services_not_both_null CHECK (
        subscription_plan_id IS NOT NULL OR one_time_service_id IS NOT NULL
    ),
    CONSTRAINT CHK_user_services_not_both_set CHECK (
        NOT (subscription_plan_id IS NOT NULL AND one_time_service_id IS NOT NULL)
    ),
    CONSTRAINT CHK_user_services_status CHECK (
        status IN ('active','expired','cancelled')
    ),
    CONSTRAINT CHK_user_services_price CHECK (
        price_usd IS NULL OR price_usd > 0
    ),
    CONSTRAINT CHK_user_services_dates CHECK (
        end_at IS NULL OR end_at >= start_at
    )
);
GO

IF OBJECT_ID('dbo.balance_transactions', 'U') IS NULL
CREATE TABLE dbo.balance_transactions (
    id INT NOT NULL,
    user_service_id INT NULL,
    user_balance_id INT NOT NULL,
    op_type NVARCHAR(20) NOT NULL,
    amount_usd DECIMAL(14,2) NOT NULL,
    created_at DATETIME2 NOT NULL,
    note NVARCHAR(200),
    CONSTRAINT PK_balance_transactions PRIMARY KEY (id),
    CONSTRAINT FK_balance_transactions_user_services FOREIGN KEY (user_service_id)
        REFERENCES dbo.user_services(id),
    CONSTRAINT FK_balance_transactions_user_balance FOREIGN KEY (user_balance_id)
        REFERENCES dbo.user_balance(user_balance_id),
    CONSTRAINT CHK_balance_transactions_op_type CHECK (
        op_type IN ('top_up','withdraw','charge','refund')
    ),
    CONSTRAINT CHK_balance_transactions_amount CHECK (amount_usd > 0)
);
GO

IF OBJECT_ID('dbo.payments', 'U') IS NULL
CREATE TABLE dbo.payments (
    id INT NOT NULL,
    user_balance_id INT NOT NULL,
    amount_usd DECIMAL(14,2) NOT NULL,
    method NVARCHAR(30) NOT NULL,
    status NVARCHAR(20) NOT NULL,
    paid_at DATETIME2 NOT NULL,
    CONSTRAINT PK_payments PRIMARY KEY (id),
    CONSTRAINT FK_payments_user_balance FOREIGN KEY (user_balance_id)
        REFERENCES dbo.user_balance(user_balance_id),
    CONSTRAINT CHK_payments_amount CHECK (amount_usd > 0),
    CONSTRAINT CHK_payments_method CHECK (
        method IN ('card','paypal','crypto','apple_pay','google_pay')
    ),
    CONSTRAINT CHK_payments_status CHECK (
        status IN ('pending','success','failed','cancelled')
    )
);
GO

INSERT INTO dbo.roles (id, name, description)
VALUES
  (1, N'admin',   N'Адміністратор системи'),
  (2, N'user',    N'Звичайний користувач'),
  (3, N'manager', N'Менеджер/підтримка');
GO

INSERT INTO dbo.services (id, name, service_type, description)
VALUES
  (10, N'Cloud Storage Basic',     N'monthly',  N'Базове хмарне сховище'),
  (11, N'Cloud Storage Pro',       N'monthly',  N'Розширене хмарне сховище'),
  (12, N'Data Backup Daily',       N'monthly',  N'Щоденний резервний бекап'),
  (13, N'Log Monitoring',          N'monthly',  N'Моніторинг логів систем'),
  (14, N'Security Scan',           N'monthly',  N'Регулярний скан безпеки'),
  (15, N'Analytics Basic',         N'monthly',  N'Базова аналітика використання'),
  (16, N'Analytics Pro',           N'monthly',  N'Розширена аналітика та звіти'),
  (17, N'Email Delivery',          N'monthly',  N'Хмарний сервіс e-mail розсилок'),
  (18, N'CDN Basic',               N'monthly',  N'Базовий CDN для статичного контенту'),
  (19, N'CDN Pro',                 N'monthly',  N'Преміум CDN з глобальними вузлами'),
  (20, N'Lifetime Storage Small',  N'one_time', N'Довічне сховище малого обʼєму'),
  (21, N'Lifetime Storage Medium', N'one_time', N'Довічне сховище середнього обʼєму'),
  (22, N'Lifetime Storage Large',  N'one_time', N'Довічне сховище великого обʼєму'),
  (23, N'One Time Backup',         N'one_time', N'Разовий повний бекап системи'),
  (24, N'Migration Service',       N'one_time', N'Разова міграція на хмарну інфраструктуру'),
  (25, N'Security Audit',          N'one_time', N'Разовий аудит безпеки'),
  (26, N'Performance Tuning',      N'one_time', N'Оптимізація продуктивності застосунку'),
  (27, N'Data Import',             N'one_time', N'Масовий імпорт історичних даних'),
  (28, N'Onboarding Package',      N'one_time', N'Початкове налаштування та навчання'),
  (29, N'Custom Integration',      N'one_time', N'Індивідуальна інтеграція з системами клієнта');
GO

INSERT INTO dbo.subscription_plans
  (id,  service_id, plan_name,              price_usd, period_months)
VALUES
  (101, 10, N'Cloud Basic Plan',            2.99, 1),
  (102, 11, N'Cloud Pro Plan',              6.99, 1),
  (103, 12, N'Backup Daily Plan',           4.99, 1),
  (104, 13, N'Log Monitoring Plan',         9.99, 1),
  (105, 14, N'Security Scan Plan',          7.99, 1),
  (106, 15, N'Analytics Basic Plan',        5.99, 1),
  (107, 16, N'Analytics Pro Plan',          11.99, 1),
  (108, 17, N'Email Delivery Plan',         3.99, 1),
  (109, 18, N'CDN Basic Plan',              6.49, 1),
  (110, 19, N'CDN Pro Plan',                12.99, 1);
GO

INSERT INTO dbo.one_time_services
  (id,  service_id, item_name,                        price_usd)
VALUES
  (201, 20, N'Lifetime Small Package',                49.00),
  (202, 21, N'Lifetime Medium Package',               79.00),
  (203, 22, N'Lifetime Large Package',                129.00),
  (204, 23, N'Full Backup Once',                      25.00),
  (205, 24, N'Data Migration Once',                   59.00),
  (206, 25, N'Security Audit Package',               199.00),
  (207, 26, N'Performance Tuning Package',           249.00),
  (208, 27, N'Data Import Package',                  149.00),
  (209, 28, N'Onboarding Package',                   199.00),
  (210, 29, N'Custom Integration Package',           299.00);
GO

INSERT INTO dbo.users
  (id,   full_name,                           email,                        phone,            registered_at,     user_type,   role_id, status)
VALUES
  (1001, N'Адамчук Тадей Олегович',           N'adamchuk@example.com',      N'+380971000001', SYSUTCDATETIME(), N'business',   1, N'active'),
  (1002, N'Андрієнко Олеся Олександрівна',    N'andriienko@example.com',    N'+380971000002', SYSUTCDATETIME(), N'business',   3, N'active'),
  (1003, N'Афтанас Сергій Валерійович',       N'aftanas@example.com',       N'+380971000003', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1004, N'Бобик Ігор Миколайович',           N'bobyk@example.com',         N'+380971000004', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1005, N'Бобрис Богдан Володимирович',      N'bobrys@example.com',        N'+380971000005', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1006, N'Бойченко Денис Віталійович',       N'boichenko@example.com',     N'+380971000006', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1007, N'Братусь Максим Тарасович',         N'bratus@example.com',        N'+380971000007', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1008, N'Будзяк Руслан Тарасович',          N'budziak@example.com',       N'+380971000008', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1009, N'Буждиган Михайло Дмитрович',       N'buzhdigan@example.com',     N'+380971000009', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1010, N'Бундзяк Аліна Владиславівна',      N'bundzjak@example.com',      N'+380971000010', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1011, N'Василинюк Євген Вікторович',       N'vasylyniuk@example.com',    N'+380971000011', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1012, N'Ватах Марія Миколаївна',           N'vatah@example.com',         N'+380971000012', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1013, N'Вацко Петро Романович',            N'vatsko@example.com',        N'+380971000013', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1014, N'Венгринович Михайло Сергійович',   N'venhrynovych@example.com',  N'+380971000014', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1015, N'Вербіцький Євгеній Анатолійович',  N'verbitskyi@example.com',    N'+380971000015', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1016, N'Волосянко Андрій Васильович',      N'volosyanko@example.com',    N'+380971000016', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1017, N'Ворон Максим Миколайович',         N'voron@example.com',         N'+380971000017', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1018, N'Гавриляк Василь Васильович',       N'havryliak@example.com',     N'+380971000018', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1019, N'Галас Анна-Софія Богданівна',      N'halas@example.com',         N'+380971000019', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1020, N'Гнатківська Соломія Михайлівна',   N'hnatkivska@example.com',    N'+380971000020', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1021, N'Голіней Юлія Юріївна',             N'holinei@example.com',       N'+380971000021', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1022, N'Головань Карина Олегівна',         N'holovan@example.com',       N'+380971000022', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1023, N'Гошовська Наталія Романівна',      N'hoshovska@example.com',     N'+380971000023', SYSUTCDATETIME(), N'individual', 2, N'active'),
  (1024, N'Гринчак Олександр Васильович',     N'hrynchak@example.com',      N'+380971000024', SYSUTCDATETIME(), N'individual', 2, N'active');
GO

INSERT INTO dbo.user_balance
  (user_balance_id, user_id, amount_usd, updated_at)
VALUES
  (1,  1001, 300.00, SYSUTCDATETIME()),
  (2,  1002, 900.00, SYSUTCDATETIME()),
  (3,  1003, 70.00,  SYSUTCDATETIME()),
  (4,  1004, 70.00,  SYSUTCDATETIME()),
  (5,  1005, 70.00,  SYSUTCDATETIME()),
  (6,  1006, 70.00,  SYSUTCDATETIME()),
  (7,  1007, 70.00,  SYSUTCDATETIME()),
  (8,  1008, 70.00,  SYSUTCDATETIME()),
  (9,  1009, 70.00,  SYSUTCDATETIME()),
  (10, 1010, 70.00,  SYSUTCDATETIME()),
  (11, 1011, 70.00,  SYSUTCDATETIME()),
  (12, 1012, 70.00,  SYSUTCDATETIME()),
  (13, 1013, 70.00,  SYSUTCDATETIME()),
  (14, 1014, 70.00,  SYSUTCDATETIME()),
  (15, 1015, 70.00,  SYSUTCDATETIME()),
  (16, 1016, 70.00,  SYSUTCDATETIME()),
  (17, 1017, 70.00,  SYSUTCDATETIME()),
  (18, 1018, 70.00,  SYSUTCDATETIME()),
  (19, 1019, 70.00,  SYSUTCDATETIME()),
  (20, 1020, 70.00,  SYSUTCDATETIME()),
  (21, 1021, 70.00,  SYSUTCDATETIME()),
  (22, 1022, 70.00,  SYSUTCDATETIME()),
  (23, 1023, 0.00,   SYSUTCDATETIME()),
  (24, 1024, 0.00,   SYSUTCDATETIME());
GO

INSERT INTO dbo.user_services
  (id,   user_id, subscription_plan_id, one_time_service_id, start_at, end_at, status, price_usd)
VALUES
  (5001, 1001, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5002, 1001, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5003, 1001, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5004, 1002, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5005, 1002, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5006, 1002, 107, NULL, SYSUTCDATETIME(), NULL, 'active', 11.99),

  (5007, 1003, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5008, 1003, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5009, 1003, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5010, 1004, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5011, 1004, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5012, 1004, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),

  (5013, 1005, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5014, 1005, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),
  (5015, 1005, 108, NULL, SYSUTCDATETIME(), NULL, 'active', 3.99),

  (5016, 1006, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5017, 1006, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5018, 1006, 109, NULL, SYSUTCDATETIME(), NULL, 'active', 6.49),

  (5019, 1007, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5020, 1007, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),
  (5021, 1007, 110, NULL, SYSUTCDATETIME(), NULL, 'active', 12.99),

  (5022, 1008, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5023, 1008, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5024, 1008, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),

  (5025, 1009, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5026, 1009, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5027, 1009, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5028, 1010, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5029, 1010, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),
  (5030, 1010, 108, NULL, SYSUTCDATETIME(), NULL, 'active', 3.99),

  (5031, 1011, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5032, 1011, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),
  (5033, 1011, 109, NULL, SYSUTCDATETIME(), NULL, 'active', 6.49),

  (5034, 1012, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5035, 1012, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5036, 1012, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5037, 1013, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5038, 1013, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),
  (5039, 1013, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),

  (5040, 1014, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5041, 1014, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5042, 1014, 110, NULL, SYSUTCDATETIME(), NULL, 'active', 12.99),

  (5043, 1015, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5044, 1015, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),
  (5045, 1015, 108, NULL, SYSUTCDATETIME(), NULL, 'active', 3.99),

  (5046, 1016, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5047, 1016, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5048, 1016, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),

  (5049, 1017, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5050, 1017, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5051, 1017, 109, NULL, SYSUTCDATETIME(), NULL, 'active', 6.49),

  (5052, 1018, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5053, 1018, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),
  (5054, 1018, 110, NULL, SYSUTCDATETIME(), NULL, 'active', 12.99),

  (5055, 1019, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5056, 1019, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5057, 1019, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5058, 1020, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5059, 1020, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99),
  (5060, 1020, 109, NULL, SYSUTCDATETIME(), NULL, 'active', 6.49),

  (5061, 1021, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5062, 1021, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5063, 1021, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5064, 1022, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5065, 1022, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),
  (5066, 1022, 108, NULL, SYSUTCDATETIME(), NULL, 'active', 3.99),

  (5067, 1023, 101, NULL, SYSUTCDATETIME(), NULL, 'active', 2.99),
  (5068, 1023, 102, NULL, SYSUTCDATETIME(), NULL, 'active', 6.99),
  (5069, 1023, 103, NULL, SYSUTCDATETIME(), NULL, 'active', 4.99),

  (5070, 1024, 104, NULL, SYSUTCDATETIME(), NULL, 'active', 9.99),
  (5071, 1024, 105, NULL, SYSUTCDATETIME(), NULL, 'active', 7.99),
  (5072, 1024, 106, NULL, SYSUTCDATETIME(), NULL, 'active', 5.99);
GO

INSERT INTO dbo.user_services
  (id, user_id, subscription_plan_id, one_time_service_id, start_at, end_at, status, price_usd)
VALUES
  (5073, 1001, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5074, 1001, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5075, 1001, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5076, 1002, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5077, 1002, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),

  (5078, 1003, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5079, 1003, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5080, 1004, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5081, 1004, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5082, 1004, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5083, 1005, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5084, 1005, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),

  (5085, 1006, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5086, 1006, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5087, 1006, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5088, 1007, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5089, 1007, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5090, 1008, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5091, 1008, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5092, 1009, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5093, 1009, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5094, 1009, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5095, 1010, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5096, 1010, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5097, 1011, NULL, 201, SYSUTCDATETIME(), NULL, 'active', 49.00),
  (5098, 1011, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5099, 1011, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00),

  (5100, 1012, NULL, 202, SYSUTCDATETIME(), NULL, 'active', 79.00),
  (5101, 1012, NULL, 203, SYSUTCDATETIME(), NULL, 'active', 129.00);
GO

INSERT INTO dbo.balance_transactions
  (id,   user_service_id, user_balance_id, op_type,   amount_usd, created_at,        note)
VALUES
  (8001, NULL, 1, 'top_up', 1500.00, SYSUTCDATETIME(), N'Поповнення балансу великого клієнта'),
  (8002, 5001, 1, 'charge',  500.00, SYSUTCDATETIME(), N'Оплата сервісів'),
  (8003, 5002, 1, 'charge',  400.00, SYSUTCDATETIME(), N'Оплата сервісів'),
  (8004, 5003, 1, 'charge',  300.00, SYSUTCDATETIME(), N'Оплата сервісів'),

  (8005, NULL, 2, 'top_up', 2000.00, SYSUTCDATETIME(), N'Поповнення балансу великого клієнта'),
  (8006, 5004, 2, 'charge',  500.00, SYSUTCDATETIME(), N'Оплата сервісів'),
  (8007, 5005, 2, 'charge',  400.00, SYSUTCDATETIME(), N'Оплата сервісів'),
  (8008, 5006, 2, 'charge',  200.00, SYSUTCDATETIME(), N'Оплата сервісів'),

  (8009,  5007,  3, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8010,  5007,  3, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8011,  5010,  4, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8012,  5010,  4, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8013,  5013,  5, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8014,  5013,  5, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8015,  5016,  6, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8016,  5016,  6, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8017,  5019,  7, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8018,  5019,  7, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8019,  5022,  8, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8020,  5022,  8, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8021,  5025,  9, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8022,  5025,  9, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8023,  5028, 10, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8024,  5028, 10, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8025,  5031, 11, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8026,  5031, 11, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8027,  5034, 12, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8028,  5034, 12, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8029,  5037, 13, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8030,  5037, 13, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8031,  5040, 14, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8032,  5040, 14, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8033,  5043, 15, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8034,  5043, 15, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8035,  5046, 16, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8036,  5046, 16, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8037,  5049, 17, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8038,  5049, 17, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8039,  5052, 18, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8040,  5052, 18, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8041,  5055, 19, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8042,  5055, 19, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8043,  5058, 20, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8044,  5058, 20, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8045,  5061, 21, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8046,  5061, 21, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата'),

  (8047,  5064, 22, 'top_up', 100.00, SYSUTCDATETIME(), N'Поповнення балансу'),
  (8048,  5064, 22, 'charge',  30.00, SYSUTCDATETIME(), N'Місячна оплата');
GO

INSERT INTO dbo.payments
  (id,   user_balance_id, amount_usd, method,   status,    paid_at)
VALUES
  (9001, 1, 1500.00, 'card', 'success', SYSUTCDATETIME()),
  (9002, 2, 2000.00, 'card', 'success', SYSUTCDATETIME()),
  (9003, 3,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9004, 4,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9005, 5,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9006, 6,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9007, 7,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9008, 8,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9009, 9,  100.00, 'card', 'success', SYSUTCDATETIME()),
  (9010,10, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9011,11, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9012,12, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9013,13, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9014,14, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9015,15, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9016,16, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9017,17, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9018,18, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9019,19, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9020,20, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9021,21, 100.00, 'card', 'success', SYSUTCDATETIME()),
  (9022,22, 100.00, 'card', 'success', SYSUTCDATETIME());
GO

SELECT
  u.id AS user_id,
  u.full_name,
  r.name AS role_name,
  COALESCE(sp.plan_name, ots.item_name) AS product_name,
  us.status AS subscription_status,
  ub.amount_usd AS balance_usd
FROM dbo.users u
LEFT JOIN dbo.roles r               ON r.id = u.role_id
LEFT JOIN dbo.user_services us      ON us.user_id = u.id
LEFT JOIN dbo.subscription_plans sp ON sp.id = us.subscription_plan_id
LEFT JOIN dbo.one_time_services ots ON ots.id = us.one_time_service_id
LEFT JOIN dbo.user_balance ub       ON ub.user_id = u.id;

SELECT TOP 5 * FROM dbo.roles;
SELECT TOP 5 * FROM dbo.users;
SELECT TOP 10 * FROM dbo.services;
SELECT TOP 5 * FROM dbo.subscription_plans;
SELECT TOP 5 * FROM dbo.one_time_services;
SELECT TOP 5 * FROM dbo.user_services;
SELECT TOP 5 * FROM dbo.user_balance;
SELECT TOP 5 * FROM dbo.balance_transactions;
SELECT TOP 5 * FROM dbo.payments;
GO

SELECT
    s.name          AS service_name,
    sp.plan_name    AS plan_name,
    sp.price_usd    AS monthly_price_usd,
    COUNT(*)        AS active_subscriptions,
    sp.price_usd * COUNT(*) AS monthly_revenue_usd
FROM dbo.user_services us
JOIN dbo.subscription_plans sp ON sp.id = us.subscription_plan_id
JOIN dbo.services s           ON s.id = sp.service_id
WHERE
    us.status = 'active'
GROUP BY
    s.name,
    sp.plan_name,
    sp.price_usd
ORDER BY
    monthly_revenue_usd DESC;
GO

SELECT
    revenue_type,
    SUM(amount_usd) AS total_revenue_usd
FROM (
    SELECT
        'monthly' AS revenue_type,
        us.price_usd AS amount_usd
    FROM dbo.user_services us
    JOIN dbo.subscription_plans sp ON sp.id = us.subscription_plan_id
    JOIN dbo.services s            ON s.id = sp.service_id
    WHERE s.service_type = 'monthly'

    UNION ALL

    SELECT
        'lifetime' AS revenue_type,
        us.price_usd AS amount_usd
    FROM dbo.user_services us
    JOIN dbo.one_time_services ots ON ots.id = us.one_time_service_id
    JOIN dbo.services s            ON s.id = ots.service_id
    WHERE s.service_type IN ('one_time','lifetime')
) AS t
GROUP BY
    revenue_type;
GO

SELECT TOP 5
    u.id          AS user_id,
    u.full_name   AS full_name,
    SUM(bt.amount_usd) AS total_spent_usd
FROM dbo.balance_transactions bt
JOIN dbo.user_balance ub ON ub.user_balance_id = bt.user_balance_id
JOIN dbo.users u         ON u.id = ub.user_id
WHERE
    bt.op_type = 'charge'
GROUP BY
    u.id,
    u.full_name
ORDER BY
    total_spent_usd DESC;
GO

SELECT
    u.id AS user_id,
    u.full_name,
    u.email,
    SUM(bt.amount_usd) AS total_spent_usd
FROM dbo.users u
JOIN dbo.user_balance ub ON ub.user_id = u.id
JOIN dbo.balance_transactions bt ON bt.user_balance_id = ub.user_balance_id
WHERE
    u.user_type = 'business'
    AND bt.op_type = 'charge'
GROUP BY
    u.id,
    u.full_name,
    u.email
HAVING
    SUM(bt.amount_usd) >= 1000
ORDER BY
    total_spent_usd DESC;
GO

SELECT
    u.id AS user_id,
    u.full_name,
    u.email,
    MAX(bt.created_at) AS last_top_up_date
FROM dbo.users u
JOIN dbo.user_balance ub ON ub.user_id = u.id
LEFT JOIN dbo.balance_transactions bt 
    ON bt.user_balance_id = ub.user_balance_id
    AND bt.op_type = 'top_up'
GROUP BY
    u.id,
    u.full_name,
    u.email
HAVING
    MAX(bt.created_at) IS NULL            
    OR MAX(bt.created_at) < DATEADD(YEAR, -1, SYSUTCDATETIME()) 
ORDER BY
    last_top_up_date ASC;
GO
