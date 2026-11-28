from dataclasses import dataclass

from fastapi import APIRouter
from pydantic import create_model

from database import call, query, write
from routers.katalog import RESOURCES
from schemas.katalog import KayitModeli, Kimlik


@dataclass(frozen=True)
class Relation:
    title: str
    table: str
    left: str
    right: str
    add: str = ""
    remove: str = ""


RELATIONS = {
    "oyun-tur": Relation("Oyun ve tür", "OYUN_TUR", "oyunlar", "turler"),
    "oyun-konsol": Relation("Oyun ve konsol", "OYUN_KONSOL", "oyunlar", "konsollar"),
    "emulator-konsol": Relation("Emülatör ve konsol", "EMULATOR_KONSOL", "emulatorler", "konsollar"),
    "emulator-rom": Relation("Emülatör ve ROM", "EMULATOR_ROM", "emulatorler", "romlar"),
    "emulator-kayit": Relation("Emülatör ve kayıt dosyası", "EMULATOR_KAYIT", "emulatorler", "kayit-dosyalari"),
    "oyuncu-oyun": Relation("Oyuncu kütüphanesi", "OYUNCU_OYUN", "oyuncular", "oyunlar",
                           "SP_OYUNCU_OYUN_EKLE", "SP_OYUNCU_OYUN_SIL"),
    "koleksiyon-oyun": Relation("Koleksiyon oyunları", "KOLEKSIYON_OYUN", "koleksiyonlar", "oyunlar",
                               "SP_KOLEKSIYON_OYUN_EKLE", "SP_KOLEKSIYON_OYUN_SIL"),
}


def relation_router(slug, spec):
    router = APIRouter(prefix=f"/{slug}", tags=["İlişkiler"])
    left, right = RESOURCES[spec.left].key, RESOURCES[spec.right].key
    table = f"dbo.{spec.table}"
    model = create_model(spec.table.title().replace("_", "") + "Iliskisi", __base__=KayitModeli,
                         **{left: (Kimlik, ...), right: (Kimlik, ...)})

    @router.get("", summary=f"{spec.title} ilişkilerini listele")
    def list_links(sol_id: Kimlik | None = None, sag_id: Kimlik | None = None):
        filters = [(column, value) for column, value in ((left, sol_id), (right, sag_id)) if value is not None]
        conditions = " AND ".join(f"{column} = ?" for column, _ in filters)
        where = f" WHERE {conditions}" if conditions else ""
        return query(f"SELECT {left}, {right} FROM {table}{where} ORDER BY {left}, {right}",
                     *(value for _, value in filters))

    @router.post("", status_code=201, summary=f"{spec.title} ilişkisi ekle")
    def add_link(payload: model):
        values = payload.model_dump()
        if spec.add:
            call(spec.add, values)
        else:
            write(f"INSERT INTO {table} ({left}, {right}) VALUES (?, ?)", values[left], values[right])
        return {"message": "İlişki eklendi."}

    @router.delete("/{sol_id}/{sag_id}", summary=f"{spec.title} ilişkisini kaldır")
    def remove_link(sol_id: Kimlik, sag_id: Kimlik):
        if spec.remove:
            call(spec.remove, {left: sol_id, right: sag_id})
        else:
            write(f"DELETE FROM {table} WHERE {left} = ? AND {right} = ?", sol_id, sag_id)
        return {"message": "İlişki kaldırıldı."}

    return router


router = APIRouter(prefix="/iliskiler")
for relation_slug, relation in RELATIONS.items():
    router.include_router(relation_router(relation_slug, relation))
