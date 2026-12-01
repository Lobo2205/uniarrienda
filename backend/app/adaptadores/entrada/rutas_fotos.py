"""Adaptador de entrada: subir fotos de inmuebles. Devuelve la URL para usarla al publicar."""
import uuid

from fastapi import APIRouter, Depends, HTTPException, UploadFile, status

from app.adaptadores.salida.almacen_fotos import ErrorAlmacen
from app.dominio.usuario import Usuario
from app.infraestructura.dependencias import almacen_fotos, usuario_actual
from app.puertos.almacen_fotos import AlmacenFotos

router = APIRouter(prefix="/fotos", tags=["Fotos"])
PERMITIDOS = {"image/jpeg": ".jpg", "image/png": ".png", "image/webp": ".webp"}
MAX_BYTES = 5 * 1024 * 1024


@router.post("", status_code=status.HTTP_201_CREATED)
async def subir_foto(archivo: UploadFile, yo: Usuario = Depends(usuario_actual),
                     almacen: AlmacenFotos = Depends(almacen_fotos)):
    if not yo.es_arrendador:
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Solo los arrendadores suben fotos")
    extension = PERMITIDOS.get(archivo.content_type or "")
    if not extension:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "Formato no permitido. Usa JPG, PNG o WEBP")
    contenido = await archivo.read()
    if len(contenido) > MAX_BYTES:
        raise HTTPException(status.HTTP_400_BAD_REQUEST, "La foto supera 5 MB")
    try:
        url = almacen.guardar(f"{uuid.uuid4().hex}{extension}", contenido, archivo.content_type)
    except ErrorAlmacen:
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, "No se pudo guardar la foto. Intenta de nuevo.")
    return {"url": url}
