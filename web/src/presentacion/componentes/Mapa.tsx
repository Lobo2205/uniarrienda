import { useEffect, useRef } from 'react';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';

// Fix default marker icon (Leaflet pierde las rutas al empaquetar con Vite)
import markerIcon2x from 'leaflet/dist/images/marker-icon-2x.png';
import markerIcon from 'leaflet/dist/images/marker-icon.png';
import markerShadow from 'leaflet/dist/images/marker-shadow.png';

import { tr } from '../../nucleo/i18n';
delete (L.Icon.Default.prototype as any)._getIconUrl;
L.Icon.Default.mergeOptions({
  iconUrl: markerIcon,
  iconRetinaUrl: markerIcon2x,
  shadowUrl: markerShadow,
});

/** Centro de Bogotá por defecto */
const BOGOTA: L.LatLngTuple = [4.6097, -74.0817];

// ---------------------------------------------------------------------------
// MapaPicker: mapa donde el arrendador toca para poner un pin.
// ---------------------------------------------------------------------------
interface PropsMapaPicker {
  latitud: number | null;
  longitud: number | null;
  onChange: (lat: number, lng: number) => void;
}

export function MapaPicker({ latitud, longitud, onChange }: PropsMapaPicker) {
  const contenedor = useRef<HTMLDivElement>(null);
  const mapaRef = useRef<L.Map | null>(null);
  const pinRef = useRef<L.Marker | null>(null);

  useEffect(() => {
    if (!contenedor.current || mapaRef.current) return;

    const centro: L.LatLngTuple = latitud != null && longitud != null ? [latitud, longitud] : BOGOTA;
    const mapa = L.map(contenedor.current, { scrollWheelZoom: true }).setView(centro, 14);

    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
      maxZoom: 19,
    }).addTo(mapa);

    if (latitud != null && longitud != null) {
      pinRef.current = L.marker([latitud, longitud], { draggable: true }).addTo(mapa);
      pinRef.current.on('dragend', () => {
        const p = pinRef.current!.getLatLng();
        onChange(p.lat, p.lng);
      });
    }

    mapa.on('click', (e: L.LeafletMouseEvent) => {
      const { lat, lng } = e.latlng;
      if (pinRef.current) {
        pinRef.current.setLatLng([lat, lng]);
      } else {
        pinRef.current = L.marker([lat, lng], { draggable: true }).addTo(mapa);
        pinRef.current.on('dragend', () => {
          const p = pinRef.current!.getLatLng();
          onChange(p.lat, p.lng);
        });
      }
      onChange(lat, lng);
    });

    mapaRef.current = mapa;

    return () => {
      mapa.remove();
      mapaRef.current = null;
      pinRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  return (
    <div>
      <div ref={contenedor} style={{ height: 280, borderRadius: 16, overflow: 'hidden', border: '1px solid var(--n200)' }} />
      <span className="texto-chico texto-suave" style={{ marginTop: 6, display: 'block' }}>
        {latitud != null ? `📍 ${latitud.toFixed(5)}, ${longitud!.toFixed(5)}` : tr('Haz clic en el mapa para marcar la ubicación. Puedes arrastrar el pin.')}
      </span>
    </div>
  );
}

// ---------------------------------------------------------------------------
// MapaVista: mapa estático con un pin (sin edición), para el detalle.
// ---------------------------------------------------------------------------
interface PropsMapaVista {
  latitud: number;
  longitud: number;
  altura?: number;
}

export function MapaVista({ latitud, longitud, altura = 220 }: PropsMapaVista) {
  const contenedor = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!contenedor.current) return;

    const mapa = L.map(contenedor.current, {
      scrollWheelZoom: false,
      dragging: true,
      zoomControl: true,
    }).setView([latitud, longitud], 15);

    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      attribution: '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>',
      maxZoom: 19,
    }).addTo(mapa);

    L.marker([latitud, longitud]).addTo(mapa);

    return () => { mapa.remove(); };
  }, [latitud, longitud]);

  return (
    <div ref={contenedor} style={{ height: altura, borderRadius: 16, overflow: 'hidden', border: '1px solid var(--n200)' }} />
  );
}
