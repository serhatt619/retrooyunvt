USE retro;
GO

CREATE OR ALTER PROCEDURE SP_OYUN_TAM_EKLE
    @ad NVARCHAR(100),
    @cikis_tarihi DATE,
    @aciklama NVARCHAR(500),
    @gelistirici_id INT,
    @tur_id INT,
    @konsol_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @oyun_id INT;

        INSERT INTO OYUN
            (ad, cikis_tarihi, aciklama, gelistirici_id)
        VALUES
            (@ad, @cikis_tarihi, @aciklama, @gelistirici_id);

        SET @oyun_id = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO OYUN_TUR (oyun_id, tur_id)
        VALUES (@oyun_id, @tur_id);

        INSERT INTO OYUN_KONSOL (oyun_id, konsol_id)
        VALUES (@oyun_id, @konsol_id);

        COMMIT TRANSACTION;

        SELECT @oyun_id AS oyun_id;
    END TRY

    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE SP_ROM_EMULATOR_EKLE
    @dosya_adi NVARCHAR(100),
    @boyut BIGINT,
    @format VARCHAR(10),
    @bolge VARCHAR(20),
    @hash CHAR(64),
    @oyun_id INT,
    @konsol_id INT,
    @emu_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @rom_id INT;

        INSERT INTO ROM
            (dosya_adi, boyut, format, bolge,
             hash, oyun_id, konsol_id)
        VALUES
            (@dosya_adi, @boyut, @format, @bolge,
             @hash, @oyun_id, @konsol_id);

        SET @rom_id = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO EMULATOR_ROM (emu_id, rom_id)
        VALUES (@emu_id, @rom_id);

        COMMIT TRANSACTION;

        SELECT @rom_id AS rom_id;
    END TRY

    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE SP_KOLEKSIYON_TAM_EKLE
    @ad NVARCHAR(100),
    @oyuncu_id INT,
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @koleksiyon_id INT;

        INSERT INTO KOLEKSIYON (ad, oyuncu_id)
        VALUES (@ad, @oyuncu_id);

        SET @koleksiyon_id =
            CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO KOLEKSIYON_OYUN
            (koleksiyon_id, oyun_id)
        VALUES
            (@koleksiyon_id, @oyun_id);

        COMMIT TRANSACTION;

        SELECT @koleksiyon_id AS koleksiyon_id;
    END TRY

    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE SP_KAYIT_EMULATOR_EKLE
    @dosya_adi NVARCHAR(100),
    @dosya_yolu NVARCHAR(500),
    @boyut BIGINT,
    @rom_id INT,
    @konsol_id INT,
    @oyuncu_id INT,
    @emu_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @kayit_id INT;

        INSERT INTO KAYIT_DOSYASI
            (dosya_adi, dosya_yolu, boyut,
             rom_id, konsol_id, oyuncu_id)
        VALUES
            (@dosya_adi, @dosya_yolu, @boyut,
             @rom_id, @konsol_id, @oyuncu_id);

        SET @kayit_id = CAST(SCOPE_IDENTITY() AS INT);

        INSERT INTO EMULATOR_KAYIT (emu_id, kayit_id)
        VALUES (@emu_id, @kayit_id);

        COMMIT TRANSACTION;

        SELECT @kayit_id AS kayit_id;
    END TRY

    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO