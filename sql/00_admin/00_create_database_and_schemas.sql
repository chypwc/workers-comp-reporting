USE WorkersCompReporting;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'raw')
    EXEC('CREATE SCHEMA raw');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'stg')
    EXEC('CREATE SCHEMA stg');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'int')
    EXEC('CREATE SCHEMA int');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'mart')
    EXEC('CREATE SCHEMA mart');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'map')
    EXEC('CREATE SCHEMA map');
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'dq')
    EXEC('CREATE SCHEMA dq');
GO

SELECT
    name AS schema_name
FROM sys.schemas
WHERE name IN ('raw', 'stg', 'int', 'mart', 'map', 'dq')
ORDER BY name;
