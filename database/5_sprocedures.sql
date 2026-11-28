USE retro;
GO

CREATE PROCEDURE SP_OYUNCU_EKLE
    @nickname NVARCHAR(100),
    @e_posta NVARCHAR(100),
    @pass_hash VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO OYUNCU (nickname, e_posta, pass_hash)
    VALUES (@nickname, @e_posta, @pass_hash);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS oyuncu_id;
END;
GO

CREATE PROCEDURE SP_OYUN_EKLE
    @ad NVARCHAR(100),
    @cikis_tarihi DATE,
    @aciklama NVARCHAR(500),
    @gelistirici_id INT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO OYUN
        (ad, cikis_tarihi, aciklama, gelistirici_id)
    VALUES
        (@ad, @cikis_tarihi, @aciklama, @gelistirici_id);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS oyun_id;
END;
GO

CREATE PROCEDURE SP_OYUN_GUNCELLE
    @oyun_id INT,
    @ad NVARCHAR(100),
    @cikis_tarihi DATE,
    @aciklama NVARCHAR(500),
    @gelistirici_id INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE OYUN
    SET
        ad = @ad,
        cikis_tarihi = @cikis_tarihi,
        aciklama = @aciklama,
        gelistirici_id = @gelistirici_id
    WHERE oyun_id = @oyun_id;

    IF @@ROWCOUNT = 0
        THROW 50001, N'Oyun bulunamadı.', 1;
END;
GO

CREATE PROCEDURE SP_OYUN_SIL
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM OYUN
    WHERE oyun_id = @oyun_id;

    IF @@ROWCOUNT = 0
        THROW 50002, N'Oyun bulunamadı.', 1;
END;
GO

CREATE PROCEDURE SP_OYUNCU_OYUN_EKLE
    @oyuncu_id INT,
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM OYUNCU_OYUN
        WHERE oyuncu_id = @oyuncu_id
        AND oyun_id = @oyun_id
    )
        THROW 50003, N'Oyuncu zaten bu oyuna sahip.', 1;

    INSERT INTO OYUNCU_OYUN (oyuncu_id, oyun_id)
    VALUES (@oyuncu_id, @oyun_id);
END;
GO

CREATE PROCEDURE SP_OYUNCU_OYUN_SIL
    @oyuncu_id INT,
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM OYUNCU_OYUN
    WHERE oyuncu_id = @oyuncu_id
    AND oyun_id = @oyun_id;

    IF @@ROWCOUNT = 0
        THROW 50004, N'Oyun oyuncunun kütüphanesinde bulunamadı.', 1;
END;
GO

CREATE PROCEDURE SP_KOLEKSIYON_EKLE
    @ad NVARCHAR(100),
    @oyuncu_id INT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO KOLEKSIYON (ad, oyuncu_id)
    VALUES (@ad, @oyuncu_id);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS koleksiyon_id;
END;
GO

CREATE PROCEDURE SP_KOLEKSIYON_OYUN_EKLE
    @koleksiyon_id INT,
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM KOLEKSIYON_OYUN
        WHERE koleksiyon_id = @koleksiyon_id
        AND oyun_id = @oyun_id
    )
        THROW 50005, N'Oyun zaten koleksiyonda bulunuyor.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM KOLEKSIYON
        INNER JOIN OYUNCU_OYUN
        ON KOLEKSIYON.oyuncu_id = OYUNCU_OYUN.oyuncu_id
        WHERE KOLEKSIYON.koleksiyon_id = @koleksiyon_id
        AND OYUNCU_OYUN.oyun_id = @oyun_id
    )
        THROW 50006, N'Koleksiyon bulunamadı veya sahibi bu oyuna sahip değil.', 1;

    INSERT INTO KOLEKSIYON_OYUN (koleksiyon_id, oyun_id)
    VALUES (@koleksiyon_id, @oyun_id);
END;
GO

CREATE PROCEDURE SP_KOLEKSIYON_OYUN_SIL
    @koleksiyon_id INT,
    @oyun_id INT
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM KOLEKSIYON_OYUN
    WHERE koleksiyon_id = @koleksiyon_id
    AND oyun_id = @oyun_id;

    IF @@ROWCOUNT = 0
        THROW 50007, N'Oyun koleksiyonda bulunamadı.', 1;
END;
GO

CREATE PROCEDURE SP_ROM_EKLE
    @dosya_adi NVARCHAR(100),
    @boyut BIGINT,
    @format VARCHAR(10),
    @bolge VARCHAR(20),
    @hash CHAR(64),
    @oyun_id INT,
    @konsol_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM OYUN_KONSOL
        WHERE oyun_id = @oyun_id
        AND konsol_id = @konsol_id
    )
        THROW 50008, N'Oyun belirtilen konsolu desteklemiyor.', 1;

    INSERT INTO ROM
        (dosya_adi, boyut, format, bolge, hash,
         oyun_id, konsol_id)
    VALUES
        (@dosya_adi, @boyut, @format, @bolge, @hash,
         @oyun_id, @konsol_id);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS rom_id;
END;
GO

CREATE PROCEDURE SP_KAYIT_EKLE
    @dosya_adi NVARCHAR(100),
    @dosya_yolu NVARCHAR(500),
    @boyut BIGINT,
    @rom_id INT,
    @konsol_id INT,
    @oyuncu_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (
        SELECT 1 FROM ROM
        WHERE rom_id = @rom_id
        AND konsol_id = @konsol_id
    )
        THROW 50009, N'ROM ve kayıt dosyası konsolu uyumsuz.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM ROM
        INNER JOIN OYUNCU_OYUN
        ON ROM.oyun_id = OYUNCU_OYUN.oyun_id
        WHERE ROM.rom_id = @rom_id
        AND OYUNCU_OYUN.oyuncu_id = @oyuncu_id
    )
        THROW 50010, N'Oyuncu bu oyuna sahip değil.', 1;

    INSERT INTO KAYIT_DOSYASI
        (dosya_adi, dosya_yolu, boyut,
         rom_id, konsol_id, oyuncu_id)
    VALUES
        (@dosya_adi, @dosya_yolu, @boyut,
         @rom_id, @konsol_id, @oyuncu_id);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS kayit_id;
END;
GO