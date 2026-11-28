USE retro;
GO

------ANA TABLOLAR,ARA TABLOLAR, PRIMARY KEYLER VE N:M İLİŞKİLERİ------

CREATE TABLE GELISTIRICI (
    gelistirici_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    ulke NVARCHAR(100),
    kurulus_tarihi DATE,
    INDEX A (ad)
);

CREATE TABLE TUR (
    tur_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    aciklama NVARCHAR(500),
    INDEX A (ad)
);

CREATE TABLE KONSOL(
    konsol_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    uretici NVARCHAR(100) NOT NULL,
    cikis_tarihi DATE NOT NULL,
    nesil INT NOT NULL,
    INDEX A (ad)
);

CREATE TABLE EMULATOR(
    emu_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    surum NVARCHAR(100),
    os NVARCHAR(100),
    INDEX A (ad)
);

CREATE TABLE OYUNCU(
    oyuncu_id INT IDENTITY(1,1) PRIMARY KEY,
    nickname NVARCHAR(100) NOT NULL UNIQUE,
    e_posta NVARCHAR(100) NOT NULL UNIQUE,
    pass_hash VARCHAR(255) NOT NULL
);

CREATE TABLE OYUN (
    oyun_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    cikis_tarihi DATE NOT NULL,
    aciklama NVARCHAR(500),
    INDEX A (ad)
);

CREATE TABLE ROM (
    rom_id INT IDENTITY(1,1) PRIMARY KEY,
    dosya_adi NVARCHAR(100) NOT NULL,
    boyut BIGINT NOT NULL,
    format VARCHAR(10) NOT NULL,
    bolge VARCHAR(20) NOT NULL,
    hash CHAR(64) NOT NULL,
    INDEX A (dosya_adi)
);

CREATE TABLE KOLEKSIYON (
    koleksiyon_id INT IDENTITY(1,1) PRIMARY KEY,
    ad NVARCHAR(100) NOT NULL,
    olusturma_tarihi DATE NOT NULL,
    INDEX A (ad)
);

CREATE TABLE KAYIT_DOSYASI (
    kayit_id INT IDENTITY(1,1) PRIMARY KEY,
    dosya_adi NVARCHAR(100) NOT NULL,
    dosya_yolu NVARCHAR(500) NOT NULL,
    boyut BIGINT NOT NULL,
    kayit_tarihi DATETIME2 NOT NULL,
    INDEX A (dosya_adi)
);

CREATE TABLE OYUN_TUR (
    oyun_id INT NOT NULL,
    tur_id INT NOT NULL,
    PRIMARY KEY (oyun_id, tur_id),
    FOREIGN KEY (oyun_id) REFERENCES OYUN(oyun_id),
    FOREIGN KEY (tur_id) REFERENCES TUR(tur_id),
    INDEX B (tur_id)
);

CREATE TABLE OYUN_KONSOL (
    oyun_id INT NOT NULL,
    konsol_id INT NOT NULL,
    PRIMARY KEY(oyun_id, konsol_id),
    FOREIGN KEY (oyun_id) REFERENCES OYUN(oyun_id),
    FOREIGN KEY (konsol_id) REFERENCES KONSOL(konsol_id),
    INDEX B (konsol_id)
);

CREATE TABLE EMULATOR_KONSOL (
    emu_id INT NOT NULL,
    konsol_id INT NOT NULL,
    PRIMARY KEY(emu_id, konsol_id),
    FOREIGN KEY (emu_id) REFERENCES EMULATOR(emu_id),
    FOREIGN KEY (konsol_id) REFERENCES KONSOL(konsol_id),
    INDEX B (konsol_id)
);

CREATE TABLE EMULATOR_ROM (
    emu_id INT NOT NULL,
    rom_id INT NOT NULL,
    PRIMARY KEY(emu_id, rom_id),
    FOREIGN KEY (emu_id) REFERENCES EMULATOR(emu_id),
    FOREIGN KEY (rom_id) REFERENCES ROM(rom_id),
    INDEX B (rom_id)
);

CREATE TABLE EMULATOR_KAYIT (
    emu_id INT NOT NULL,
    kayit_id INT NOT NULL,
    PRIMARY KEY(emu_id, kayit_id),
    FOREIGN KEY(emu_id) REFERENCES EMULATOR(emu_id),
    FOREIGN KEY(kayit_id) REFERENCES KAYIT_DOSYASI(kayit_id),
    INDEX B (kayit_id)
);

CREATE TABLE OYUNCU_OYUN (
    oyuncu_id INT NOT NULL,
    oyun_id INT NOT NULL,
    PRIMARY KEY(oyuncu_id, oyun_id),
    FOREIGN KEY(oyuncu_id) REFERENCES OYUNCU(oyuncu_id),
    FOREIGN KEY(oyun_id) REFERENCES OYUN(oyun_id),
    INDEX B (oyun_id)
);

CREATE TABLE KOLEKSIYON_OYUN (
    koleksiyon_id INT NOT NULL,
    oyun_id INT NOT NULL,
    PRIMARY KEY(koleksiyon_id, oyun_id),
    FOREIGN KEY(koleksiyon_id) REFERENCES KOLEKSIYON(koleksiyon_id),
    FOREIGN KEY(oyun_id) REFERENCES OYUN(oyun_id),
    INDEX B (oyun_id)
);