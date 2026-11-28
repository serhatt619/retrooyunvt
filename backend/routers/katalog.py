from dataclasses import dataclass
from hashlib import pbkdf2_hmac
from secrets import token_hex

from fastapi import APIRouter
from pydantic import BaseModel

from database import call, one, query, write
from schemas import katalog as s
from schemas.oyun import OyunCreate, OyunResponse, OyunUpdate


@dataclass(frozen=True)
class Resource:
    title: str
    table: str
    key: str
    create: type[BaseModel]
    update: type[BaseModel]
    procedure: str = ""
    full_procedure: str = ""
    extra_key: str = ""
    detail: str = ""


RESOURCES = {
    "oyunlar": Resource(
        "Oyunlar", "OYUN", "oyun_id", OyunCreate, OyunUpdate,
        full_procedure="SP_OYUN_TAM_EKLE",
        detail="SELECT * FROM dbo.VW_OYUN_DETAY WHERE oyun_id = ?",
    ),
    "gelistiriciler": Resource("Geliştiriciler", "GELISTIRICI", "gelistirici_id", s.Gelistirici, s.Gelistirici),
    "turler": Resource("Türler", "TUR", "tur_id", s.Tur, s.Tur),
    "konsollar": Resource("Konsollar", "KONSOL", "konsol_id", s.Konsol, s.Konsol),
    "emulatorler": Resource("Emülatörler", "EMULATOR", "emu_id", s.Emulator, s.Emulator),
    "romlar": Resource(
        "ROM’lar", "ROM", "rom_id", s.RomCreate, s.Rom, "SP_ROM_EKLE",
        "SP_ROM_EMULATOR_EKLE", "emu_id",
        "SELECT *, dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu "
        "FROM dbo.VW_ROM_EMULATOR WHERE rom_id = ?",
    ),
    "oyuncular": Resource("Oyuncular", "OYUNCU", "oyuncu_id", s.OyuncuCreate, s.OyuncuUpdate, "SP_OYUNCU_EKLE"),
    "koleksiyonlar": Resource(
        "Koleksiyonlar", "KOLEKSIYON", "koleksiyon_id", s.KoleksiyonCreate, s.KoleksiyonUpdate,
        "SP_KOLEKSIYON_EKLE", "SP_KOLEKSIYON_TAM_EKLE", "oyun_id",
        "SELECT *, dbo.FN_KOLEKSIYON_OYUN_SAYISI(koleksiyon_id) AS oyun_sayisi "
        "FROM dbo.VW_KOLEKSIYON_DETAY WHERE koleksiyon_id = ?",
    ),
    "kayit-dosyalari": Resource(
        "Kayıt Dosyaları", "KAYIT_DOSYASI", "kayit_id", s.KayitCreate, s.KayitUpdate,
        "SP_KAYIT_EKLE", "SP_KAYIT_EMULATOR_EKLE", "emu_id",
        "SELECT *, dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu "
        "FROM dbo.VW_OYUNCU_KAYIT WHERE kayit_id = ?",
    ),
}


def database_values(payload):
    values = payload.model_dump()
    password = values.pop("parola", None)
    if password is not None:
        rounds = 600_000
        salt = token_hex(16)
        digest = pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt), rounds).hex()
        values["pass_hash"] = f"pbkdf2_sha256${rounds}${salt}${digest}"
    return values


def resource_router(slug, spec, *, legacy=False):
    router = APIRouter(prefix=f"/{slug}", tags=[spec.title])
    table = f"dbo.{spec.table}"
    key = spec.key
    fields = ", ".join([key, *(field for field in spec.update.model_fields if field != "parola")])
    select = f"SELECT {fields} FROM {table}"
    is_game = spec.table == "OYUN"

    def list_records():
        if legacy:
            return query("SELECT * FROM dbo.VW_OYUN_DETAY")
        if is_game:
            return query(
                "SELECT O.oyun_id, O.ad, O.cikis_tarihi, O.aciklama, O.gelistirici_id, V.gelistirici_adi "
                "FROM dbo.VW_OYUN_GELISTIRICI V JOIN dbo.OYUN O ON O.oyun_id = V.oyun_id ORDER BY O.oyun_id"
            )
        return query(f"{select} ORDER BY {key}")

    def get_record(record_id: s.Kimlik):
        return one(f"{select} WHERE {key} = ?", record_id)

    def create_record(payload: spec.create):
        values = database_values(payload)
        full = bool(spec.full_procedure and (not spec.extra_key or values[spec.extra_key] is not None))
        if spec.extra_key and not full:
            values.pop(spec.extra_key)
        procedure = spec.full_procedure if full else spec.procedure
        if procedure:
            new_id = call(procedure, values, owns_transaction=full, returns_id=True)
        else:
            columns = ", ".join(values)
            placeholders = ", ".join("?" for _ in values)
            new_id = write(
                f"INSERT INTO {table} ({columns}) VALUES ({placeholders}); "
                "SELECT CAST(SCOPE_IDENTITY() AS INT) AS new_id;",
                *values.values(), procedure=True, returns_id=True,
            )
        return {key: new_id, "message": "Oyun başarıyla eklendi" if legacy else "Kayıt eklendi."}

    def update_record(record_id: s.Kimlik, payload: spec.update):
        values = database_values(payload)
        if is_game:
            call("SP_OYUN_GUNCELLE", {key: record_id, **values})
        else:
            fields_to_update = ", ".join(f"{column} = ?" for column in values)
            write(f"UPDATE {table} SET {fields_to_update} WHERE {key} = ?", *values.values(), record_id)
        return {"message": "Oyun güncellendi" if legacy else "Kayıt güncellendi."}

    def delete_record(record_id: s.Kimlik):
        if is_game:
            call("SP_OYUN_SIL", {key: record_id})
        else:
            write(f"DELETE FROM {table} WHERE {key} = ?", record_id)
        return {"message": "Oyun silindi" if legacy else "Kayıt silindi."}

    base = "/" if legacy else ""
    item = "/{oyun_id}" if legacy else "/{record_id}"
    if legacy:
        def get_legacy(oyun_id: s.Kimlik):
            return get_record(oyun_id)

        def update_legacy(oyun_id: s.Kimlik, oyun: OyunUpdate):
            return update_record(oyun_id, oyun)

        def delete_legacy(oyun_id: s.Kimlik):
            return delete_record(oyun_id)

        get_record_handler, update_handler, delete_handler = get_legacy, update_legacy, delete_legacy
    else:
        get_record_handler, update_handler, delete_handler = get_record, update_record, delete_record

    router.add_api_route(base, list_records, methods=["GET"], summary="Kayıtları listele")
    router.add_api_route(base, create_record, methods=["POST"], status_code=201, summary="Kayıt ekle")
    router.add_api_route(item, get_record_handler, methods=["GET"], summary="Kaydı getir",
                         response_model=OyunResponse if is_game else None)
    router.add_api_route(item, update_handler, methods=["PUT"], summary="Kaydı güncelle")
    router.add_api_route(item, delete_handler, methods=["DELETE"], summary="Kaydı sil")

    if spec.detail and not legacy:
        @router.get("/{record_id}/gorunum", summary="SQL görünümünden ilişkili detayları getir")
        def view_details(record_id: s.Kimlik):
            get_record(record_id)
            return query(spec.detail, record_id)

    return router


router = APIRouter()
for resource_slug, resource in RESOURCES.items():
    router.include_router(resource_router(resource_slug, resource))


@router.post("/oyunlar/iliski-olmadan", status_code=201, tags=["Oyunlar"],
             summary="Başlangıç ilişkisi olmadan oyun ekle")
def create_game_without_links(payload: OyunUpdate):
    return {"oyun_id": call("SP_OYUN_EKLE", payload.model_dump(), returns_id=True),
            "message": "Kayıt eklendi."}
