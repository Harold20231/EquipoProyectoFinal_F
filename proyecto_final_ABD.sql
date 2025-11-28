CREATE DATABASE ProyectoAdmin;
GO
USE ProyectoAdmin;
GO

--Creacion de tablas
CREATE TABLE MEMBRESIAS (
    IdMembresia INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NombreMembresia NVARCHAR(100) NOT NULL,
    Precio DECIMAL(10,2) NOT NULL,
    DuracionDias INT NOT NULL,
    Descripcion NVARCHAR(500) NULL,
    FechaCreacion DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
CREATE TABLE SOCIOS (
    IdSocio INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL,
    Apellido NVARCHAR(100) NOT NULL,
    FechaNacimiento DATE NULL,
    Telefono NVARCHAR(20) NULL,
    Email NVARCHAR(200) NULL,
    Direccion NVARCHAR(300) NULL,
    FechaIngreso DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    Estado NVARCHAR(20) NOT NULL DEFAULT 'ACTIVO',
    IdMembresia INT NULL,
    CONSTRAINT UQ_SOCIOS_EMAIL UNIQUE (Email)
);
GO
CREATE TABLE ENTRENADORES (
    IdEntrenador INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombre NVARCHAR(100) NOT NULL,
    Apellido NVARCHAR(100) NOT NULL,
    Especialidad NVARCHAR(150) NULL,
    Telefono NVARCHAR(20) NULL,
    Email NVARCHAR(200) NULL,
    FechaContratacion DATE NULL,
    Estado NVARCHAR(20) NOT NULL DEFAULT 'ACTIVO'
);
GO
CREATE TABLE CLASES (
    IdClase INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NombreClase NVARCHAR(150) NOT NULL,
    Descripcion NVARCHAR(500) NULL,
    DuracionMinutos INT NOT NULL,
    Capacidad INT NOT NULL,
    Nivel NVARCHAR(50) NULL
);
GO
CREATE TABLE CLASEHORARIOS (
    IdClaseHorario INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    IdClase INT NOT NULL,
    FechaHoraInicio DATETIME2 NOT NULL,
    FechaHoraFin DATETIME2 NOT NULL,
    IdEntrenador INT NULL,
    Sala NVARCHAR(100) NULL,
    CapacidadOverride INT NULL,
    Estado NVARCHAR(20) NOT NULL DEFAULT 'PROGRAMADA'
);
GO
CREATE TABLE RESERVAS (
    IdReserva INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    IdSocio INT NOT NULL,
    IdClaseHorario INT NOT NULL,
    FechaReserva DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    EstadoReserva NVARCHAR(20) NOT NULL DEFAULT 'CONFIRMADA',
    FechaCancelacion DATETIME2 NULL,
    Observaciones NVARCHAR(500) NULL
);
GO
CREATE TABLE PAGOS (
    IdPago INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    IdSocio INT NOT NULL,
    FechaPago DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
    Monto DECIMAL(10,2) NOT NULL,
    MetodoPago NVARCHAR(50) NULL,
    ReferenciaPago NVARCHAR(200) NULL,
    IdReserva INT NULL,
    TipoPago NVARCHAR(50) NULL
);
GO
CREATE TABLE BackupLog (
    IdLog INT IDENTITY(1,1) PRIMARY KEY,
    TipoBackup NVARCHAR(50),
    RutaArchivo NVARCHAR(500),
    Resultado NVARCHAR(100),
    FechaHora DATETIME2 DEFAULT SYSUTCDATETIME()
);
GO
--2) Creación de indices recomendados
CREATE NONCLUSTERED INDEX IX_RESERVAS_SOCIO_CLASSH
ON RESERVAS (IdSocio, IdClaseHorario, FechaReserva);

CREATE NONCLUSTERED INDEX IX_CLASEHORARIOS_CLASE_FECHA
ON CLASEHORARIOS (IdClase, FechaHoraInicio);

CREATE NONCLUSTERED INDEX IX_PAGOS_FECHAPAGO
ON PAGOS (FechaPago);
GO
--3) Creación de llaves foráneas
-- 1. MEMBRESIAS -> SOCIOS
ALTER TABLE SOCIOS
ADD CONSTRAINT FK_SOCIOS_MEMBRESIAS
FOREIGN KEY (IdMembresia) REFERENCES MEMBRESIAS (IdMembresia)
ON DELETE SET NULL
ON UPDATE NO ACTION;
GO

-- 2. CLASES -> CLASEHORARIOS
ALTER TABLE CLASEHORARIOS
ADD CONSTRAINT FK_CLASEHORARIOS_CLASES
FOREIGN KEY (IdClase) REFERENCES CLASES (IdClase)
ON DELETE CASCADE
ON UPDATE NO ACTION;
GO

-- 3. ENTRENADORES -> CLASEHORARIOS
ALTER TABLE CLASEHORARIOS
ADD CONSTRAINT FK_CLASEHORARIOS_ENTRENADORES
FOREIGN KEY (IdEntrenador) REFERENCES ENTRENADORES (IdEntrenador)
ON DELETE SET NULL
ON UPDATE NO ACTION;
GO

-- relaciones de socios, reservas y pagos
ALTER TABLE RESERVAS
ADD CONSTRAINT FK_RESERVAS_SOCIOS
FOREIGN KEY (IdSocio) REFERENCES SOCIOS (IdSocio)
ON DELETE CASCADE
ON UPDATE NO ACTION;
GO

ALTER TABLE RESERVAS
ADD CONSTRAINT FK_RESERVAS_CLASEHORARIOS
FOREIGN KEY (IdClaseHorario) REFERENCES CLASEHORARIOS (IdClaseHorario)
ON DELETE CASCADE
ON UPDATE NO ACTION;
GO

ALTER TABLE PAGOS
ADD CONSTRAINT FK_PAGOS_SOCIOS
FOREIGN KEY (IdSocio) REFERENCES SOCIOS (IdSocio)
ON DELETE NO ACTION
ON UPDATE NO ACTION;
GO

ALTER TABLE PAGOS
ADD CONSTRAINT FK_PAGOS_RESERVAS
FOREIGN KEY (IdReserva) REFERENCES RESERVAS (IdReserva)
ON DELETE SET NULL
ON UPDATE NO ACTION;
GO
--4) Estrategias de Backup y recuperación
--	a. Backup FULL
BACKUP DATABASE ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_Full.bak'
WITH FORMAT, INIT, NAME = 'Respaldo completo ProyectoAdmin', STATS = 10;
GO
--	b. BACKUP DIFF
BACKUP DATABASE ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_Diff.bak'
WITH DIFFERENTIAL, NAME = 'Respaldo diferencial ProyectoAdmin', STATS = 10;
GO

--	c. Backup del log
ALTER DATABASE ProyectoAdmin SET RECOVERY FULL;
GO
BACKUP LOG ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_Log.trn'
WITH NAME = 'Respaldo de log ProyectoAdmin';
GO

--	d. Restauración de respaldo completa
RESTORE DATABASE ProyectoAdmin_Restaurada
FROM DISK = 'C:\backups\ProyectoAdmin_Full.bak'
WITH MOVE 'ProyectoAdmin' TO 'C:\SQLData\ProyectoAdmin_Restaurada.mdf',
     MOVE 'ProyectoAdmin_log' TO 'C:\SQLData\ProyectoAdmin_Restaurada.ldf',
     RECOVERY, REPLACE;
GO

--5) Mantenimiento e índices
--	a. FRAGMENTACIÓN antes del mantenimiento y creacion de indices
SELECT
    OBJECT_NAME(ips.object_id) AS NombreTabla,
    i.name AS NombreIndice,
    ips.avg_fragmentation_in_percent AS FragmentacionPorcentaje,
    ips.page_count AS NumeroPaginas
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'DETAILED') ips
JOIN sys.indexes i 
    ON ips.object_id = i.object_id 
    AND ips.index_id = i.index_id
WHERE ips.avg_fragmentation_in_percent > 5
ORDER BY FragmentacionPorcentaje DESC;
--	b. Mantenimiento 
	-- Tabla temporal con índices fragmentados
SELECT  
    OBJECT_NAME(ips.object_id) AS TableName,
    i.name AS IndexName,
    ips.avg_fragmentation_in_percent AS Frag
INTO #Frag
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'DETAILED') ips
JOIN sys.indexes i 
    ON ips.object_id = i.object_id 
    AND ips.index_id = i.index_id
WHERE ips.avg_fragmentation_in_percent > 5;

DECLARE @table SYSNAME, @index SYSNAME, @frag FLOAT;

DECLARE cur CURSOR FOR
SELECT TableName, IndexName, Frag FROM #Frag;

OPEN cur;
FETCH NEXT FROM cur INTO @table, @index, @frag;

WHILE @@FETCH_STATUS = 0
BEGIN
    DECLARE @sql NVARCHAR(400);

    SET @sql = 
        N'ALTER INDEX [' + @index + '] ON [' + @table + N'] ' +
        CASE 
            WHEN @frag > 30 THEN 'REBUILD;' 
            ELSE 'REORGANIZE;' 
        END;

    PRINT 'Corrigiendo índice: ' + @index + ' en tabla ' + @table;
    EXEC(@sql);

    FETCH NEXT FROM cur INTO @table, @index, @frag;
END;

CLOSE cur;
DEALLOCATE cur;
DROP TABLE #Frag;


--	c. CREACIÓN DE ÍNDICES DE OPTIMIZACIÓN
	-- Índice en CLASEHORARIOS: Acelera búsquedas de la programacion de clases por tipo y fecha
CREATE NONCLUSTERED INDEX IX_CLASEHORARIOS_CLASE_FECHA
ON Clases.CLASEHORARIOS (IdClase, FechaHoraInicio);

	-- Índice en Pagos: Mejora el rendimiento de los reportes financieros que agrupan o filtran fecha de la transacccion
CREATE NONCLUSTERED INDEX IX_PAGOS_FECHAPAGO
ON Contabilidad.PAGOS (FechaPago);

	-- Índice en Entrenadores: Optimizacion para busquedas rapidas en personal y apellidos
CREATE NONCLUSTERED INDEX IX_ENTRENADORES_APELLIDO
ON Clases.ENTRENADORES (Apellido, Nombre);

--	d. CONSULTAS AVANZADAS (FUNCIONES VENTANA)
	-- Ranking de Socios por Reservas
SELECT
    S.Nombre,
    S.Apellido,
    COUNT(R.IdReserva) AS TotalReservas,
    RANK() OVER (ORDER BY COUNT(R.IdReserva) DESC) AS PosicionRanking
FROM Socios.SOCIOS S
JOIN Reservas.RESERVAS R ON S.IdSocio = R.IdSocio
GROUP BY S.IdSocio, S.Nombre, S.Apellido
ORDER BY PosicionRanking;
	-- Ingreso acumulado (Running Total)
SELECT
    FechaPago,
    Monto,
    MetodoPago,
    SUM(Monto) OVER (ORDER BY FechaPago ASC ROWS UNBOUNDED PRECEDING) AS IngresoAcumulado
FROM Contabilidad.PAGOS
ORDER BY FechaPago;
	-- Comparación de duración vs promedio por nivel
SELECT
    NombreClase,
    Nivel,
    DuracionMinutos,
    AVG(DuracionMinutos) OVER (PARTITION BY Nivel) AS PromedioDuracionNivel
FROM Clases.CLASES
ORDER BY Nivel, NombreClase;

PRINT '>> TODO FINALIZADO.';
GO

--6) Esquemas, roles, permisos y auditoria, se realizan pruebas de acceso y comprobación
-- CONFIGURACIÓN DE SEGURIDAD Y ROLES
USE master;
ALTER DATABASE ProyectoAdmin SET CONTAINMENT = PARTIAL WITH ROLLBACK IMMEDIATE;

USE ProyectoAdmin;

-- Crear usuarios autocontenidos
CREATE USER administrador_gimnasio WITH PASSWORD = 'Gimnasio@0225';
CREATE USER entrenador_gimnasio WITH PASSWORD = 'Coach!25';
CREATE USER socio_gimnasio WITH PASSWORD = 'socio$gym25';
CREATE USER recepcionista_gimnasio WITH PASSWORD = 'recepcion@25&';

-- Crear roles por función
CREATE ROLE rol_administrador_gimnasio;
CREATE ROLE rol_entrenador_gimnasio;
CREATE ROLE rol_socio_gimnasio;
CREATE ROLE rol_recepcionista_gimnasio;

-- Asignar usuarios a roles
ALTER ROLE rol_administrador_gimnasio ADD MEMBER administrador_gimnasio;
ALTER ROLE rol_entrenador_gimnasio ADD MEMBER entrenador_gimnasio;
ALTER ROLE rol_socio_gimnasio ADD MEMBER socio_gimnasio;
ALTER ROLE rol_recepcionista_gimnasio ADD MEMBER recepcionista_gimnasio;

-- ORGANIZACIÓN EN ESQUEMAS FUNCIONALES
GO
CREATE SCHEMA Contabilidad AUTHORIZATION administrador_gimnasio;
GO
CREATE SCHEMA Clases AUTHORIZATION administrador_gimnasio;
GO
CREATE SCHEMA Socios AUTHORIZATION administrador_gimnasio;
GO
CREATE SCHEMA Reservas AUTHORIZATION administrador_gimnasio;
GO

-- Mover tablas a esquemas según función
ALTER SCHEMA Contabilidad TRANSFER dbo.PAGOS;
ALTER SCHEMA Clases TRANSFER dbo.CLASES;
ALTER SCHEMA Clases TRANSFER dbo.CLASEHORARIOS;
ALTER SCHEMA Clases TRANSFER dbo.ENTRENADORES;
ALTER SCHEMA Socios TRANSFER dbo.SOCIOS;
ALTER SCHEMA Socios TRANSFER dbo.MEMBRESIAS;
ALTER SCHEMA Reservas TRANSFER dbo.RESERVAS;

-- ASIGNACIÓN DE PERMISOS POR ROL

-- Administrador: control total sobre todos los esquemas
GRANT CONTROL ON SCHEMA::Contabilidad TO rol_administrador_gimnasio;
GRANT CONTROL ON SCHEMA::Clases TO rol_administrador_gimnasio;
GRANT CONTROL ON SCHEMA::Socios TO rol_administrador_gimnasio;
GRANT CONTROL ON SCHEMA::Reservas TO rol_administrador_gimnasio;

-- Entrenador: lectura sobre clases, horarios, reservas y socios
GRANT SELECT ON Clases.CLASES TO rol_entrenador_gimnasio;
GRANT SELECT ON Clases.CLASEHORARIOS TO rol_entrenador_gimnasio;
GRANT SELECT ON Reservas.RESERVAS TO rol_entrenador_gimnasio;
GRANT SELECT ON Socios.SOCIOS TO rol_entrenador_gimnasio;

-- Socio: lectura sobre reservas, horarios y entrenadores
GRANT SELECT ON Reservas.RESERVAS TO rol_socio_gimnasio;
GRANT SELECT ON Clases.CLASEHORARIOS TO rol_socio_gimnasio;
GRANT SELECT ON Clases.ENTRENADORES TO rol_socio_gimnasio;

-- Recepcionista: gestión operativa completa
GRANT SELECT, INSERT, UPDATE ON Reservas.RESERVAS TO rol_recepcionista_gimnasio;
GRANT SELECT, INSERT, UPDATE ON Clases.CLASES TO rol_recepcionista_gimnasio;
GRANT SELECT, INSERT, UPDATE ON Socios.MEMBRESIAS TO rol_recepcionista_gimnasio;
GRANT SELECT, INSERT, UPDATE ON Socios.SOCIOS TO rol_recepcionista_gimnasio;
GRANT SELECT, INSERT ON Contabilidad.PAGOS TO rol_recepcionista_gimnasio;

-- AUDITORÍA A NIVEL SERVIDOR
USE master;

IF EXISTS (SELECT * FROM sys.server_audits WHERE name = 'AuditGimnasio')
    DROP SERVER AUDIT AuditGimnasio;

CREATE SERVER AUDIT AuditGimnasio
TO FILE (FILEPATH = 'C:\SQLAudits\AuditsGimnasio', MAXSIZE = 10 MB, MAX_FILES = 20)
WITH (ON_FAILURE = CONTINUE);

ALTER SERVER AUDIT AuditGimnasio WITH (STATE = ON);

-- AUDITORÍA A NIVEL DE BASE DE DATOS
USE ProyectoAdmin;

IF EXISTS (SELECT * FROM sys.database_audit_specifications WHERE name = 'AuditGimnasioBD')
    DROP DATABASE AUDIT SPECIFICATION AuditGimnasioBD;

CREATE DATABASE AUDIT SPECIFICATION AuditGimnasioBD
FOR SERVER AUDIT AuditGimnasio
ADD (SELECT ON Reservas.RESERVAS BY rol_entrenador_gimnasio),
ADD (SELECT ON Socios.SOCIOS BY rol_entrenador_gimnasio),
ADD (SELECT ON Contabilidad.PAGOS BY rol_entrenador_gimnasio),
ADD (SELECT ON Reservas.RESERVAS BY rol_socio_gimnasio),
ADD (SELECT ON Clases.ENTRENADORES BY rol_socio_gimnasio),
ADD (INSERT ON Contabilidad.PAGOS BY rol_recepcionista_gimnasio),
ADD (UPDATE ON Socios.SOCIOS BY rol_recepcionista_gimnasio),
ADD (SELECT ON Contabilidad.PAGOS BY rol_recepcionista_gimnasio),
ADD (INSERT ON Reservas.RESERVAS BY rol_recepcionista_gimnasio)
WITH (STATE = ON);

-- VERIFICACIÓN DE AUDITORÍA
SELECT name, is_state_enabled FROM sys.server_audits;
SELECT name, is_state_enabled FROM sys.database_audit_specifications;

-- PRUEBAS DE ACCESO
EXECUTE AS USER = 'administrador_gimnasio';
SELECT * FROM Contabilidad.PAGOS;
REVERT;

EXECUTE AS USER = 'socio_gimnasio';
SELECT * FROM Contabilidad.PAGOS;
REVERT;

EXECUTE AS USER = 'entrenador_gimnasio';
SELECT * FROM Contabilidad.PAGOS;
REVERT;

EXECUTE AS USER = 'entrenador_gimnasio';
SELECT * FROM Clases.CLASEHORARIOS;
REVERT;

EXECUTE AS USER = 'socio_gimnasio';
SELECT * FROM Clases.ENTRENADORES;
REVERT;

EXECUTE AS USER = 'recepcionista_gimnasio';
SELECT * FROM Contabilidad.PAGOS;
REVERT;

EXECUTE AS USER = 'recepcionista_gimnasio';
INSERT INTO Socios.MEMBRESIAS (NombreMembresia, Precio, DuracionDias, Descripcion)
VALUES ('Entrenamiento Express', 25.00, 15, 'Acceso limitado a clases grupales y zona cardio');
REVERT;

EXECUTE AS USER = 'recepcionista_gimnasio';
INSERT INTO Reservas.RESERVAS(IdSocio, IdClaseHorario, FechaReserva, EstadoReserva, FechaCancelacion, Observaciones)
VALUES(7, 15, GETDATE(), 'ACTIVA', NULL, 'Reserva creada por recepcionista');
REVERT;

EXECUTE AS USER = 'recepcionista_gimnasio';
UPDATE Socios.SOCIOS
SET Direccion = 'Colonia San Luis, San Salvador'
WHERE IdSocio = 7;
REVERT;

-- CONSULTA DE REGISTROS DE AUDITORÍA
SELECT * FROM sys.fn_get_audit_file('C:\SQLAudits\AuditsGimnasio\*', DEFAULT, DEFAULT);

-- DIMENSIONAMIENTO DE TABLAS 
-- Dimensionamiento de tablas sin índices: Este bloque calcula el tamaño físico de cada tabla en KB, considerando:
-- Total de páginas asignadas, páginas realmente usadas y páginas que contienen datos.

SELECT 
    t.name AS Tabla,
    SUM(a.total_pages) * 8 AS TamañoTotal_KB,
    SUM(a.used_pages) * 8 AS TamañoUsado_KB,
    SUM(a.data_pages) * 8 AS TamañoDatos_KB
FROM sys.tables t
JOIN sys.indexes i ON t.object_id = i.object_id
JOIN sys.partitions p ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.allocation_units a ON p.partition_id = a.container_id
GROUP BY t.name
ORDER BY TamañoTotal_KB DESC;

-- Dimensionamiento de índices: Este bloque analiza cada índice en la base de datos y calcula:
-- Tamaño del índice en KB (page_count * 8), porcentaje de fragmentación.
-- Sirve para evaluar el impacto de los índices en el almacenamiento y justificar mantenimiento.
SELECT 
    OBJECT_NAME(i.object_id) AS Tabla,
    i.name AS Indice,
    ps.page_count * 8 AS TamañoIndice_KB,
    ps.avg_fragmentation_in_percent AS Fragmentacion
FROM sys.indexes i
JOIN sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'DETAILED') ps
    ON i.object_id = ps.object_id AND i.index_id = ps.index_id
WHERE i.index_id > 0
ORDER BY Tabla, TamañoIndice_KB DESC;


-- Dimensionamiento completo (tablas + índices)
-- Este bloque presenta una visión consolidada del uso de espacio por tabla:
-- Datos_KB: espacio ocupado por los datos, índices_KB: espacio ocupado por los índices, total_KB: suma total de ambos

SELECT 
    t.name AS Tabla,
    SUM(a.data_pages) * 8 AS Datos_KB,
    SUM(a.total_pages - a.data_pages) * 8 AS Indices_KB,
    SUM(a.total_pages) * 8 AS Total_KB
FROM sys.tables t
JOIN sys.indexes i ON t.object_id = i.object_id
JOIN sys.partitions p ON i.object_id = p.object_id AND i.index_id = p.index_id
JOIN sys.allocation_units a ON p.partition_id = a.container_id
GROUP BY t.name
ORDER BY Total_KB DESC;

--7) Backups programados 
-- Establecer RECOVERY FULL para permitir backup del log frecuente
ALTER DATABASE ProyectoAdmin SET RECOVERY FULL;
GO


-- Estrategia de backup y recuperación
-- Backup FULL (semanal)
BACKUP DATABASE ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_FULL.bak'
WITH INIT,
     FORMAT,
     NAME = 'ProyectoAdmin Full Weekly',
     STATS = 10;
GO
INSERT INTO BackupLog (TipoBackup, RutaArchivo, Resultado)
VALUES ('FULL', 'C:\backups\ProyectoAdmin_FULL.bak', 'OK');

-- Backup DIFERENCIAL (diario)
BACKUP DATABASE ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_DIFF.bak'
WITH DIFFERENTIAL,
     NAME = 'ProyectoAdmin Differential Daily',
     STATS = 10;
GO
INSERT INTO BackupLog (TipoBackup, RutaArchivo, Resultado)
VALUES ('DIFFERENTIAL', 'C:\backups\ProyectoAdmin_DIFF.bak', 'OK');

-- Backup LOG (cada 15 minutos)
BACKUP LOG ProyectoAdmin
TO DISK = 'C:\backups\ProyectoAdmin_LOG.trn'
WITH NAME = 'ProyectoAdmin Log Backup';
GO
INSERT INTO BackupLog (TipoBackup, RutaArchivo, Resultado)
VALUES ('LOG', 'C:\backups\ProyectoAdmin_LOG.trn', 'OK');

-- Simulación de restauración de respaldo completa
RESTORE DATABASE ProyectoAdmin_Restaurada
FROM DISK = 'C:\backups\ProyectoAdmin_Full.bak'
WITH MOVE 'ProyectoAdmin' TO 'C:\SQLData\ProyectoAdmin_Restaurada.mdf',
     MOVE 'ProyectoAdmin_log' TO 'C:\SQLData\ProyectoAdmin_Restaurada.ldf',
     RECOVERY, REPLACE;
GO


-- JOBS
-- Para FULL semanal
USE msdb;
GO

EXEC msdb.dbo.sp_add_schedule
    @schedule_name = 'SCH_BackupFull_Semanal',
    @freq_type = 8,              -- semanal
    @freq_interval = 1,          -- domingo
    @freq_recurrence_factor = 1, -- obligatorio para semanal
    @active_start_time = 020000; -- 2:00 AM
GO


EXEC msdb.dbo.sp_add_job
    @job_name = 'JOB_BackupFull_ProyectoAdmin',
    @enabled = 1,
    @description = 'Backup FULL semanal de ProyectoAdmin';
GO

EXEC msdb.dbo.sp_add_jobstep
    @job_name = 'JOB_BackupFull_ProyectoAdmin',
    @step_name = 'Backup FULL',
    @subsystem = 'TSQL',
    @command = '
        BACKUP DATABASE ProyectoAdmin
        TO DISK = ''C:\backups\ProyectoAdmin_FULL.bak''
        WITH INIT, FORMAT, STATS = 10;

        INSERT INTO ProyectoAdmin.dbo.BackupLog (TipoBackup, RutaArchivo, Resultado)
        VALUES (''FULL'', ''C:\backups\ProyectoAdmin_FULL.bak'', ''OK'');
    ',
    @retry_attempts = 3,
    @retry_interval = 5;
GO

EXEC msdb.dbo.sp_attach_schedule
    @job_name = 'JOB_BackupFull_ProyectoAdmin',
    @schedule_name = 'SCH_BackupFull_Semanal';
GO

EXEC msdb.dbo.sp_add_jobserver
    @job_name = 'JOB_BackupFull_ProyectoAdmin',
    @server_name = @@SERVERNAME;
GO

-- Para Diferential diario
EXEC sp_add_job
    @job_name = 'JOB_BackupDiff_ProyectoAdmin';

EXEC sp_add_jobstep
    @job_name = 'JOB_BackupDiff_ProyectoAdmin',
    @step_name = 'Backup DIFERENCIAL',
    @subsystem = 'TSQL',
    @command = '
        BACKUP DATABASE ProyectoAdmin
        TO DISK = ''C:\backups\ProyectoAdmin_DIFF.bak''
        WITH DIFFERENTIAL, STATS = 10;
        INSERT INTO ProyectoAdmin.dbo.BackupLog (TipoBackup, RutaArchivo, Resultado)
        VALUES (''DIFF'', ''C:\backups\ProyectoAdmin_DIFF.bak'', ''OK'');
    ';

EXEC msdb.dbo.sp_add_schedule
    @schedule_name = 'SCH_BackupDiff_Diario',
    @freq_type = 4,              -- diario
    @freq_interval = 1,          -- cada 1 día (obligatorio)
    @active_start_time = 020000; -- 2:00 AM
GO

EXEC sp_attach_schedule
    @job_name = 'JOB_BackupDiff_ProyectoAdmin',
    @schedule_name = 'SCH_BackupDiff_Diario';

	IF NOT EXISTS (
    SELECT 1 
    FROM msdb.dbo.sysjobservers js
    JOIN msdb.dbo.sysjobs j ON js.job_id = j.job_id
    WHERE j.name = 'JOB_BackupDiff_ProyectoAdmin'
)
BEGIN
    EXEC msdb.dbo.sp_add_jobserver
        @job_name = 'JOB_BackupDiff_ProyectoAdmin',
        @server_name = 'ROSTORRES05';
END

-- Log 15 min
EXEC sp_add_job
    @job_name = 'JOB_BackupLog_ProyectoAdmin';

EXEC sp_add_jobstep
    @job_name = 'JOB_BackupLog_ProyectoAdmin',
    @step_name = 'Backup LOG',
    @subsystem = 'TSQL',
    @command = '
        BACKUP LOG ProyectoAdmin
        TO DISK = ''C:\backups\ProyectoAdmin_LOG.trn''
        WITH STATS = 10;
        INSERT INTO ProyectoAdmin.dbo.BackupLog (TipoBackup, RutaArchivo, Resultado)
        VALUES (''LOG'', ''C:\backups\ProyectoAdmin_LOG.trn'', ''OK'');
    ';

EXEC sp_add_schedule
    @schedule_name = 'SCH_BackupLog_15min',
    @freq_type = 4,              -- diario
    @freq_interval = 1,          -- cada 1 día (OBLIGATORIO)
    @freq_subday_type = 4,       -- minutos
    @freq_subday_interval = 15,  -- cada 15 min
    @active_start_time = 000000; -- empieza a medianoche

EXEC sp_attach_schedule
    @job_name = 'JOB_BackupLog_ProyectoAdmin',
    @schedule_name = 'SCH_BackupLog_15min';

EXEC sp_add_jobserver
    @job_name = 'JOB_BackupLog_ProyectoAdmin';
GO

-- RESTAURACIONES

RESTORE DATABASE ProyectoAdmin
FROM DISK = 'C:\backups\ProyectoAdmin_FULL.bak'
WITH NORECOVERY, REPLACE;
GO

RESTORE DATABASE ProyectoAdmin
FROM DISK = 'C:\backups\ProyectoAdmin_DIFF.bak'
WITH NORECOVERY;
GO

RESTORE LOG ProyectoAdmin
FROM DISK = 'C:\backups\ProyectoAdmin_LOG.trn'
WITH RECOVERY;
GO

--8) Inserts
--1 INSERT para MEMBRESIAS
DECLARE @i INT = 0;
WHILE @i < 400
BEGIN
    INSERT INTO MEMBRESIAS (NombreMembresia, Precio, DuracionDias, Descripcion)
    VALUES (
        (SELECT TOP 1 v FROM (VALUES
            ('Basica Mensual'),('Premium Mensual'),('Anual Gold'),('Estudiante'),
            ('Familiar'),('VIP Anual'),('Flexi Semanal'),('Senior'),
            ('Corporativa'),('Deportista')
        ) AS t(v) ORDER BY NEWID()),
        ROUND((RAND()*1150)+25,2),
        (SELECT TOP 1 v FROM (VALUES (7),(30),(365)) AS t(v) ORDER BY NEWID()),
        CONCAT('Descripcion_', @i)
    );
    SET @i = @i + 1;
END
GO
--2 INSERT para SOCIOS
DECLARE @i INT = 1;
DECLARE @start DATE = '2023-01-01';
DECLARE @end DATE   = '2030-12-31';

WHILE @i <= 400
BEGIN
    INSERT INTO SOCIOS (Nombre, Apellido, FechaNacimiento, Telefono, Email, Direccion, FechaIngreso, Estado, IdMembresia)
    VALUES (
        (SELECT TOP 1 v FROM (VALUES
            ('Maria'),('Carlos'),('Ana'),('Pedro'),('Alberto'),('Luis'),('Elena'),('Pedro'),('Laura'),('Jorge'),
            ('Sofia'),('Miguel'),('Carmen'),('Raul'),('Patricia'),('Fernando'),('Diana'),
            ('Roberto'),('Gabriela'),('Hector'),('Isabel'),('Oscar'),('Daniel'),('Lucia'),('Pablo'),('Valeria'), ('Sophia'), ('Alejandro'), 
			('Valentina'),('Sakura'), ('Kim'), ('John'), ('Rosmery'), ('Estefania')
        ) AS t(v) ORDER BY NEWID()),
        (SELECT TOP 1 v FROM (VALUES
            ('Gonzalez'),('Rodriguez'),('Martinez'),('Lopez'),('Ramirez'),('Sanchez'),('Juarez'),
            ('Diaz'),('Torres'),('Flores'),('Vega'),('Ortega'),('Mendoza'),('Silva'),('Enriquez'),
            ('Morales'),('Hernandez'),('Navarro'),('Jimenez'),('Castro'),('Rios'), ('Canarios')
        ) AS t(v) ORDER BY NEWID()),
        DATEADD(DAY, ABS(CHECKSUM(NEWID())) % (DATEDIFF(DAY,@start,@end)+1), @start),
        CONCAT('22', RIGHT(CONCAT('0000', @i),4)),
        CONCAT(LOWER((SELECT TOP 1 v FROM (VALUES ('user'))t(v))), @i, '@mail.com'),
        CONCAT('Direccion_', @i),
        CONVERT(DATETIME, CONCAT(
            CONVERT(VARCHAR,DATEADD(DAY, ABS(CHECKSUM(NEWID())) % (DATEDIFF(DAY,@start,@end)+1), @start)),
            ' ',
            RIGHT(CONCAT('0',ABS(CHECKSUM(NEWID()))%20),2), ':',
            RIGHT(CONCAT('0',ABS(CHECKSUM(NEWID()))%60),2), ':00'
        )),
        (SELECT TOP 1 v FROM (VALUES ('ACTIVO'),('INACTIVO'))t(v) ORDER BY NEWID()),
        ABS(CHECKSUM(NEWID())) % 10 + 1
    );
    SET @i = @i + 1;
END
GO


--3 INSERT para ENTRENADORES
DECLARE @i INT = 1;
DECLARE @start DATE = '2023-01-01';
DECLARE @end DATE   = '2030-12-31';

WHILE @i <= 400
BEGIN
    INSERT INTO ENTRENADORES (Nombre, Apellido, Especialidad, Telefono, Email, FechaContratacion, Estado)
    VALUES (
        (SELECT TOP 1 v FROM (VALUES
            ('Roberto'),('Carmen'),('Fernando'),('Daniela'),('Ricardo'),('Alejandra'),('Pablo'), ('Candelario'),('Jose Enrique'), ('Kylian'),
            ('Lucia'),('Mario'),('Elena'),('Javier'),('Teresa'),('Diego'),('Sergio'),('Mariana'), ('Fabiola'), ('Patricia'), ('Tim')
        ) AS t(v) ORDER BY NEWID()),
        (SELECT TOP 1 v FROM (VALUES
            ('Jimenez'),('Vargas'),('Castro'),('Rios'),('Mendoza'),('Suarez'),('Romero'), ('Messi'), ('MacAllister'),
            ('Herrera'),('Santos'),('Cordero'),('Montes'),('Luna'),('Paredes'),('Suarez'), ('Gordon'), ('Wayne')
        ) AS t(v) ORDER BY NEWID()),
        (SELECT TOP 1 v FROM (VALUES
            ('Crossfit'),('Yoga'),('Pilates'),('Zumba'),('Boxeo'),('Musculacion'),
            ('Calistenia'),('Rehabilitacion'),('Powerlifting'),('Funcional')
        ) AS t(v) ORDER BY NEWID()),
        CONCAT('27', RIGHT(CONCAT('00000', @i),5)),
        CONCAT(LOWER((SELECT TOP 1 v FROM (VALUES ('trainer'))t(v))), @i, '@gym.com'),
        DATEADD(DAY, ABS(CHECKSUM(NEWID())) % (DATEDIFF(DAY,@start,@end)+1), @start),
        (SELECT TOP 1 v FROM (VALUES ('ACTIVO'),('INACTIVO'))t(v) ORDER BY NEWID())
    );
    SET @i = @i + 1;
END
GO


--4 INSERT para CLASES
DECLARE @i INT = 1;
WHILE @i <= 400
BEGIN
    INSERT INTO CLASES (NombreClase, Descripcion, DuracionMinutos, Capacidad, Nivel)
    VALUES (
        (SELECT TOP 1 v FROM (VALUES
            ('Yoga'),('Crossfit'),('Spinning'),('Pilates'),('Boxeo'),('Zumba'),
            ('HIIT'),('Danza'),('Calistenia'),('Funcional Senior')
        ) AS t(v) ORDER BY NEWID()),
        CONCAT('Descripcion_', @i),
        (SELECT TOP 1 v FROM (VALUES (30),(40),(45),(50),(55),(60),(75))t(v) ORDER BY NEWID()),
        ABS(CHECKSUM(NEWID())) % 26 + 5,
        (SELECT TOP 1 v FROM (VALUES ('PRINCIPIANTE'),('INTERMEDIO'),('AVANZADO'))t(v) ORDER BY NEWID())
    );
    SET @i = @i + 1;
END
GO

--5 INSERT para CLASEHORARIOS
DECLARE @i INT = 1;
DECLARE @start DATETIME = '2023-01-01 06:00:00';
DECLARE @end   DATETIME = '2030-12-31 20:00:00';

WHILE @i <= 100
BEGIN
    DECLARE @ini DATETIME = DATEADD(MINUTE, ABS(CHECKSUM(NEWID())) % (DATEDIFF(MINUTE,@start,@end)+1), @start);
    DECLARE @fin DATETIME = DATEADD(MINUTE, (ABS(CHECKSUM(NEWID())) % 51 + 30), @ini);

    INSERT INTO CLASEHORARIOS (IdClase, FechaHoraInicio, FechaHoraFin, IdEntrenador, Sala, CapacidadOverride, Estado)
    VALUES (
        ABS(CHECKSUM(NEWID())) % 100 + 1,
        @ini,
        @fin,
        ABS(CHECKSUM(NEWID())) % 100 + 1,
        (SELECT TOP 1 v FROM (VALUES
            ('Sala Principal'),('Sala Yoga'),('Area Crossfit'),('Sala Spinning'),
            ('Sala Senior'),('Area Pesas')
        ) AS t(v) ORDER BY NEWID()),
        NULL,
        (SELECT TOP 1 v FROM (VALUES ('PROGRAMADA'),('CANCELADA'),('FINALIZADA'))t(v) ORDER BY NEWID())
    );
    SET @i = @i + 1;
END
GO

--6 INSERT para RESERVAS
DECLARE @i INT = 1;
DECLARE @start DATETIME = '2023-01-01 06:00:00';
DECLARE @end   DATETIME = '2030-12-31 20:00:00';

WHILE @i <= 400
BEGIN
    DECLARE @resFecha DATETIME = DATEADD(MINUTE, ABS(CHECKSUM(NEWID())) % (DATEDIFF(MINUTE,@start,@end)+1), @start);

    INSERT INTO RESERVAS (IdSocio, IdClaseHorario, FechaReserva, EstadoReserva, FechaCancelacion, Observaciones)
    VALUES (
        @i,
        ABS(CHECKSUM(NEWID())) % 100 + 1,
        @resFecha,
        (SELECT TOP 1 v FROM (VALUES ('CONFIRMADA'),('CANCELADA'),('ASISTIO'),('NO ASISTIO'))t(v) ORDER BY NEWID()),
        NULL,
        CONCAT('Observacion_', @i)
    );
    SET @i = @i + 1;
END
GO

--7 INSERT para PAGOS
DECLARE @i INT = 1;
DECLARE @start DATETIME = '2023-01-01 06:00:00';
DECLARE @end   DATETIME = '2030-12-31 20:00:00';

WHILE @i <= 400
BEGIN
    INSERT INTO PAGOS (IdSocio, FechaPago, Monto, MetodoPago, ReferenciaPago, IdReserva, TipoPago)
    VALUES (
        @i,
        DATEADD(MINUTE, ABS(CHECKSUM(NEWID())) % (DATEDIFF(MINUTE,@start,@end)+1), @start),
        ROUND((RAND()*1190)+10,2),
        (SELECT TOP 1 v FROM (VALUES ('EFECTIVO'),('TARJETA'),('TRANSFERENCIA'))t(v) ORDER BY NEWID()),
        CONCAT('REF-', ABS(CHECKSUM(NEWID()))%900000+100000),
        NULL,
        (SELECT TOP 1 v FROM (VALUES ('MEMBRESIA'),('CLASE'))t(v) ORDER BY NEWID())
    );
    SET @i = @i + 1;
END
GO

--9) Creación del Dashboard
CREATE VIEW vw_DashboardPrincipal AS
SELECT 
    -- Dimensiones de Tiempo
    CAST(p.FechaPago AS DATE) as FechaPago,
    DATEPART(YEAR, p.FechaPago) as Año,
    DATEPART(MONTH, p.FechaPago) as Mes,
    DATENAME(MONTH, p.FechaPago) as NombreMes,
    -- Datos de Socios
    s.IdSocio,
    s.Nombre + ' ' + s.Apellido as NombreCompleto,
    s.Estado as EstadoSocio,
    s.FechaIngreso,
    DATEDIFF(MONTH, s.FechaIngreso, GETDATE()) as MesesComoSocio,
    -- Membresías
    m.NombreMembresia,
    m.Precio as PrecioMembresia,
    -- Pagos
    p.Monto,
    p.MetodoPago,
    p.TipoPago,
    -- Clases y Reservas
    c.NombreClase,
    c.Nivel as NivelClase,
    c.DuracionMinutos,
    ch.FechaHoraInicio,
    ch.FechaHoraFin,
    r.EstadoReserva,
    -- Entrenadores
    e.Nombre + ' ' + e.Apellido as NombreEntrenador,
    e.Especialidad
FROM PAGOS AS p
INNER JOIN SOCIOS AS s ON p.IdSocio = s.IdSocio
LEFT JOIN MEMBRESIAS AS m ON s.IdMembresia = m.IdMembresia
LEFT JOIN RESERVAS AS r ON p.IdReserva = r.IdReserva
LEFT JOIN CLASEHORARIOS AS ch ON r.IdClaseHorario = ch.IdClaseHorario
LEFT JOIN CLASES AS c ON ch.IdClase = c.IdClase
LEFT JOIN ENTRENADORES AS e ON ch.IdEntrenador = e.IdEntrenador
WHERE p.FechaPago >= DATEADD(MONTH, -12, GETDATE());

--10) Creación de los KPI
CREATE VIEW vw_KPIs_Financieros AS
SELECT 
    CAST(p.FechaPago AS DATE) AS Fecha,
    DATEPART(YEAR, p.FechaPago) AS Año,
    DATEPART(MONTH, p.FechaPago) AS Mes,
    DATEPART(QUARTER, p.FechaPago) AS Trimestre,
	-- Finanzas
    SUM(p.Monto) AS IngresosTotales,
    COUNT(DISTINCT p.IdSocio) AS SociosQuePagaron,
    COUNT(*) AS TotalTransacciones,
    AVG(p.Monto) AS TicketPromedio,
    -- Tipo de pago
    p.TipoPago,
    p.MetodoPago,
    -- Membresía
    m.NombreMembresia,
    COUNT(DISTINCT CASE WHEN p.TipoPago = 'MEMBRESIA' THEN s.IdSocio END) AS SociosMembresiaActiva
FROM PAGOS p
INNER JOIN SOCIOS s ON p.IdSocio = s.IdSocio
LEFT JOIN MEMBRESIAS m ON s.IdMembresia = m.IdMembresia
GROUP BY 
    CAST(p.FechaPago AS DATE),
    DATEPART(YEAR, p.FechaPago),
    DATEPART(MONTH, p.FechaPago),
    DATEPART(QUARTER, p.FechaPago),
    p.TipoPago,
    p.MetodoPago,
    m.NombreMembresia;

CREATE VIEW vw_KPIs_Operaciones AS
SELECT 
    CAST(ch.FechaHoraInicio AS DATE) AS FechaClase,
    DATEPART(MONTH, ch.FechaHoraInicio) AS Mes,
    DATEPART(HOUR, ch.FechaHoraInicio) AS HoraDelDia,

    CASE 
        WHEN DATEPART(HOUR, ch.FechaHoraInicio) BETWEEN 6 AND 11 THEN 'Mañana'
        WHEN DATEPART(HOUR, ch.FechaHoraInicio) BETWEEN 12 AND 17 THEN 'Tarde'
        ELSE 'Noche'
    END AS Turno,

    c.NombreClase,
    c.Nivel,
    c.DuracionMinutos,

    ISNULL(ch.CapacidadOverride, c.Capacidad) AS Capacidad,

    COUNT(r.IdReserva) AS ReservasTotales,
    SUM(CASE WHEN r.EstadoReserva = 'CONFIRMADA' THEN 1 ELSE 0 END) AS ReservasConfirmadas,
    SUM(CASE WHEN r.EstadoReserva = 'ASISTIO' THEN 1 ELSE 0 END) AS AsistenciasReales,

    CAST(
        SUM(CASE WHEN r.EstadoReserva = 'CONFIRMADA' THEN 1 ELSE 0 END) AS FLOAT
    ) / NULLIF(ISNULL(ch.CapacidadOverride, c.Capacidad), 0) AS TasaOcupacion,

    e.Nombre + ' ' + e.Apellido AS Entrenador,
    e.Especialidad

FROM CLASEHORARIOS ch
INNER JOIN CLASES c ON ch.IdClase = c.IdClase
LEFT JOIN ENTRENADORES e ON ch.IdEntrenador = e.IdEntrenador
LEFT JOIN RESERVAS r ON ch.IdClaseHorario = r.IdClaseHorario
WHERE ch.FechaHoraInicio >= DATEADD(MONTH, -6, GETDATE())
GROUP BY 
    CAST(ch.FechaHoraInicio AS DATE),
    DATEPART(MONTH, ch.FechaHoraInicio),
    DATEPART(HOUR, ch.FechaHoraInicio),
    c.NombreClase,
    c.Nivel,
    c.DuracionMinutos,
    ISNULL(ch.CapacidadOverride, c.Capacidad),
    e.Nombre,
    e.Apellido,
    e.Especialidad;

CREATE VIEW vw_KPIs_Socios AS
SELECT 
    s.IdSocio,
    s.Nombre + ' ' + s.Apellido AS NombreCompleto,
    s.Estado,
    s.FechaIngreso,
    s.FechaNacimiento,
    DATEDIFF(YEAR, s.FechaNacimiento, GETDATE()) AS Edad,
    s.Telefono,
    s.Email,

    -- Membresía actual
    m.NombreMembresia,
    m.Precio AS PrecioMembresia,
    m.DuracionDias,

    -- Historial de pagos (subconsulta para evitar duplicados)
    (SELECT COUNT(*) 
     FROM PAGOS p 
     WHERE p.IdSocio = s.IdSocio) AS TotalPagos,

    (SELECT SUM(p.Monto) 
     FROM PAGOS p 
     WHERE p.IdSocio = s.IdSocio) AS TotalInvertido,

    (SELECT MAX(p.FechaPago) 
     FROM PAGOS p 
     WHERE p.IdSocio = s.IdSocio) AS UltimoPago,

    -- Participación en clases
    (SELECT COUNT(*) 
     FROM RESERVAS r 
     WHERE r.IdSocio = s.IdSocio) AS TotalReservas,

    (SELECT COUNT(*) 
     FROM RESERVAS r 
     WHERE r.IdSocio = s.IdSocio AND r.EstadoReserva = 'ASISTIO') AS ClasesAsistidas,

    (SELECT COUNT(*) 
     FROM RESERVAS r 
     WHERE r.IdSocio = s.IdSocio AND r.EstadoReserva = 'CANCELADA') AS ClasesCanceladas,

    -- Frecuencia mensual estimada
    CASE 
        WHEN DATEDIFF(MONTH, s.FechaIngreso, GETDATE()) > 0 THEN
            (SELECT COUNT(*) FROM RESERVAS r WHERE r.IdSocio = s.IdSocio)
            * 1.0 / DATEDIFF(MONTH, s.FechaIngreso, GETDATE())
        ELSE
            (SELECT COUNT(*) FROM RESERVAS r WHERE r.IdSocio = s.IdSocio)
    END AS FrecuenciaMensual,

    -- Segmentación por edad
    CASE 
        WHEN DATEDIFF(YEAR, s.FechaNacimiento, GETDATE()) BETWEEN 18 AND 25 THEN '18-25'
        WHEN DATEDIFF(YEAR, s.FechaNacimiento, GETDATE()) BETWEEN 26 AND 35 THEN '26-35'
        WHEN DATEDIFF(YEAR, s.FechaNacimiento, GETDATE()) BETWEEN 36 AND 45 THEN '36-45'
        WHEN DATEDIFF(YEAR, s.FechaNacimiento, GETDATE()) > 45 THEN '45+'
        ELSE 'Menor'
    END AS RangoEdad

FROM SOCIOS s
LEFT JOIN MEMBRESIAS m ON s.IdMembresia = m.IdMembresia;

CREATE VIEW vw_KPIs_Entrenadores AS
SELECT 
    e.IdEntrenador,
    e.Nombre + ' ' + e.Apellido AS NombreCompleto,
    e.Especialidad,
    e.Estado AS EstadoEntrenador,
    e.FechaContratacion,
    DATEDIFF(MONTH, e.FechaContratacion, GETDATE()) AS MesesEnEmpresa,
    SUM(stats.Clases) AS TotalClasesImpartidas,
    SUM(stats.ClasesProgramadas) AS ClasesProgramadas,
    SUM(stats.ClasesCanceladas) AS ClasesCanceladas,
    SUM(stats.Reservas) AS TotalReservasSusClases,
    SUM(stats.Asistencias) AS AsistenciasSusClases,
    AVG(CAST(stats.Ocupacion AS FLOAT)) AS OcupacionPromedio,
    COUNT(DISTINCT stats.IdClase) AS TiposClasesDiferentes,
    STRING_AGG(stats.NombreClase, ', ') AS ClasesQueImparte
FROM ENTRENADORES e
LEFT JOIN (
    SELECT 
        ch.IdEntrenador,
        c.IdClase,
        c.NombreClase,
        1 AS Clases,
        CASE WHEN ch.Estado = 'PROGRAMADA' THEN 1 ELSE 0 END AS ClasesProgramadas,
        CASE WHEN ch.Estado = 'CANCELADA' THEN 1 ELSE 0 END AS ClasesCanceladas,
        COUNT(r.IdReserva) AS Reservas,
        SUM(CASE WHEN r.EstadoReserva = 'ASISTIO' THEN 1 ELSE 0 END) AS Asistencias,
        CAST(COUNT(r.IdReserva) AS FLOAT) / 
        NULLIF(ISNULL(ch.CapacidadOverride, c.Capacidad), 0) AS Ocupacion
    FROM CLASEHORARIOS ch
    INNER JOIN CLASES c ON ch.IdClase = c.IdClase
    LEFT JOIN RESERVAS r ON ch.IdClaseHorario = r.IdClaseHorario
    WHERE ch.FechaHoraInicio >= DATEADD(MONTH, -3, GETDATE())
    GROUP BY 
        ch.IdEntrenador,
        c.IdClase,
        c.NombreClase,
        ch.Estado,
        ISNULL(ch.CapacidadOverride, c.Capacidad)
) stats ON e.IdEntrenador = stats.IdEntrenador
GROUP BY 
    e.IdEntrenador,
    e.Nombre,
    e.Apellido,
    e.Especialidad,
    e.Estado,
    e.FechaContratacion;


--11) Conexión para Power BI
SELECT 
    (SELECT COUNT(*) FROM vw_DashboardPrincipal) as TotalRegistrosDashboard,
    (SELECT COUNT(DISTINCT IdSocio) FROM vw_KPIs_Socios WHERE Estado = 'ACTIVO') as SociosActivos,
    (SELECT SUM(IngresosTotales) FROM vw_KPIs_Financieros WHERE Mes = DATEPART(MONTH, GETDATE())) as IngresosMesActual,
    (SELECT AVG(TasaOcupacion) FROM vw_KPIs_Operaciones WHERE Mes = DATEPART(MONTH, GETDATE())) as OcupacionPromedioMes;

--Extra: creación de usuario específico para Power BI
CREATE USER powerbi_user WITH PASSWORD = 'PowerBI@2025';
GRANT SELECT ON vw_DashboardPrincipal TO powerbi_user;
GRANT SELECT ON vw_KPIs_Financieros TO powerbi_user;
GRANT SELECT ON vw_KPIs_Operaciones TO powerbi_user;
GRANT SELECT ON vw_KPIs_Socios TO powerbi_user;
GRANT SELECT ON vw_KPIs_Entrenadores TO powerbi_user;