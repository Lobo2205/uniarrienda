"""Adaptadores de salida del almacén de fotos."""
import logging
from pathlib import Path
from typing import Optional
from urllib.parse import quote

import httpx

from app.puertos.almacen_fotos import AlmacenFotos

log = logging.getLogger("uniarrienda.fotos")


class ErrorAlmacen(Exception):
    """No se pudo guardar la foto (servicio caído, bucket inexistente, clave inválida...)."""


class AlmacenLocal(AlmacenFotos):
    """Guarda en una carpeta del servidor; el backend la sirve en /media."""

    def __init__(self, carpeta: str, url_publica: str):
        self.carpeta, self.url_publica = Path(carpeta), url_publica.rstrip("/")

    def guardar(self, nombre: str, contenido: bytes, tipo: str) -> str:
        self.carpeta.mkdir(parents=True, exist_ok=True)
        (self.carpeta / nombre).write_bytes(contenido)
        return f"{self.url_publica}/media/{nombre}"


class AlmacenSupabase(AlmacenFotos):
    """Guarda en un bucket público de Supabase Storage (API REST /storage/v1/object)."""

    def __init__(self, url: str, clave: str, bucket: str = "fotos", cliente: Optional[httpx.Client] = None):
        self.url, self.clave, self.bucket = url.rstrip("/"), clave, bucket
        self.cliente = cliente or httpx.Client()

    def _encabezados(self, tipo: str) -> dict:
        h = {"apikey": self.clave, "Content-Type": tipo, "x-upsert": "false"}
        if not self.clave.startswith("sb_"):  # clave antigua service_role (JWT): también va en Authorization
            h["Authorization"] = f"Bearer {self.clave}"
        return h

    def guardar(self, nombre: str, contenido: bytes, tipo: str) -> str:
        ruta = f"{quote(self.bucket)}/{quote(nombre)}"
        try:
            r = self.cliente.post(f"{self.url}/storage/v1/object/{ruta}", content=contenido,
                                  headers=self._encabezados(tipo), timeout=30)
        except httpx.HTTPError as error:
            raise ErrorAlmacen(f"Sin conexión con Supabase: {type(error).__name__}") from error
        if r.status_code >= 300:
            log.warning("Supabase rechazó la foto (%s): %s", r.status_code, r.text[:200])
            raise ErrorAlmacen(f"Supabase respondió {r.status_code}")
        return f"{self.url}/storage/v1/object/public/{ruta}"
