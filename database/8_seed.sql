USE retro;
GO

SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;


INSERT INTO GELISTIRICI (ad, ulke, kurulus_tarihi)
VALUES
(N'Santa Monica Studio', N'ABD', '1999-01-01'),
(N'Bandai Namco', N'Japonya', '1955-06-01'),
(N'Acquire', N'Japonya', '1994-12-06'),
(N'Rockstar North', N'Birleşik Krallık', '1987-01-01'),
(N'Capcom', N'Japonya', '1979-05-30'),
(N'Nintendo EAD', N'Japonya', '1983-01-01'),
(N'Konami', N'Japonya', '1969-03-21'),
(N'Ready at Dawn', N'ABD', '2003-01-01');



INSERT INTO TUR (ad, aciklama)
VALUES
(N'Aksiyon', N'Aksiyon odaklı oyunlar'),
(N'Macera', N'Keşif ve hikaye odaklı oyunlar'),
(N'Dövüş', N'Karakterler arası mücadele oyunları'),
(N'Gizlilik', N'Gizlilik odaklı oyunlar'),
(N'Açık Dünya', N'Serbest keşif imkanı sunan oyunlar'),
(N'Korku', N'Korku ve hayatta kalma oyunları'),
(N'Platform', N'Platform tabanlı oyunlar'),
(N'Yarış', N'Araç yarışı oyunları');



INSERT INTO KONSOL (ad, uretici, cikis_tarihi, nesil)
VALUES
(N'PlayStation', N'Sony', '1994-12-03', 5),
(N'PlayStation 2', N'Sony', '2000-03-04', 6),
(N'PlayStation 3', N'Sony', '2006-11-11', 7),
(N'PlayStation Portable', N'Sony', '2004-12-12', 7),
(N'Nintendo 64', N'Nintendo', '1996-06-23', 5),
(N'GameCube', N'Nintendo', '2001-09-14', 6),
(N'Game Boy Advance', N'Nintendo', '2001-03-21', 6),
(N'Wii', N'Nintendo', '2006-11-19', 7);



INSERT INTO EMULATOR (ad, surum, os)
VALUES
(N'DuckStation', NULL, N'Windows / Linux / Android'),
(N'PCSX2', NULL, N'Windows / Linux / macOS'),
(N'RPCS3', NULL, N'Windows / Linux / macOS'),
(N'PPSSPP', NULL, N'Windows / Linux / Android / iOS'),
(N'Project64', NULL, N'Windows'),
(N'Dolphin', NULL, N'Windows / Linux / Android / macOS'),
(N'mGBA', NULL, N'Windows / Linux / macOS'),
(N'RetroArch', NULL, N'Çoklu Platform');



INSERT INTO OYUN
(ad, cikis_tarihi, aciklama, gelistirici_id)
VALUES
(N'God of War', '2005-03-22',
 N'Yunan mitolojisi temalı aksiyon oyunu.', 1),

(N'God of War II', '2007-03-13',
 N'Kratos karakterinin macerasının devamı.', 1),

(N'God of War III', '2010-03-16',
 N'Kratos ve Olimpos tanrıları arasındaki mücadele.', 1),

(N'Tekken 3', '1998-03-26',
 N'Üç boyutlu dövüş oyunu.', 2),

(N'Tekken 5', '2005-02-24',
 N'Tekken serisinin beşinci ana oyunu.', 2),

(N'Shinobido: Way of the Ninja', '2005-11-10',
 N'Ninja temalı gizlilik ve aksiyon oyunu.', 3),

(N'Grand Theft Auto: San Andreas', '2004-10-26',
 N'Açık dünya aksiyon ve macera oyunu.', 4),

(N'Resident Evil 4', '2005-01-11',
 N'Hayatta kalma ve korku oyunu.', 5),

(N'Super Mario 64', '1996-06-23',
 N'Üç boyutlu platform oyunu.', 6),

(N'Mario Kart 64', '1996-12-14',
 N'Kart yarışı oyunu.', 6),

(N'Metal Gear Solid', '1998-09-03',
 N'Taktiksel gizlilik ve aksiyon oyunu.', 7),

(N'God of War: Chains of Olympus', '2008-03-04',
 N'PSP için geliştirilen God of War oyunu.', 8);



INSERT INTO OYUNCU (nickname, e_posta, pass_hash)
VALUES
(N'RetroPlayer', N'retro@example.com', 'DEMO_HASH_1'),
(N'NinjaPlayer', N'ninja@example.com', 'DEMO_HASH_2'),
(N'ConsoleMaster', N'console@example.com', 'DEMO_HASH_3');



INSERT INTO OYUN_TUR (oyun_id, tur_id)
VALUES
(1,1), (1,2),
(2,1), (2,2),
(3,1), (3,2),
(4,3),
(5,3),
(6,1), (6,4),
(7,1), (7,2), (7,5),
(8,1), (8,6),
(9,7), (9,2),
(10,8),
(11,1), (11,4),
(12,1), (12,2);



INSERT INTO OYUN_KONSOL (oyun_id, konsol_id)
VALUES
(1,2),
(2,2),
(3,3),
(4,1),
(5,2),
(6,2),
(7,2),
(8,2), (8,6), (8,8),
(9,5),
(10,5),
(11,1),
(12,4);



INSERT INTO EMULATOR_KONSOL (emu_id, konsol_id)
VALUES
(1,1),
(2,2),
(3,3),
(4,4),
(5,5),
(6,6),
(6,8),
(7,7),
(8,1),
(8,2),
(8,4),
(8,5),
(8,6),
(8,7),
(8,8);



INSERT INTO OYUNCU_OYUN (oyuncu_id, oyun_id)
VALUES
(1,1), (1,2), (1,3), (1,4), (1,12),
(2,6), (2,7), (2,8), (2,11),
(3,4), (3,5), (3,9), (3,10), (3,12);



INSERT INTO ROM
(dosya_adi, boyut, format, bolge, hash, oyun_id, konsol_id)
VALUES
(N'God_of_War.iso', 4300000000, 'ISO', 'USA',
 REPLICATE('a',64), 1,2),

(N'God_of_War_II.iso', 7800000000, 'ISO', 'USA',
 REPLICATE('b',64), 2,2),

(N'God_of_War_III.iso', 35000000000, 'ISO', 'EUR',
 REPLICATE('c',64), 3,3),

(N'Tekken_3.bin', 650000000, 'BIN', 'USA',
 REPLICATE('d',64), 4,1),

(N'Tekken_5.iso', 4200000000, 'ISO', 'USA',
 REPLICATE('e',64), 5,2),

(N'Shinobido.iso', 2800000000, 'ISO', 'EUR',
 REPLICATE('f',64), 6,2),

(N'GTA_San_Andreas.iso', 4400000000, 'ISO', 'USA',
 REPLICATE('1',64), 7,2),

(N'Resident_Evil_4.iso', 4100000000, 'ISO', 'USA',
 REPLICATE('2',64), 8,2),

(N'Super_Mario_64.z64', 8000000, 'Z64', 'USA',
 REPLICATE('3',64), 9,5),

(N'Mario_Kart_64.z64', 12000000, 'Z64', 'USA',
 REPLICATE('4',64), 10,5),

(N'Metal_Gear_Solid_Disc1.bin', 650000000, 'BIN', 'USA',
 REPLICATE('5',64), 11,1),

(N'Chains_of_Olympus.iso', 1600000000, 'ISO', 'USA',
 REPLICATE('6',64), 12,4);



 INSERT INTO EMULATOR_ROM (emu_id, rom_id)
VALUES
(2,1),
(2,2),
(3,3),
(1,4),
(2,5),
(2,6),
(2,7),
(2,8),
(5,9),
(5,10),
(1,11),
(4,12),
(8,4),
(8,9),
(8,10),
(8,11),
(8,12);



INSERT INTO KOLEKSIYON (ad, oyuncu_id)
VALUES
(N'God of War Serisi', 1),
(N'Gizlilik Oyunları', 2),
(N'Klasik Dövüş Oyunları', 3),
(N'Nintendo Klasikleri', 3);



INSERT INTO KOLEKSIYON_OYUN (koleksiyon_id, oyun_id)
VALUES
(1,1), (1,2), (1,3), (1,12),
(2,6), (2,11),
(3,4), (3,5),
(4,9), (4,10);



INSERT INTO KAYIT_DOSYASI
(dosya_adi, dosya_yolu, boyut, rom_id, konsol_id, oyuncu_id)
VALUES
(N'gow_save.ps2', N'saves/gow_save.ps2',
 8388608, 1,2,1),

(N'gow2_save.ps2', N'saves/gow2_save.ps2',
 8388608, 2,2,1),

(N'shinobido_save.ps2', N'saves/shinobido_save.ps2',
 8388608, 6,2,2),

(N'tekken3_save.mcd', N'saves/tekken3_save.mcd',
 131072, 4,1,3),

(N'mario64_save.eep', N'saves/mario64_save.eep',
 512, 9,5,3),

(N'chains_save.dat', N'saves/chains_save.dat',
 1048576, 12,4,1);



 INSERT INTO EMULATOR_KAYIT (emu_id, kayit_id)
VALUES
(2,1),
(2,2),
(2,3),
(1,4),
(5,5),
(4,6);

    COMMIT TRANSACTION;

    PRINT N'Örnek veriler başarıyla eklendi.';
END TRY

BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO