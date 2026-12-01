import { createContext, useContext, type ReactNode } from 'react';
import type { Dependencias } from '../dominio/puertos';

// Inyección de dependencias: la raíz de composición (main.tsx) entrega los puertos
// y cualquier pantalla los pide con useDependencias(), sin saber qué adaptador hay detrás.
const ContextoDependencias = createContext<Dependencias | null>(null);

export function ProveedorDependencias({ valor, children }: { valor: Dependencias; children: ReactNode }) {
  return <ContextoDependencias.Provider value={valor}>{children}</ContextoDependencias.Provider>;
}

export function useDependencias(): Dependencias {
  const d = useContext(ContextoDependencias);
  if (!d) throw new Error('Falta ProveedorDependencias en la raíz de la app');
  return d;
}
