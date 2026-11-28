import hashlib
import json
import socket
import subprocess
import sys
import time
import uuid
from contextlib import closing
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

import pyodbc

from database import get_connection, one

with socket.socket() as sock:
    sock.bind(("127.0.0.1", 0))
    port = sock.getsockname()[1]
base = f"http://127.0.0.1:{port}"
server = subprocess.Popen(
    [sys.executable, "-B", "-m", "uvicorn", "main:app", "--port", str(port), "--log-level", "warning"],
    creationflags=subprocess.CREATE_NO_WINDOW,
)
cleanup = []
owned = []
token = "t-" + uuid.uuid4().hex[:12]
password = "Test-secret-" + token
api_calls = 0


def request(path, expected=200, method="GET", body=None, raw=False):
    global api_calls
    req = Request(base + path, data=None if body is None else json.dumps(body).encode(),
                  method=method, headers={"Content-Type": "application/json"})
    try:
        response = urlopen(req, timeout=15)
    except HTTPError as exc:
        response = exc
    with response:
        status, data = response.status, response.read()
    assert status == expected, (method, path, status, data[:500])
    api_calls += 1
    return data if raw else json.loads(data)


def add(slug, key, payload, suffix=""):
    result = request(f"/api/{slug}{suffix}", 201, "POST", payload)
    record_id = result[key]
    cleanup.append(f"/api/{slug}/{record_id}")
    owned.append((slug, record_id))
    return record_id


def link(slug, first, second, payload):
    request("/api/iliskiler/" + slug, 201, "POST", payload)
    cleanup.append(f"/api/iliskiler/{slug}/{first}/{second}")


def linked(slug, first, second):
    links = request(f"/api/iliskiler/{slug}?sol_id={first}&sag_id={second}")
    assert len(links) == 1, (slug, links)
    cleanup.append(f"/api/iliskiler/{slug}/{first}/{second}")


try:
    for _ in range(40):
        try:
            assert request("/health") == {"status": "OK", "database": "retro"}
            break
        except URLError:
            if server.poll() is not None:
                raise RuntimeError("Uvicorn exited.")
            time.sleep(.2)
    else:
        raise RuntimeError("Uvicorn did not start.")

    assert b'id="menu"' in request("/", raw=True)
    assert b"void start()" in request("/assets/app.js", raw=True)
    assert b"color-scheme" in request("/assets/style.css", raw=True)
    assert b"Swagger UI" in request("/docs", raw=True)
    assert len(request("/openapi.json")["paths"]) == 42
    settings = request("/api/panel")
    assert len(settings["kaynaklar"]) == 9 and len(settings["iliskiler"]) == 7

    dev = add("gelistiriciler", "gelistirici_id", {"ad": token})
    genre = add("turler", "tur_id", {"ad": token})
    console = add("konsollar", "konsol_id", {"ad": token, "uretici": token,
                  "cikis_tarihi": "2000-01-01", "nesil": 3})
    incompatible_console = add("konsollar", "konsol_id", {"ad": token + "-other", "uretici": token,
                               "cikis_tarihi": "2000-01-01", "nesil": 3})
    emu = add("emulatorler", "emu_id", {"ad": token})
    incompatible_emu = add("emulatorler", "emu_id", {"ad": token + "-other"})
    player = add("oyuncular", "oyuncu_id", {"nickname": token, "e_posta": token + "@example.com", "parola": password})
    email = token + "@example.com"
    duplicate = request("/api/oyuncular", 409, "POST", {"nickname": token + "x", "e_posta": email, "parola": password})
    assert "zaten var" in duplicate["detail"]
    secret_validation = request("/api/oyuncular", 422, "POST", {"nickname": token, "e_posta": "invalid", "parola": "SECRET"})
    assert "SECRET" not in str(secret_validation)
    assert "pass_hash" not in request(f"/api/oyuncular/{player}")
    actual_hash = one("SELECT pass_hash FROM dbo.OYUNCU WHERE oyuncu_id = ?", player)["pass_hash"]
    algorithm, rounds, salt, digest = actual_hash.split("$")
    assert algorithm == "pbkdf2_sha256" and int(rounds) == 600000
    assert hashlib.pbkdf2_hmac("sha256", password.encode(), bytes.fromhex(salt), int(rounds)).hex() == digest

    game_data = {"ad": token, "cikis_tarihi": "2000-01-02", "gelistirici_id": dev}
    missing = one("SELECT ISNULL(MAX(tur_id), 0) + 1 AS id FROM dbo.TUR")["id"]
    rejected = request("/api/oyunlar", 409, "POST",
                       {**game_data, "ad": token + "-fail", "tur_id": missing, "konsol_id": console})
    assert "ilişki" in rejected["detail"]
    assert one("SELECT COUNT(*) AS adet FROM dbo.OYUN WHERE ad = ?", token + "-fail")["adet"] == 0
    game = add("oyunlar", "oyun_id", {**game_data, "tur_id": genre, "konsol_id": console})
    linked("oyun-tur", game, genre)
    linked("oyun-konsol", game, console)
    second = add("oyunlar", "oyun_id", {**game_data, "ad": token + "-bare"}, "/iliski-olmadan")
    assert any(row["oyun_id"] == second for row in request("/api/oyunlar"))
    assert request(f"/api/oyunlar/{second}/gorunum") == []
    link("oyun-tur", second, genre, {"oyun_id": second, "tur_id": genre})
    link("oyun-konsol", second, console, {"oyun_id": second, "konsol_id": console})
    assert any(row["oyun_id"] == game for row in request("/oyunlar/"))
    assert request(f"/oyunlar/{game}")["ad"] == token
    assert request(f"/api/oyunlar/{game}/gorunum")[0]["tur_adi"] == token
    request(f"/api/oyunlar/{game}", 409, "DELETE")
    link("emulator-konsol", emu, console, {"emu_id": emu, "konsol_id": console})
    link("oyuncu-oyun", player, game, {"oyuncu_id": player, "oyun_id": game})

    rom_data = {"dosya_adi": token, "boyut": "9007199254740993", "format": "BIN",
                "bolge": "TR", "hash": "a" * 64, "oyun_id": game, "konsol_id": console}
    rejected = request("/api/romlar", 409, "POST", {**rom_data, "dosya_adi": token + "-fail", "emu_id": incompatible_emu})
    assert "ROM ile uyumlu" in rejected["detail"]
    assert one("SELECT COUNT(*) AS adet FROM dbo.ROM WHERE dosya_adi = ?", token + "-fail")["adet"] == 0
    rom = add("romlar", "rom_id", {**rom_data, "emu_id": emu})
    linked("emulator-rom", emu, rom)
    standalone_rom = add("romlar", "rom_id", {**rom_data, "dosya_adi": token + "-bare", "boyut": 512})
    link("emulator-rom", emu, standalone_rom, {"emu_id": emu, "rom_id": standalone_rom})
    assert request(f"/api/romlar/{rom}")["boyut"] == rom_data["boyut"]
    assert request(f"/api/romlar/{rom}/gorunum")[0]["emu_id"] == emu
    rejected = request(f"/api/iliskiler/oyun-konsol/{game}/{console}", 409, "DELETE")
    assert "ROM dosyaları" in rejected["detail"]
    rejected = request(f"/api/romlar/{rom}", 409, "PUT", {**rom_data, "konsol_id": incompatible_console})
    assert "uyum" in rejected["detail"] or "desteklemiyor" in rejected["detail"]

    collection_payload = {"ad": token, "oyuncu_id": player}
    rejected = request("/api/koleksiyonlar", 409, "POST", {**collection_payload, "ad": token + "-fail", "oyun_id": second})
    assert "sahip değil" in rejected["detail"]
    assert one("SELECT COUNT(*) AS adet FROM dbo.KOLEKSIYON WHERE ad = ?", token + "-fail")["adet"] == 0
    collection = add("koleksiyonlar", "koleksiyon_id", {**collection_payload, "oyun_id": game})
    linked("koleksiyon-oyun", collection, game)
    standalone_collection = add("koleksiyonlar", "koleksiyon_id", {**collection_payload, "ad": token + "-bare"})
    link("koleksiyon-oyun", standalone_collection, game, {"koleksiyon_id": standalone_collection, "oyun_id": game})
    assert request(f"/api/koleksiyonlar/{collection}/gorunum")[0]["oyun_sayisi"] == 1
    rejected = request(f"/api/iliskiler/oyuncu-oyun/{player}/{game}", 409, "DELETE")
    assert "koleksiyonunda" in rejected["detail"]

    save_data = {"dosya_adi": token, "dosya_yolu": "saves/" + token, "boyut": 1024,
                 "rom_id": rom, "konsol_id": console, "oyuncu_id": player}
    rejected = request("/api/kayit-dosyalari", 409, "POST", {**save_data, "dosya_adi": token + "-fail", "emu_id": incompatible_emu})
    assert "dosyasıyla uyumlu" in rejected["detail"]
    assert one("SELECT COUNT(*) AS adet FROM dbo.KAYIT_DOSYASI WHERE dosya_adi = ?", token + "-fail")["adet"] == 0
    saved = add("kayit-dosyalari", "kayit_id", {**save_data, "emu_id": emu})
    linked("emulator-kayit", emu, saved)
    standalone_save = add("kayit-dosyalari", "kayit_id", {**save_data, "dosya_adi": token + "-bare"})
    link("emulator-kayit", emu, standalone_save, {"emu_id": emu, "kayit_id": standalone_save})
    assert request(f"/api/kayit-dosyalari/{saved}/gorunum")[0]["nickname"] == token

    changes = [
        ("gelistiriciler", dev, {"ad": token + "-update", "ulke": "Türkiye"}),
        ("turler", genre, {"ad": token + "-update", "aciklama": "<b>örnek</b>"}),
        ("konsollar", console, {"ad": token + "-update", "uretici": token,
                              "cikis_tarihi": "2000-01-01", "nesil": 4}),
        ("emulatorler", emu, {"ad": token + "-update", "surum": "1"}),
        ("oyuncular", player, {"nickname": token + "-update", "e_posta": email}),
        ("oyunlar", game, {**game_data, "ad": token + "-update"}),
        ("romlar", rom, {**rom_data, "bolge": "EUR"}),
        ("koleksiyonlar", collection, {**collection_payload, "olusturma_tarihi": "2001-01-01"}),
        ("kayit-dosyalari", saved, {**save_data, "kayit_tarihi": "2001-01-02T03:04:05"}),
    ]
    for slug, record_id, payload in changes:
        request(f"/api/{slug}/{record_id}", 200, "PUT", payload)
        record = request(f"/api/{slug}/{record_id}")
        assert all(record[key] == value for key, value in payload.items()), (slug, record, payload)
        assert any(row[settings["kaynaklar"][slug]["anahtar"]] == record_id for row in request(f"/api/{slug}"))
    assert one("SELECT pass_hash FROM dbo.OYUNCU WHERE oyuncu_id = ?", player)["pass_hash"] == actual_hash

    library = request(f"/api/oyuncular/{player}/kutuphane")
    assert len(library["oyunlar"]) == 1 and len(library["koleksiyonlar"]) == 2 and len(library["kayitlar"]) == 2
    summary = request("/api/istatistikler/ozet")
    assert len(summary["toplamlar"]) == 8
    assert any(row["konsol_id"] == console and row["oyun_sayisi"] == 2 for row in summary["konsollar"])
    assert any(row["oyuncu_id"] == player and row["oyun_sayisi"] == 1 for row in summary["oyuncular"])
    reports = request("/api/raporlar")
    assert len(reports) == 11
    for report in reports:
        assert isinstance(request("/api/raporlar/" + report["kod"]), list)
    request("/api/raporlar/olmayan-rapor", 404)
    request("/api/konsollar/0", 422)
    request("/api/konsollar", 422, "POST", {"ad": token, "uretici": token, "cikis_tarihi": "2000-01-01", "nesil": 0})
    try:
        with closing(get_connection()) as conn:
            conn.cursor().execute(
                "INSERT INTO dbo.KONSOL(ad, uretici, cikis_tarihi, nesil) VALUES (?, ?, '2000-01-01', 0)",
                token + "-check", token,
            )
    except pyodbc.Error as exc:
        assert "(547)" in str(exc), exc
    else:
        raise AssertionError("SQL CHECK did not reject zero.")
    print("Schema, dashboard, reports, CRUD, views, functions, hash, triggers and four rollbacks OK.")
finally:
    errors = []
    for path in reversed(cleanup):
        try:
            request(path, 200, "DELETE")
            if "/iliskiler/" in path:
                endpoint, left, right = path.rsplit("/", 2)
                assert request(f"{endpoint}?sol_id={left}&sag_id={right}") == []
        except Exception as exc:
            errors.append((path, str(exc)))
    for slug, record_id in owned:
        try:
            request(f"/api/{slug}/{record_id}", 404)
        except Exception as exc:
            errors.append((slug, str(exc)))
    server.terminate()
    server.wait(timeout=10)
    assert not errors, errors
    print(f"{api_calls} HTTP assertions. Temporary records removed and verified.")
