USE retro;
GO

SET NOCOUNT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO OYUN
        (ad, cikis_tarihi, gelistirici_id)
    VALUES
        (N'Test Oyunu', '2020-01-01', -1);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 1: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 547
        PRINT N'TEST 1: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE ROM
    SET boyut = -100
    WHERE rom_id = 1;

    ROLLBACK TRANSACTION;

    PRINT N'TEST 2: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 547
        PRINT N'TEST 2: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO OYUNCU
        (nickname, e_posta, pass_hash)
    VALUES
        (N'TestPlayer', N'retro@example.com', 'TEST');

    ROLLBACK TRANSACTION;

    PRINT N'TEST 3: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() IN (2601, 2627)
        PRINT N'TEST 3: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO OYUNCU_OYUN
        (oyuncu_id, oyun_id)
    VALUES
        (1, 1);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 4: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() IN (2601, 2627)
        PRINT N'TEST 4: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO ROM
        (dosya_adi, boyut, format, bolge,
         hash, oyun_id, konsol_id)
    VALUES
        (N'test.iso', 1000000, 'ISO', 'USA',
         REPLICATE('0', 64), 1, 5);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 5: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50101
        PRINT N'TEST 5: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO EMULATOR_ROM
        (emu_id, rom_id)
    VALUES
        (4, 1);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 6: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50104
        PRINT N'TEST 6: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO KAYIT_DOSYASI
        (dosya_adi, dosya_yolu, boyut,
         rom_id, konsol_id, oyuncu_id)
    VALUES
        (N'test.sav', N'saves/test.sav',
         1024, 1, 5, 1);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 7: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50102
        PRINT N'TEST 7: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO KOLEKSIYON_OYUN
        (koleksiyon_id, oyun_id)
    VALUES
        (1, 6);

    ROLLBACK TRANSACTION;

    PRINT N'TEST 8: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50106
        PRINT N'TEST 8: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;


BEGIN TRY
    BEGIN TRANSACTION;

    DELETE FROM OYUN_KONSOL
    WHERE oyun_id = 1
    AND konsol_id = 2;

    ROLLBACK TRANSACTION;

    PRINT N'TEST 9: BASARISIZ';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() = 50109
        PRINT N'TEST 9: BASARILI';
    ELSE
        PRINT ERROR_MESSAGE();
END CATCH;
GO


DECLARE @onceki_sayi INT;
DECLARE @sonraki_sayi INT;

SELECT @onceki_sayi = COUNT(*)
FROM OYUN;

BEGIN TRY
    EXEC dbo.SP_OYUN_TAM_EKLE
        @ad = N'Transaction Test Oyunu',
        @cikis_tarihi = '2020-01-01',
        @aciklama = N'Test',
        @gelistirici_id = 1,
        @tur_id = -1,
        @konsol_id = 2;

    PRINT N'TEST 10: BASARISIZ';
END TRY
BEGIN CATCH
    SELECT @sonraki_sayi = COUNT(*)
    FROM OYUN;

    IF ERROR_NUMBER() = 547
        AND @onceki_sayi = @sonraki_sayi
        AND @@TRANCOUNT = 0
        AND NOT EXISTS (
            SELECT 1
            FROM OYUN
            WHERE ad = N'Transaction Test Oyunu'
        )
        PRINT N'TEST 10: BASARILI';
    ELSE
        PRINT N'TEST 10: BASARISIZ';
END CATCH;
GO


BEGIN TRY
    BEGIN TRANSACTION;

    EXEC dbo.SP_OYUN_TAM_EKLE
        @ad = N'Basarili Transaction Testi',
        @cikis_tarihi = '2020-01-01',
        @aciklama = N'Test',
        @gelistirici_id = 1,
        @tur_id = 1,
        @konsol_id = 2;

    IF EXISTS (
        SELECT 1
        FROM OYUN AS O
        INNER JOIN OYUN_TUR AS OT
        ON O.oyun_id = OT.oyun_id
        INNER JOIN OYUN_KONSOL AS OK
        ON O.oyun_id = OK.oyun_id
        WHERE O.ad = N'Basarili Transaction Testi'
        AND OT.tur_id = 1
        AND OK.konsol_id = 2
    )
        PRINT N'TEST 11: BASARILI';
    ELSE
        PRINT N'TEST 11: BASARISIZ';

    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT N'TEST 11: BASARISIZ';
    PRINT ERROR_MESSAGE();
END CATCH;
GO

SELECT @@TRANCOUNT AS AcikTransactionSayisi;