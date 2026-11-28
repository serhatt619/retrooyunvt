import logging
import os
import re
from contextlib import closing

import pyodbc
from fastapi import HTTPException

logger = logging.getLogger(__name__)


def get_connection(*, autocommit=False):
    server = os.getenv("RETRO_SQL_SERVER", r"SERHAT\SQLEXPRESS")
    database = os.getenv("RETRO_SQL_DATABASE", "retro")
    trust = os.getenv("RETRO_SQL_TRUST_CERT", "yes")
    return pyodbc.connect(
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={server};DATABASE={database};"
        f"Trusted_Connection=yes;Encrypt=yes;TrustServerCertificate={trust};",
        timeout=5,
        autocommit=autocommit,
    )


def rows(cursor):
    columns = [column[0] for column in cursor.description]
    result = [dict(zip(columns, row)) for row in cursor.fetchall()]
    # Preserve BIGINT values outside the range of exact JavaScript integers.
    for row in result:
        for name, value in row.items():
            if type(value) is int and abs(value) > 2**53 - 1:
                row[name] = str(value)
    return result


def query(sql, *params):
    with closing(get_connection()) as conn:
        return rows(conn.cursor().execute(sql, *params))


def one(sql, *params):
    result = query(sql, *params)
    if not result:
        raise HTTPException(404, "Kayıt bulunamadı.")
    return result[0]


def write(sql, *params, procedure=False, owns_transaction=False, returns_id=False):
    with closing(get_connection(autocommit=owns_transaction)) as conn:
        cursor = conn.cursor()
        if not procedure:
            sql = f"SET NOCOUNT ON; {sql}; SELECT @@ROWCOUNT AS affected;"
        cursor.execute(sql, *params)
        value = None
        if returns_id or not procedure:
            while cursor.description is None and cursor.nextset():
                continue
            value = cursor.fetchone()[0]
        while cursor.nextset():
            continue
        if not procedure and value == 0:
            raise HTTPException(404, "Kayıt veya ilişki bulunamadı.")
        if not owns_transaction:
            conn.commit()
        return value


def call(name, values, *, owns_transaction=False, returns_id=False):
    args = ", ".join(f"@{key} = ?" for key in values)
    return write(
        f"EXEC dbo.{name} {args}", *values.values(), procedure=True,
        owns_transaction=owns_transaction, returns_id=returns_id,
    )


SQL_ERRORS = {
    50001: (404, "Oyun bulunamadı."),
    50002: (404, "Oyun bulunamadı."),
    50003: (409, "Oyuncu zaten bu oyuna sahip."),
    50004: (404, "Oyun oyuncunun kütüphanesinde bulunamadı."),
    50005: (409, "Oyun zaten koleksiyonda."),
    50006: (409, "Koleksiyon bulunamadı veya sahibi bu oyuna sahip değil."),
    50007: (404, "Oyun koleksiyonda bulunamadı."),
    50008: (409, "Oyun seçilen konsolu desteklemiyor."),
    50009: (409, "Kayıt dosyası ve ROM konsolu uyumsuz."),
    50010: (409, "Oyuncu ilgili oyuna sahip değil."),
    50101: (409, "Oyun seçilen konsolu desteklemiyor."),
    50102: (409, "Kayıt dosyası ve ROM konsolu uyumsuz."),
    50103: (409, "Oyuncu ilgili oyuna sahip değil."),
    50104: (409, "Emülatör bu ROM ile uyumlu değil."),
    50105: (409, "Emülatör kayıt dosyasıyla uyumlu değil."),
    50106: (409, "Koleksiyon sahibi bu oyuna sahip değil."),
    50107: (409, "Oyun oyuncunun koleksiyonunda bulunuyor."),
    50108: (409, "Oyuna ait kayıt dosyaları bulunuyor."),
    50109: (409, "Bu oyun ve konsol ilişkisini kullanan ROM dosyaları var."),
    50110: (409, "Bu emülatör ve konsol ilişkisi kullanımda."),
    50111: (409, "Bu emülatör ve ROM ilişkisi kullanımda."),
    50112: (409, "ROM güncellemesi bağlı kayıt dosyalarıyla uyumsuz."),
    50113: (409, "ROM güncellemesi bağlı emülatörlerle uyumsuz."),
    50114: (409, "Yeni koleksiyon sahibi tüm oyunlara sahip değil."),
    50115: (409, "Güncelleme bağlı emülatörlerle uyumsuz."),
    2601: (409, "Aynı değere sahip bir kayıt veya ilişki zaten var."),
    2627: (409, "Aynı değere sahip bir kayıt veya ilişki zaten var."),
    1205: (409, "Eşzamanlı bir işlem nedeniyle işlem geri alındı. Tekrar deneyin."),
    3930: (409, "Veritabanı işlemi geri alındı."),
    8152: (422, "Bir alan veritabanı sınırından daha uzun."),
    2628: (422, "Bir alan veritabanı sınırından daha uzun."),
}


def sql_error(exc):
    state = str(exc.args[0]) if exc.args else ""
    raw = " ".join(map(str, exc.args[1:]))
    codes = [int(code) for code in re.findall(r"\((\d+)\)", raw)]
    for code in codes:
        if code in SQL_ERRORS:
            return SQL_ERRORS[code]
    if 547 in codes:
        if "CHK_" in raw.upper() or "CHECK CONSTRAINT" in raw.upper():
            return 422, "Girilen değer veritabanı kısıtına uymuyor."
        return 409, "Bağlı kayıtları kontrol edin. Eksik veya kullanımda olan bir ilişki var."
    if state.startswith("08") or state in {"HYT00", "HYT01", "IM002", "28000"}:
        return 503, "Veritabanı bağlantısı kurulamadı veya zaman aşımına uğradı."
    logger.error("SQL işlemi başarısız. SQLSTATE=%s, kodlar=%s", state, codes)
    return 500, "Veritabanı işlemi tamamlanamadı."
