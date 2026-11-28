USE retro;
GO

CREATE FUNCTION FN_BOYUT_FORMATLA(@boyut BIGINT)
RETURNS VARCHAR(50)
AS
BEGIN
    DECLARE @sonuc VARCHAR(50);

    IF @boyut >= 1000000000
        SET @sonuc = CONCAT(
            CAST(@boyut / 1000000000.0 AS DECIMAL(20,2)),
            ' GB'
        );
    ELSE
        SET @sonuc = CONCAT(
            CAST(@boyut / 1000000.0 AS DECIMAL(20,2)),
            ' MB'
        );

    RETURN @sonuc;
END;
GO

CREATE FUNCTION FN_OYUNCU_OYUN_SAYISI(@oyuncu_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @sayi INT;

    SELECT @sayi = COUNT(*)
    FROM OYUNCU_OYUN
    WHERE oyuncu_id = @oyuncu_id;

    RETURN @sayi;
END;
GO

CREATE FUNCTION FN_KOLEKSIYON_OYUN_SAYISI(@koleksiyon_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @sayi INT;

    SELECT @sayi = COUNT(*)
    FROM KOLEKSIYON_OYUN
    WHERE koleksiyon_id = @koleksiyon_id;

    RETURN @sayi;
END;
GO

CREATE FUNCTION FN_KONSOL_OYUN_SAYISI(@konsol_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @sayi INT;

    SELECT @sayi = COUNT(*)
    FROM OYUN_KONSOL
    WHERE konsol_id = @konsol_id;

    RETURN @sayi;
END;
GO

CREATE FUNCTION FN_OYUNCU_KAYIT_BOYUTU(@oyuncu_id INT)
RETURNS BIGINT
AS
BEGIN
    DECLARE @boyut BIGINT;

    SELECT @boyut = ISNULL(SUM(boyut), 0)
    FROM KAYIT_DOSYASI
    WHERE oyuncu_id = @oyuncu_id;

    RETURN @boyut;
END;
GO

CREATE FUNCTION FN_OYUNCU_OYUNLARI(@oyuncu_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT *
    FROM VW_OYUNCU_KUTUPHANE
    WHERE oyuncu_id = @oyuncu_id
);
GO