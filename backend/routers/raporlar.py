from contextlib import closing

from fastapi import APIRouter, HTTPException

from database import get_connection, one, query, rows
from schemas.katalog import Kimlik

router = APIRouter(tags=["Raporlar ve istatistikler"])

KONSOL_OYUNLARI = """
    SELECT konsol_id, ad AS konsol_adi, dbo.FN_KONSOL_OYUN_SAYISI(konsol_id) AS oyun_sayisi
    FROM dbo.KONSOL ORDER BY oyun_sayisi DESC, ad
"""
OYUNCU_OYUNLARI = """
    SELECT oyuncu_id, nickname, dbo.FN_OYUNCU_OYUN_SAYISI(oyuncu_id) AS oyun_sayisi,
           dbo.FN_BOYUT_FORMATLA(dbo.FN_OYUNCU_KAYIT_BOYUTU(oyuncu_id)) AS toplam_kayit_boyutu
    FROM dbo.OYUNCU ORDER BY oyun_sayisi DESC, nickname
"""
BUYUK_ROMLAR = """
    SELECT TOP (10) R.dosya_adi, O.ad AS oyun_adi, dbo.FN_BOYUT_FORMATLA(R.boyut) AS dosya_boyutu
    FROM dbo.ROM R JOIN dbo.OYUN O ON O.oyun_id = R.oyun_id
    ORDER BY R.boyut DESC, R.rom_id
"""

REPORTS = {
    "gelistirici-oyunlari": ("Geliştiricilere göre oyun sayısı", "LEFT JOIN · GROUP BY", """
        SELECT G.ad AS gelistirici_adi, COUNT(O.oyun_id) AS oyun_sayisi
        FROM dbo.GELISTIRICI G LEFT JOIN dbo.OYUN O ON O.gelistirici_id = G.gelistirici_id
        GROUP BY G.gelistirici_id, G.ad ORDER BY oyun_sayisi DESC, G.ad
    """),
    "birden-cok-oyunu-olanlar": ("Birden çok oyunu olan geliştiriciler", "JOIN · GROUP BY · HAVING", """
        SELECT G.ad AS gelistirici_adi, COUNT(O.oyun_id) AS oyun_sayisi
        FROM dbo.GELISTIRICI G JOIN dbo.OYUN O ON O.gelistirici_id = G.gelistirici_id
        GROUP BY G.gelistirici_id, G.ad HAVING COUNT(O.oyun_id) > 1 ORDER BY oyun_sayisi DESC, G.ad
    """),
    "ortalama-ustu-romlar": ("Ortalamanın üzerindeki ROM’lar", "Alt sorgu · AVG", """
        SELECT dosya_adi, dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu
        FROM dbo.ROM
        WHERE boyut > (SELECT AVG(CAST(boyut AS DECIMAL(38, 0))) FROM dbo.ROM)
        ORDER BY boyut DESC, rom_id
    """),
    "romsuz-oyunlar": ("ROM’u bulunmayan oyunlar", "NOT EXISTS", """
        SELECT O.oyun_id, O.ad AS oyun_adi FROM dbo.OYUN O
        WHERE NOT EXISTS (SELECT 1 FROM dbo.ROM R WHERE R.oyun_id = O.oyun_id)
        ORDER BY O.ad, O.oyun_id
    """),
    "kayitli-oyuncular": ("Kayıt dosyası bulunan oyuncular", "EXISTS", """
        SELECT O.oyuncu_id, O.nickname FROM dbo.OYUNCU O
        WHERE EXISTS (SELECT 1 FROM dbo.KAYIT_DOSYASI K WHERE K.oyuncu_id = O.oyuncu_id)
        ORDER BY O.nickname
    """),
    "oyuncu-siralama": ("Kütüphane büyüklüğüne göre oyuncu sıralaması", "CTE · DENSE_RANK", """
        WITH OYUNCU_ISTATISTIK AS (
            SELECT O.oyuncu_id, O.nickname, COUNT(OO.oyun_id) AS oyun_sayisi
            FROM dbo.OYUNCU O LEFT JOIN dbo.OYUNCU_OYUN OO ON OO.oyuncu_id = O.oyuncu_id
            GROUP BY O.oyuncu_id, O.nickname
        )
        SELECT nickname, oyun_sayisi, DENSE_RANK() OVER (ORDER BY oyun_sayisi DESC) AS siralama
        FROM OYUNCU_ISTATISTIK ORDER BY siralama, nickname
    """),
    "koleksiyon-buyuklukleri": ("Koleksiyonlardaki oyun sayısı", "JOIN · Skaler fonksiyon", """
        SELECT K.ad AS koleksiyon_adi, O.nickname,
               dbo.FN_KOLEKSIYON_OYUN_SAYISI(K.koleksiyon_id) AS oyun_sayisi
        FROM dbo.KOLEKSIYON K JOIN dbo.OYUNCU O ON O.oyuncu_id = K.oyuncu_id
        ORDER BY oyun_sayisi DESC, K.ad
    """),
    "coklu-konsol-oyunlari": ("Birden çok konsolda bulunan oyunlar", "JOIN · GROUP BY · HAVING", """
        SELECT O.ad AS oyun_adi, COUNT(OK.konsol_id) AS konsol_sayisi
        FROM dbo.OYUN O JOIN dbo.OYUN_KONSOL OK ON OK.oyun_id = O.oyun_id
        GROUP BY O.oyun_id, O.ad HAVING COUNT(OK.konsol_id) > 1 ORDER BY konsol_sayisi DESC, O.ad
    """),
    "konsol-oyunlari": ("Konsollara göre oyun dağılımı", "Skaler fonksiyon", KONSOL_OYUNLARI),
    "oyuncu-oyunlari": ("Oyunculara göre oyun ve kayıt büyüklüğü", "Skaler fonksiyon", OYUNCU_OYUNLARI),
    "en-buyuk-romlar": ("En büyük ROM dosyaları", "TOP · JOIN · Skaler fonksiyon", BUYUK_ROMLAR),
}


@router.get("/istatistikler/ozet", summary="Ana sayfa istatistiklerini getir")
def overview():
    with closing(get_connection()) as conn:
        cursor = conn.cursor()
        totals = rows(cursor.execute("""
            SELECT
                (SELECT COUNT(*) FROM dbo.OYUN) AS oyun_sayisi,
                (SELECT COUNT(*) FROM dbo.KONSOL) AS konsol_sayisi,
                (SELECT COUNT(*) FROM dbo.EMULATOR) AS emulator_sayisi,
                (SELECT COUNT(*) FROM dbo.ROM) AS rom_sayisi,
                (SELECT COUNT(*) FROM dbo.OYUNCU) AS oyuncu_sayisi,
                (SELECT COUNT(*) FROM dbo.KOLEKSIYON) AS koleksiyon_sayisi,
                (SELECT COUNT(*) FROM dbo.KAYIT_DOSYASI) AS kayit_sayisi,
                COALESCE(dbo.FN_BOYUT_FORMATLA(TRY_CAST(B.boyut AS BIGINT)),
                         CONVERT(VARCHAR(40), B.boyut) + ' B') AS toplam_rom_boyutu
            FROM (SELECT COALESCE(SUM(CAST(boyut AS DECIMAL(38, 0))), 0) AS boyut FROM dbo.ROM) B
        """))[0]
        return {
            "toplamlar": totals,
            "konsollar": rows(cursor.execute(KONSOL_OYUNLARI)),
            "oyuncular": rows(cursor.execute(OYUNCU_OYUNLARI)),
            "buyuk_romlar": rows(cursor.execute(BUYUK_ROMLAR)),
        }


@router.get("/raporlar", summary="Kullanılabilir raporları listele")
def list_reports():
    return [{"kod": slug, "ad": title, "sql_ozelligi": feature}
            for slug, (title, feature, _) in REPORTS.items()]


@router.get("/raporlar/{kod}", summary="Seçilen raporu çalıştır")
def report(kod: str):
    if kod not in REPORTS:
        raise HTTPException(404, "Rapor bulunamadı.")
    return query(REPORTS[kod][2])


@router.get("/oyuncular/{oyuncu_id}/kutuphane", summary="Oyuncunun oyun, koleksiyon ve kayıt dosyalarını getir")
def library(oyuncu_id: Kimlik):
    return {
        "ozet": one("""
            SELECT oyuncu_id, nickname, dbo.FN_OYUNCU_OYUN_SAYISI(oyuncu_id) AS oyun_sayisi,
                   dbo.FN_BOYUT_FORMATLA(dbo.FN_OYUNCU_KAYIT_BOYUTU(oyuncu_id)) AS toplam_kayit_boyutu
            FROM dbo.OYUNCU WHERE oyuncu_id = ?
        """, oyuncu_id),
        "oyunlar": query("SELECT * FROM dbo.FN_OYUNCU_OYUNLARI(?) ORDER BY oyun_adi", oyuncu_id),
        "koleksiyonlar": query("""
            SELECT koleksiyon_id, ad AS koleksiyon_adi, olusturma_tarihi,
                   dbo.FN_KOLEKSIYON_OYUN_SAYISI(koleksiyon_id) AS oyun_sayisi
            FROM dbo.KOLEKSIYON WHERE oyuncu_id = ? ORDER BY ad, koleksiyon_id
        """, oyuncu_id),
        "kayitlar": query("""
            SELECT *, dbo.FN_BOYUT_FORMATLA(boyut) AS dosya_boyutu
            FROM dbo.VW_OYUNCU_KAYIT WHERE oyuncu_id = ? ORDER BY kayit_tarihi DESC, kayit_id
        """, oyuncu_id),
    }
