USE retro;
GO

SELECT
    O.ad AS oyun_adi,
    G.ad AS gelistirici,
    O.cikis_tarihi
FROM OYUN AS O
INNER JOIN GELISTIRICI AS G
ON O.gelistirici_id = G.gelistirici_id
ORDER BY O.cikis_tarihi;


SELECT
    G.gelistirici_id,
    G.ad AS gelistirici,
    COUNT(O.oyun_id) AS oyun_sayisi
FROM GELISTIRICI AS G
LEFT JOIN OYUN AS O
ON G.gelistirici_id = O.gelistirici_id
GROUP BY G.gelistirici_id, G.ad
ORDER BY oyun_sayisi DESC;


SELECT
    G.ad AS gelistirici,
    COUNT(O.oyun_id) AS oyun_sayisi
FROM GELISTIRICI AS G
INNER JOIN OYUN AS O
ON G.gelistirici_id = O.gelistirici_id
GROUP BY G.gelistirici_id, G.ad
HAVING COUNT(O.oyun_id) > 1
ORDER BY oyun_sayisi DESC;


SELECT
    dosya_adi,
    dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu
FROM ROM
WHERE boyut > (
    SELECT AVG(boyut)
    FROM ROM
)
ORDER BY boyut DESC;


SELECT
    R.dosya_adi,
    O.ad AS oyun_adi,
    dbo.FN_BOYUT_FORMATLA(R.boyut) AS dosya_boyutu
FROM ROM AS R
INNER JOIN OYUN AS O
ON R.oyun_id = O.oyun_id
WHERE R.boyut = (
    SELECT MAX(boyut)
    FROM ROM
);


SELECT
    oyun_id,
    ad,
    cikis_tarihi
FROM OYUN
WHERE oyun_id IN (
    SELECT oyun_id
    FROM OYUN_KONSOL
    WHERE konsol_id IN (
        SELECT konsol_id
        FROM KONSOL
        WHERE ad = N'PlayStation 2'
    )
);


SELECT
    O.oyun_id,
    O.ad
FROM OYUN AS O
WHERE NOT EXISTS (
    SELECT 1
    FROM ROM AS R
    WHERE R.oyun_id = O.oyun_id
);


SELECT
    O.oyuncu_id,
    O.nickname
FROM OYUNCU AS O
WHERE EXISTS (
    SELECT 1
    FROM KAYIT_DOSYASI AS K
    WHERE K.oyuncu_id = O.oyuncu_id
);


SELECT
    oyuncu_id,
    nickname,
    dbo.FN_OYUNCU_OYUN_SAYISI(oyuncu_id)
        AS oyun_sayisi
FROM OYUNCU
ORDER BY oyun_sayisi DESC;


SELECT
    K.ad AS konsol_adi,
    COUNT(R.rom_id) AS rom_sayisi,
    dbo.FN_BOYUT_FORMATLA(
        ISNULL(SUM(R.boyut), 0)
    ) AS toplam_boyut
FROM KONSOL AS K
LEFT JOIN ROM AS R
ON K.konsol_id = R.konsol_id
GROUP BY K.konsol_id, K.ad
ORDER BY ISNULL(SUM(R.boyut), 0) DESC;


SELECT
    K.ad AS koleksiyon_adi,
    O.nickname AS koleksiyon_sahibi,
    COUNT(KO.oyun_id) AS oyun_sayisi
FROM KOLEKSIYON AS K
INNER JOIN OYUNCU AS O
ON K.oyuncu_id = O.oyuncu_id
LEFT JOIN KOLEKSIYON_OYUN AS KO
ON K.koleksiyon_id = KO.koleksiyon_id
GROUP BY
    K.koleksiyon_id,
    K.ad,
    O.nickname
ORDER BY oyun_sayisi DESC;


SELECT
    O.ad AS oyun_adi,
    COUNT(OK.konsol_id) AS konsol_sayisi
FROM OYUN AS O
INNER JOIN OYUN_KONSOL AS OK
ON O.oyun_id = OK.oyun_id
GROUP BY O.oyun_id, O.ad
HAVING COUNT(OK.konsol_id) > 1
ORDER BY konsol_sayisi DESC;


SELECT
    O.nickname,
    G.ad AS oyun_adi
FROM OYUNCU AS O
CROSS JOIN OYUN AS G
WHERE NOT EXISTS (
    SELECT 1
    FROM OYUNCU_OYUN AS OO
    WHERE OO.oyuncu_id = O.oyuncu_id
    AND OO.oyun_id = G.oyun_id
)
ORDER BY O.nickname, G.ad;


SELECT
    dosya_adi,
    dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu,
    CASE
        WHEN boyut < 1000000000
            THEN N'Küçük'
        WHEN boyut < 10000000000
            THEN N'Orta'
        ELSE N'Büyük'
    END AS boyut_kategorisi
FROM ROM
ORDER BY boyut DESC;


WITH OYUNCU_ISTATISTIK AS (
    SELECT
        O.oyuncu_id,
        O.nickname,
        COUNT(OO.oyun_id) AS oyun_sayisi
    FROM OYUNCU AS O
    LEFT JOIN OYUNCU_OYUN AS OO
    ON O.oyuncu_id = OO.oyuncu_id
    GROUP BY O.oyuncu_id, O.nickname
)
SELECT
    nickname,
    oyun_sayisi,
    DENSE_RANK() OVER (
        ORDER BY oyun_sayisi DESC
    ) AS siralama
FROM OYUNCU_ISTATISTIK
ORDER BY siralama, nickname;
GO