# Imagen de la web (React). Dos etapas: 1) Node compila; 2) nginx sirve los archivos ya compilados.

# ---- Etapa 1: compilar ----
FROM node:22-alpine AS construir
WORKDIR /web
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# Dirección del backend tal como la ve el NAVEGADOR (no el contenedor).
ARG VITE_API_URL=http://localhost:8000
ENV VITE_API_URL=${VITE_API_URL}
RUN npm run build

# ---- Etapa 2: servir ----
FROM nginx:1.27-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=construir /web/dist /usr/share/nginx/html
EXPOSE 80
