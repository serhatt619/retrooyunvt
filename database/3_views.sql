USE retro;
GO

CREATE VIEW VW_OYUN_GELISTIRICI AS
SELECT
    OYUN.oyun_id,
    OYUN.ad AS oyun_adi,
    OYUN.cikis_tarihi,
    GELISTIRICI.ad AS gelistirici_adi,
    GELISTIRICI.ulke
FROM OYUN
INNER JOIN GELISTIRICI
ON OYUN.gelistirici_id = GELISTIRICI.gelistirici_id;
GO

CREATE VIEW VW_OYUN_DETAY AS
SELECT
    OYUN.oyun_id,
    OYUN.ad AS oyun_adi,
    OYUN.cikis_tarihi,
    OYUN.aciklama,
    GELISTIRICI.ad AS gelistirici_adi,
    TUR.ad AS tur_adi,
    KONSOL.ad AS konsol_adi
FROM OYUN
INNER JOIN GELISTIRICI
ON OYUN.gelistirici_id = GELISTIRICI.gelistirici_id
INNER JOIN OYUN_TUR
ON OYUN.oyun_id = OYUN_TUR.oyun_id
INNER JOIN TUR
ON OYUN_TUR.tur_id = TUR.tur_id
INNER JOIN OYUN_KONSOL
ON OYUN.oyun_id = OYUN_KONSOL.oyun_id
INNER JOIN KONSOL
ON OYUN_KONSOL.konsol_id = KONSOL.konsol_id;
GO

CREATE VIEW VW_OYUNCU_KUTUPHANE AS
SELECT
    OYUNCU.oyuncu_id,
    OYUNCU.nickname,
    OYUN.oyun_id,
    OYUN.ad AS oyun_adi,
    OYUN.cikis_tarihi,
    GELISTIRICI.ad AS gelistirici_adi
FROM OYUNCU
INNER JOIN OYUNCU_OYUN
ON OYUNCU.oyuncu_id = OYUNCU_OYUN.oyuncu_id
INNER JOIN OYUN
ON OYUNCU_OYUN.oyun_id = OYUN.oyun_id
INNER JOIN GELISTIRICI
ON OYUN.gelistirici_id = GELISTIRICI.gelistirici_id;
GO

CREATE VIEW VW_ROM_EMULATOR AS
SELECT
    ROM.rom_id,
    ROM.dosya_adi,
    ROM.boyut,
    ROM.format,
    ROM.bolge,
    OYUN.ad AS oyun_adi,
    KONSOL.ad AS konsol_adi,
    EMULATOR.emu_id,
    EMULATOR.ad AS emulator_adi,
    EMULATOR.surum,
    EMULATOR.os
FROM ROM
INNER JOIN OYUN
ON ROM.oyun_id = OYUN.oyun_id
INNER JOIN KONSOL
ON ROM.konsol_id = KONSOL.konsol_id
INNER JOIN EMULATOR_ROM
ON ROM.rom_id = EMULATOR_ROM.rom_id
INNER JOIN EMULATOR
ON EMULATOR_ROM.emu_id = EMULATOR.emu_id
INNER JOIN EMULATOR_KONSOL
ON EMULATOR.emu_id = EMULATOR_KONSOL.emu_id
AND ROM.konsol_id = EMULATOR_KONSOL.konsol_id;
GO

CREATE VIEW VW_KOLEKSIYON_DETAY AS
SELECT
    KOLEKSIYON.koleksiyon_id,
    KOLEKSIYON.ad AS koleksiyon_adi,
    KOLEKSIYON.olusturma_tarihi,
    OYUNCU.oyuncu_id,
    OYUNCU.nickname,
    OYUN.oyun_id,
    OYUN.ad AS oyun_adi
FROM KOLEKSIYON
INNER JOIN OYUNCU
ON KOLEKSIYON.oyuncu_id = OYUNCU.oyuncu_id
LEFT JOIN KOLEKSIYON_OYUN
ON KOLEKSIYON.koleksiyon_id = KOLEKSIYON_OYUN.koleksiyon_id
LEFT JOIN OYUN
ON KOLEKSIYON_OYUN.oyun_id = OYUN.oyun_id;
GO

CREATE VIEW VW_OYUNCU_KAYIT AS
SELECT
    KAYIT_DOSYASI.kayit_id,
    KAYIT_DOSYASI.dosya_adi,
    KAYIT_DOSYASI.dosya_yolu,
    KAYIT_DOSYASI.boyut,
    KAYIT_DOSYASI.kayit_tarihi,
    OYUNCU.oyuncu_id,
    OYUNCU.nickname,
    ROM.rom_id,
    ROM.dosya_adi AS rom_adi,
    OYUN.ad AS oyun_adi,
    KONSOL.ad AS konsol_adi
FROM KAYIT_DOSYASI
INNER JOIN OYUNCU
ON KAYIT_DOSYASI.oyuncu_id = OYUNCU.oyuncu_id
INNER JOIN ROM
ON KAYIT_DOSYASI.rom_id = ROM.rom_id
INNER JOIN OYUN
ON ROM.oyun_id = OYUN.oyun_id
INNER JOIN KONSOL
ON KAYIT_DOSYASI.konsol_id = KONSOL.konsol_id;
GO