import { useState, type FormEvent } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useDependencias } from '../../aplicacion/dependencias';
import { useUsuario } from '../../aplicacion/sesion';
import { useCarga } from '../../aplicacion/useCarga';
import { filtrosVacios } from '../../dominio/modelos';
import { TIPOS_INMUEBLE } from '../../nucleo/formato';
import { EstadoVacio, TarjetaInmueble, VistaCarga } from '../componentes/comunes';
import { Icono } from '../componentes/Icono';

import { tr } from '../../nucleo/i18n';
/** E01 · Inicio del estudiante: buscador, tipos y publicaciones recientes. */
export function InicioEstudiante() {
  const u = useUsuario();
  const { inmuebles } = useDependencias();
  const navegar = useNavigate();
  const [texto, setTexto] = useState('');
  const carga = useCarga(async () => (await inmuebles.buscar(filtrosVacios())).elementos, [inmuebles]);

  const buscar = (e: FormEvent) => {
    e.preventDefault();
    navegar(texto.trim() ? `/buscar?texto=${encodeURIComponent(texto.trim())}` : '/buscar');
  };

  return (
    <>
      <section className="heroe">
        <p style={{ margin: '0 0 6px', opacity: 0.85, fontWeight: 600 }}>{tr('Hola,')}{' '}{u.nombre.split(' ')[0]} 👋</p>
        <h1>{u.universidad ? tr('Encuentra vivienda cerca de {0}', { 0: u.universidad }) : tr('Encuentra tu próximo hogar')}</h1>
        <form className="buscador-heroe" onSubmit={buscar} role="search">
          <input
            aria-label={tr('Buscar inmuebles')}
            placeholder={tr('Busca por barrio, título o descripción')}
            value={texto}
            onChange={(e) => setTexto(e.target.value)}
          />
          <button className="boton boton-primario" type="submit">
            <Icono nombre="buscar" tamano={18} /> {tr('Buscar')}</button>
        </form>
        <div className="chips" style={{ marginTop: 16 }}>
          {Object.entries(TIPOS_INMUEBLE).map(([clave, nombre]) => (
            <Link key={clave} to={`/buscar?tipo=${clave}`} className="chip">{tr(nombre)}</Link>
          ))}
        </div>
      </section>

      <div className="fila-espacio" style={{ marginBottom: 16 }}>
        <h2 className="titulo-seccion" style={{ margin: 0 }}>{tr('Publicados recientemente')}</h2>
        <Link to="/buscar" className="boton boton-texto">{tr('Ver todo')}{' '}<Icono nombre="derecha" tamano={16} /></Link>
      </div>
      <VistaCarga carga={carga}>
        {(lista) =>
          lista.length === 0 ? (
            <EstadoVacio icono="casa" titulo={tr('Aún no hay inmuebles')} mensaje={tr('Cuando los arrendadores publiquen, aparecerán aquí.')} />
          ) : (
            <div className="rejilla-inmuebles">
              {lista.slice(0, 8).map((i) => <TarjetaInmueble key={i.id} inmueble={i} />)}
            </div>
          )
        }
      </VistaCarga>
    </>
  );
}
