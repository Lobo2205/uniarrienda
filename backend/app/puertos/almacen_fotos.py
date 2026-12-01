"""Puerto: dónde se guardan las fotos que suben los arrendadores.

En desarrollo y en Docker van al disco (carpeta media). En la nube van a Supabase Storage,
porque el disco de un servidor gratis se borra en cada reinicio.
"""
from abc import ABC, abstractmethod


class AlmacenFotos(ABC):
    @abstractmethod
    def guardar(self, nombre: str, contenido: bytes, tipo: str) -> str:
        """Guarda el archivo y devuelve la URL pública para mostrarlo."""
