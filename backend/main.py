from pathlib import Path

import pyodbc
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import FileResponse, JSONResponse
from fastapi.staticfiles import StaticFiles

from database import one, sql_error
from routers import iliskiler, katalog, oyun, raporlar

app = FastAPI(
    title="Retro Oyun ve Emülasyon Yönetim Sistemi",
    description="Oyun arşivi, veri ilişkileri ve SQL raporları",
    version="1.0.0",
)
app.include_router(katalog.router, prefix="/api")
app.include_router(iliskiler.router, prefix="/api")
app.include_router(raporlar.router, prefix="/api")
app.include_router(oyun.router, include_in_schema=False)

frontend = Path(__file__).resolve().parent.parent / "frontend"
app.mount("/assets", StaticFiles(directory=frontend), name="assets")


@app.get("/", include_in_schema=False)
def root():
    return FileResponse(frontend / "index.html", headers={
        "Content-Security-Policy": "default-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'",
        "X-Content-Type-Options": "nosniff",
    })


@app.get("/health", tags=["Sistem"], summary="Veritabanı bağlantısını denetle")
def health():
    return {"status": "OK", **one("SELECT DB_NAME() AS [database]")}


@app.get("/api/panel", include_in_schema=False)
def panel_configuration():
    return {
        "kaynaklar": {
            slug: {
                "ad": spec.title, "anahtar": spec.key, "gorunum": bool(spec.detail),
                "ekle": spec.create.model_json_schema(), "guncelle": spec.update.model_json_schema(),
            }
            for slug, spec in katalog.RESOURCES.items()
        },
        "iliskiler": {
            slug: {"ad": spec.title, "sol": spec.left, "sag": spec.right}
            for slug, spec in iliskiler.RELATIONS.items()
        },
    }


@app.exception_handler(pyodbc.Error)
async def database_error(request: Request, exc: pyodbc.Error):
    status, detail = sql_error(exc)
    return JSONResponse(status_code=status, content={"detail": detail})


@app.exception_handler(RequestValidationError)
async def invalid_request(request: Request, exc: RequestValidationError):
    messages = {
        "missing": "Bu alan zorunludur.",
        "string_too_short": "Girilen metin çok kısa.",
        "string_too_long": "Girilen metin çok uzun.",
        "string_pattern_mismatch": "Girilen biçim geçersiz.",
        "extra_forbidden": "Bu alan kabul edilmiyor.",
        "timezone_naive": "Saat dilimi içermeyen bir yerel tarih ve saat girin.",
    }
    return JSONResponse(status_code=422, content={
        "detail": "Girilen verileri kontrol edin.",
        "alanlar": [
            {"alan": str(error["loc"][-1]), "mesaj": messages.get(error["type"], "Girilen değer geçersiz.")}
            for error in exc.errors()
        ],
    })
