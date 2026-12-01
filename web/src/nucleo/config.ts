/** Dirección del backend. Se cambia con la variable VITE_API_URL en el archivo .env */
export const URL_API: string = (import.meta.env.VITE_API_URL as string | undefined) ?? 'http://localhost:8000';
