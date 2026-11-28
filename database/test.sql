SELECT @@VERSION;
USE retro;
GO

SELECT DB_NAME() AS AktifVeritabani;

SELECT name FROM sys.tables;

SELECT name FROM sys.views;

SELECT name, type_desc
FROM sys.objects
WHERE type IN ('FN', 'IF', 'TF')
AND is_ms_shipped = 0;

SELECT * FROM dbo.FN_OYUNCU_OYUNLARI(1);

SELECT name, type_desc
FROM sys.procedures
WHERE is_ms_shipped = 0
AND name LIKE 'SP[_]%';

SELECT
    name AS trigger_adi,
    OBJECT_NAME(parent_id) AS tablo_adi,
    is_disabled AS devre_disi
FROM sys.triggers
WHERE is_ms_shipped = 0
AND parent_class = 1;

SELECT name, type_desc
FROM sys.procedures
WHERE is_ms_shipped = 0
AND name LIKE 'SP[_]%';

SELECT 'Tablo' AS Nesne, COUNT(*) AS Adet
FROM sys.tables
WHERE is_ms_shipped = 0
AND name <> 'sysdiagrams'

UNION ALL

SELECT 'Foreign Key', COUNT(*)
FROM sys.foreign_keys

UNION ALL

SELECT 'View', COUNT(*)
FROM sys.views
WHERE is_ms_shipped = 0

UNION ALL

SELECT 'Function', COUNT(*)
FROM sys.objects
WHERE type IN ('FN', 'IF', 'TF')
AND is_ms_shipped = 0

UNION ALL

SELECT 'Stored Procedure', COUNT(*)
FROM sys.procedures
WHERE is_ms_shipped = 0
AND name LIKE 'SP[_]%'

UNION ALL

SELECT 'Trigger', COUNT(*)
FROM sys.triggers
WHERE is_ms_shipped = 0
AND parent_class = 1
AND is_disabled = 0;

SELECT name
FROM sys.procedures
WHERE is_ms_shipped = 0
AND name LIKE 'SP[_]%'
ORDER BY name;

SELECT * FROM VW_OYUN_GELISTIRICI;
SELECT * FROM VW_OYUN_DETAY;
SELECT * FROM VW_OYUNCU_KUTUPHANE;
SELECT * FROM VW_ROM_EMULATOR;
SELECT * FROM VW_KOLEKSIYON_DETAY;
SELECT * FROM VW_OYUNCU_KAYIT;

SELECT
    ad AS oyun_adi
FROM OYUN;

SELECT
    dosya_adi,
    boyut,
    dbo.FN_BOYUT_FORMATLA(boyut) AS formatli_boyut
FROM ROM;

SELECT
    nickname,
    dbo.FN_OYUNCU_OYUN_SAYISI(oyuncu_id) AS oyun_sayisi,
    dbo.FN_BOYUT_FORMATLA(
        dbo.FN_OYUNCU_KAYIT_BOYUTU(oyuncu_id)
    ) AS toplam_kayit_boyutu
FROM OYUNCU;