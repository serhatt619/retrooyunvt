from datetime import date, datetime
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, NaiveDatetime, StringConstraints

Kimlik = Annotated[int, Field(gt=0, le=2_147_483_647)]
Boyut = Annotated[int, Field(ge=0, le=9_223_372_036_854_775_807)]
Ad = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]
KisaMetin = Annotated[str, Field(max_length=100)]
Aciklama = Annotated[str, Field(max_length=500)]
Parola = Annotated[str, Field(min_length=8, max_length=128, json_schema_extra={"format": "password"})]


class KayitModeli(BaseModel):
    model_config = ConfigDict(extra="forbid")


class Gelistirici(KayitModeli):
    ad: Ad
    ulke: KisaMetin | None = None
    kurulus_tarihi: date | None = None


class Tur(KayitModeli):
    ad: Ad
    aciklama: Aciklama | None = None


class Konsol(KayitModeli):
    ad: Ad
    uretici: Ad
    cikis_tarihi: date
    nesil: Kimlik


class Emulator(KayitModeli):
    ad: Ad
    surum: KisaMetin | None = None
    os: KisaMetin | None = None


class Oyuncu(KayitModeli):
    nickname: Ad
    e_posta: Annotated[str, StringConstraints(
        strip_whitespace=True, max_length=100, pattern=r"^[^\s@]+@[^\s@]+\.[^\s@]+$"
    )]


class OyuncuCreate(Oyuncu):
    parola: Parola


class OyuncuUpdate(Oyuncu):
    parola: Parola | None = None


class Rom(KayitModeli):
    dosya_adi: Ad
    boyut: Boyut
    format: str = Field(min_length=1, max_length=10)
    bolge: str = Field(min_length=1, max_length=20)
    hash: str = Field(pattern=r"^[0-9a-fA-F]{64}$")
    oyun_id: Kimlik
    konsol_id: Kimlik


class RomCreate(Rom):
    emu_id: Kimlik | None = None


class Koleksiyon(KayitModeli):
    ad: Ad
    oyuncu_id: Kimlik


class KoleksiyonCreate(Koleksiyon):
    oyun_id: Kimlik | None = None


class KoleksiyonUpdate(Koleksiyon):
    olusturma_tarihi: date


class Kayit(KayitModeli):
    dosya_adi: Ad
    dosya_yolu: str = Field(min_length=1, max_length=500)
    boyut: Boyut
    rom_id: Kimlik
    konsol_id: Kimlik
    oyuncu_id: Kimlik


class KayitCreate(Kayit):
    emu_id: Kimlik | None = None


class KayitUpdate(Kayit):
    kayit_tarihi: NaiveDatetime
