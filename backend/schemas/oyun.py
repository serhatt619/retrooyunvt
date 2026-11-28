from datetime import date

from schemas.katalog import Aciklama, Ad, KayitModeli, Kimlik


class OyunBase(KayitModeli):
    ad: Ad
    cikis_tarihi: date
    aciklama: Aciklama | None = None
    gelistirici_id: Kimlik


class OyunCreate(OyunBase):
    tur_id: Kimlik
    konsol_id: Kimlik


class OyunUpdate(OyunBase):
    pass


class OyunResponse(OyunBase):
    oyun_id: int
