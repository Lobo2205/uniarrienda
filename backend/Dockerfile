# Imagen del backend (FastAPI). Se construye con: docker compose build backend
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Primero solo las dependencias: si no cambian, Docker reutiliza esta capa y el build es rápido.
COPY requirements.txt .
RUN pip install -r requirements.txt

# Luego el código. Las claves NO van en la imagen: llegan al arrancar desde backend/.env (env_file).
COPY app ./app

# Usuario sin privilegios y carpeta para las fotos subidas (se guarda en un volumen).
RUN useradd --create-home uniarrienda && mkdir -p /app/media && chown -R uniarrienda /app
USER uniarrienda

EXPOSE 8000

# Crea las tablas y los datos de ejemplo (si ya existen no hace nada) y arranca la API.
# PORT lo pone la nube (Render); en Docker local se usa 8000. WEB_CONCURRENCY = cuántos procesos.
CMD ["sh", "-c", "python -m app.infraestructura.semilla && uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --workers ${WEB_CONCURRENCY:-2} --proxy-headers --forwarded-allow-ips='*'"]
