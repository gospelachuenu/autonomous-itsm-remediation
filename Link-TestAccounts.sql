USE [d3353718];
GO
IF COL_LENGTH('dbo.Employees', 'TestAccountName') IS NULL
    ALTER TABLE dbo.Employees ADD TestAccountName nvarchar(64) NULL;
GO
UPDATE dbo.Employees SET TestAccountName = N'svc_test01' WHERE EmployeeID = 1001;
UPDATE dbo.Employees SET TestAccountName = N'svc_test02' WHERE EmployeeID = 1002;
UPDATE dbo.Employees SET TestAccountName = N'svc_test03' WHERE EmployeeID = 1003;
UPDATE dbo.Employees SET TestAccountName = N'svc_test04' WHERE EmployeeID = 1004;
UPDATE dbo.Employees SET TestAccountName = N'svc_test05' WHERE EmployeeID = 1005;
GO
SELECT EmployeeID, TestAccountName FROM dbo.Employees WHERE TestAccountName IS NOT NULL;
