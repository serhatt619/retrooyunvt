USE retro;
GO

CREATE TRIGGER TR_ROM_UYUMLULUK
ON ROM
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        WHERE NOT EXISTS (
            SELECT 1
            FROM OYUN_KONSOL AS OK
            WHERE OK.oyun_id = I.oyun_id
            AND OK.konsol_id = I.konsol_id
        )
    )
    BEGIN
        THROW 50101, N'Oyun belirtilen konsolu desteklemiyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_KAYIT_UYUMLULUK
ON KAYIT_DOSYASI
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN ROM AS R
        ON I.rom_id = R.rom_id
        WHERE I.konsol_id <> R.konsol_id
    )
    BEGIN
        THROW 50102, N'Kayıt dosyası ve ROM konsolu uyumsuz.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN ROM AS R
        ON I.rom_id = R.rom_id
        WHERE NOT EXISTS (
            SELECT 1
            FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = I.oyuncu_id
            AND OO.oyun_id = R.oyun_id
        )
    )
    BEGIN
        THROW 50103, N'Oyuncu ilgili oyuna sahip değil.', 1;
    END;
END;
GO

CREATE TRIGGER TR_EMULATOR_ROM_UYUMLULUK
ON EMULATOR_ROM
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN ROM AS R
        ON I.rom_id = R.rom_id
        WHERE NOT EXISTS (
            SELECT 1
            FROM EMULATOR_KONSOL AS EK
            WHERE EK.emu_id = I.emu_id
            AND EK.konsol_id = R.konsol_id
        )
    )
    BEGIN
        THROW 50104, N'Emülatör bu ROM için uyumlu değil.', 1;
    END;
END;
GO

CREATE TRIGGER TR_KOLEKSIYON_OYUN_SAHIPLIK
ON KOLEKSIYON_OYUN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN KOLEKSIYON AS K
        ON I.koleksiyon_id = K.koleksiyon_id
        WHERE NOT EXISTS (
            SELECT 1
            FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = K.oyuncu_id
            AND OO.oyun_id = I.oyun_id
        )
    )
    BEGIN
        THROW 50106, N'Koleksiyon sahibi bu oyuna sahip değil.', 1;
    END;
END;
GO

CREATE TRIGGER TR_OYUNCU_OYUN_SILME
ON OYUNCU_OYUN
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted AS D
        INNER JOIN KOLEKSIYON AS K
        ON D.oyuncu_id = K.oyuncu_id
        INNER JOIN KOLEKSIYON_OYUN AS KO
        ON K.koleksiyon_id = KO.koleksiyon_id
        AND D.oyun_id = KO.oyun_id
        WHERE NOT EXISTS (
            SELECT 1 FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = D.oyuncu_id
            AND OO.oyun_id = D.oyun_id
        )
    )
    BEGIN
        THROW 50107, N'Oyun oyuncunun koleksiyonunda bulunuyor.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM deleted AS D
        INNER JOIN KAYIT_DOSYASI AS K
        ON D.oyuncu_id = K.oyuncu_id
        INNER JOIN ROM AS R
        ON K.rom_id = R.rom_id
        AND D.oyun_id = R.oyun_id
        WHERE NOT EXISTS (
            SELECT 1 FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = D.oyuncu_id
            AND OO.oyun_id = D.oyun_id
        )
    )
    BEGIN
        THROW 50108, N'Oyuna ait kayıt dosyaları bulunuyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_OYUN_KONSOL_KORUMA
ON OYUN_KONSOL
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted AS D
        INNER JOIN ROM AS R
        ON D.oyun_id = R.oyun_id
        AND D.konsol_id = R.konsol_id
        WHERE NOT EXISTS (
            SELECT 1 FROM OYUN_KONSOL AS OK
            WHERE OK.oyun_id = D.oyun_id
            AND OK.konsol_id = D.konsol_id
        )
    )
    BEGIN
        THROW 50109, N'Bu oyun-konsol ilişkisine ait ROM bulunuyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_EMULATOR_KONSOL_KORUMA
ON EMULATOR_KONSOL
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted AS D
        INNER JOIN EMULATOR_ROM AS ER
        ON D.emu_id = ER.emu_id
        INNER JOIN ROM AS R
        ON ER.rom_id = R.rom_id
        AND D.konsol_id = R.konsol_id
        WHERE NOT EXISTS (
            SELECT 1 FROM EMULATOR_KONSOL AS EK
            WHERE EK.emu_id = D.emu_id
            AND EK.konsol_id = D.konsol_id
        )
    )
    BEGIN
        THROW 50110, N'Bu emülatör-konsol ilişkisi kullanılıyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_EMULATOR_ROM_KORUMA
ON EMULATOR_ROM
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted AS D
        INNER JOIN EMULATOR_KAYIT AS EK
        ON D.emu_id = EK.emu_id
        INNER JOIN KAYIT_DOSYASI AS K
        ON EK.kayit_id = K.kayit_id
        AND D.rom_id = K.rom_id
        WHERE NOT EXISTS (
            SELECT 1 FROM EMULATOR_ROM AS ER
            WHERE ER.emu_id = D.emu_id
            AND ER.rom_id = D.rom_id
        )
    )
    BEGIN
        THROW 50111, N'Bu emülatör-ROM ilişkisi kullanılıyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_ROM_GUNCELLEME_KORUMA
ON ROM
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN KAYIT_DOSYASI AS K
        ON I.rom_id = K.rom_id
        WHERE I.konsol_id <> K.konsol_id
        OR NOT EXISTS (
            SELECT 1 FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = K.oyuncu_id
            AND OO.oyun_id = I.oyun_id
        )
    )
    BEGIN
        THROW 50112, N'ROM güncellemesi kayıt bütünlüğünü bozuyor.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN EMULATOR_ROM AS ER
        ON I.rom_id = ER.rom_id
        WHERE NOT EXISTS (
            SELECT 1 FROM EMULATOR_KONSOL AS EK
            WHERE EK.emu_id = ER.emu_id
            AND EK.konsol_id = I.konsol_id
        )
    )
    BEGIN
        THROW 50113, N'ROM güncellemesi emülatör uyumluluğunu bozuyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_KOLEKSIYON_SAHIP_KORUMA
ON KOLEKSIYON
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN KOLEKSIYON_OYUN AS KO
        ON I.koleksiyon_id = KO.koleksiyon_id
        WHERE NOT EXISTS (
            SELECT 1 FROM OYUNCU_OYUN AS OO
            WHERE OO.oyuncu_id = I.oyuncu_id
            AND OO.oyun_id = KO.oyun_id
        )
    )
    BEGIN
        THROW 50114, N'Yeni koleksiyon sahibi tüm oyunlara sahip değil.', 1;
    END;
END;
GO

CREATE TRIGGER TR_KAYIT_GUNCELLEME_KORUMA
ON KAYIT_DOSYASI
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN EMULATOR_KAYIT AS EK
        ON I.kayit_id = EK.kayit_id
        WHERE NOT EXISTS (
            SELECT 1 FROM EMULATOR_ROM AS ER
            WHERE ER.emu_id = EK.emu_id
            AND ER.rom_id = I.rom_id
        )
        OR NOT EXISTS (
            SELECT 1 FROM EMULATOR_KONSOL AS EKS
            WHERE EKS.emu_id = EK.emu_id
            AND EKS.konsol_id = I.konsol_id
        )
    )
    BEGIN
        THROW 50115, N'Kayıt güncellemesi emülatör uyumluluğunu bozuyor.', 1;
    END;
END;
GO

CREATE TRIGGER TR_EMULATOR_KAYIT_UYUMLULUK
ON EMULATOR_KAYIT
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS I
        INNER JOIN KAYIT_DOSYASI AS K
        ON I.kayit_id = K.kayit_id
        WHERE NOT EXISTS (
            SELECT 1
            FROM EMULATOR_KONSOL AS EK
            WHERE EK.emu_id = I.emu_id
            AND EK.konsol_id = K.konsol_id
        )
        OR NOT EXISTS (
            SELECT 1
            FROM EMULATOR_ROM AS ER
            WHERE ER.emu_id = I.emu_id
            AND ER.rom_id = K.rom_id
        )
    )
    BEGIN
        THROW 50105, N'Emülatör kayıt dosyasıyla uyumlu değil.', 1;
    END;
END;
GO