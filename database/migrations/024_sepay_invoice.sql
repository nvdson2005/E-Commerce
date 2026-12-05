IF COL_LENGTH('dbo.Orders', 'SePayInvoice') IS NULL
  ALTER TABLE dbo.Orders ADD SePayInvoice NVARCHAR(64) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_Orders_SePayInvoice' AND object_id = OBJECT_ID('dbo.Orders'))
  CREATE UNIQUE INDEX UX_Orders_SePayInvoice ON dbo.Orders (SePayInvoice) WHERE SePayInvoice IS NOT NULL;
