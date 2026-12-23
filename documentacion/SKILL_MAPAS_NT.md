# SKILL COMPLETO: Generador de Mapas para Nuestra Tierra 2.0 (`.ntdsl`)

Usa este archivo como instrucción/contexto para **cualquier IA** (ChatGPT, Claude, Gemini, Cursor, etc.). Con esta guía la IA podrá crear mapas completos en español (`.ntdsl`) que el editor de **Nuestra Tierra 2.0** construye automáticamente paso a paso con barra de carga.

> **Dónde pegar el código generado:**
> Dentro del Editor de Mapas → Barra izquierda de categorías → Botón **`IA`** (al final) → Pegar código → **`GENERAR MAPA`**.
>
> **Compilador por consola (opcional):**
> `python herramientas/compilar_ntdsl.py mi_mapa.ntdsl mi_mapa.ntmap`

---

## 1. Sistema de coordenadas
- `1 unidad = 1 metro`.
- `Y` es la altura vertical (`Y = 0.0` es el suelo plano base).
- `X` (Este/Oeste) y `Z` (Norte/Sur) forman el plano horizontal.
- `rot_y` está en **grados** (`0` a `360`).

---

## 2. Comandos del lenguaje `.ntdsl`

Cada instrucción va en una línea. Los comentarios empiezan con `#` o `//`.

### A. Metadatos y aparición
| Comando | Sintaxis | Ejemplo |
|---|---|---|
| `mapa` | `mapa "Nombre"` | `mapa "Valle Cafetero"` |
| `autor` | `autor "Nombre"` | `autor "PanterStudio"` |
| `hora` | `hora 0..24` | `hora 16.5` (12=mediodía, 18=atardecer, 22=noche) |
| `spawn` | `spawn x y z [rot_y]` | `spawn 0 1.0 -80 0` (siempre `y >= 1.0`) |

### B. Carreteras y vías (rectas, curvas suaves y conexiones limpias)

**1. Tramo recto (`via`):**
```ntdsl
via <tipo> x1 y1 z1 x2 y2 z2 [superficie] [separador]
```

**2. Vía continua con curvas suaves (`ruta`) — ¡recomendada para carreteras y autopistas!**
Conecta 2 o más puntos en cadena automáticamente (`prior`/`next`) y calcula tangentes suaves en cada vértice para que las tractomulas puedan girar sin quiebres bruscos:
```ntdsl
ruta <tipo> <superficie> <separador> x1 y1 z1 x2 y2 z2 x3 y3 z3 [x4 y4 z4 ...]
```
Ejemplo de curva de montaña suave:
```ntdsl
ruta nacional asfalto ninguno 0 0 -160 0 0 -80 35 0 0 90 0 60 160 0 60
```

**Reglas obligatorias de conexión y anti-cruces:**
- **Usa puntos de enlace exactos**: si una calle secundaria nace de una avenida en `(0, 0, 0)`, empieza la calle en `(±12, 0, 0)` (tocando el borde sin encimar el eje central) o comparte exactamente el mismo punto `(x, y, z)` si es un cruce planificado.
- **No encimes dos `via`/`ruta` paralelas** a menos de `24 m` de distancia en calles o `40 m` en autopistas.
- **Curvas amplias para tractomulas**: entre puntos de una `ruta`, deja al menos `35–60 m` y evita ángulos cerrados mayores a `45°` en un solo salto (usa 2 o 3 puntos intermedios para girar `90°`).
- **Malla ordenada (Grid)**: define primero el eje principal (ej. `X = 0`), luego ejes transversales en `Z = -80, 0, +80`, y alinea todos los lotes, casas y parqueos a esos ejes.

**Tipos de vía (`<tipo>`):**
| Nombre en `.ntdsl` | ID interno | Descripción / Carriles | Margen lateral libre |
|---|---|---|---|
| `calle_1` | `4` | Calle 1 carril | `±10 m` |
| `calle_2` / `calle` | `0` | Calle 2 vías | `±14 m` |
| `calle_3` | `10` | Calle 3 vías | `±16 m` |
| `avenida_4` / `avenida` | `1` | Avenida 4 vías | `±18 m` |
| `autopista_6` / `autopista` | `2` | Autopista 6 vías | `±24 m` |
| `doble_calzada` | `6` | Doble calzada 8 carriles | `±28 m` |
| `nacional` / `carretera_nacional` | `5` | Carretera Nacional | `±16 m` |
| `trocha` | `3` | Trocha rural | `±12 m` |
| `adoquin` / `via_adoquinada` | `7` | Vía adoquinada | `±14 m` |
| `recebo` / `via_recebo` | `8` | Vía en recebo | `±14 m` |
| `ciclovia` | `9` | Ciclovía peatonal | `±8 m` |

**Superficies (`[superficie]`):**
- `asfalto` (0, defecto), `adoquin` (3), `recebo` (4), `arena` (6), `cemento` (7), `tierra` (8).

**Separador central (`[separador]`):**
- `ninguno` (0, defecto), `verde` / `bulevar` (1), `jersey` (2), `concreto` (3).

### C. Objetos 3D (edificios, mobiliario y vegetación)
```ntdsl
objeto "id_modelo" x y z [rot_y] [escala]
fila "id_modelo" x1 z1 x2 z2 cantidad [y] [rot_y]
bosque "id_arbol" cx cz radio cantidad [y]
```
**Catálogo REAL de IDs (`GeneradorModelosCiudad.gd`):**
- **Residencial / Comercial:** `casa_suburbana`, `casa_moderna`, `edificio_residencial`, `tienda_barrio`, `centro_comercial`, `rascacielos`
- **Servicios / Industria / Logística:** `hospital`, `estacion_bomberos`, `bodega_industrial`, `fabrica_mensajeria`, `gasolinera`, `garaje_doble`, `garaje_terminal`, `garaje_moderno`
- **Plazas / Mobiliario urbano:** `plaza_parque`, `banca_parque`, `poste_luz`, `semaforo`, `senal_pare`
- **Vegetación:** `arboleda_unidad`, `arbol_roble`, `arbol_pino`, `arbusto_flores`

### D. Casas y edificios procedurales (`casa_procedural`)
Genera edificaciones modulares configurables (`casa_modular` + `config_casa`).
```ntdsl
casa_procedural x y z rot_y ancho fondo pisos tipo_techo [garaje] [balcon] [luz]
```
- `ancho`: `4.0` a `36.0` m
- `fondo`: `4.0` a `30.0` m
- `pisos`: `1` a `12`
- `tipo_techo`: `dos_aguas` | `plano` | `cuatro_aguas`
- Flags opcionales: `garaje` (`true`/`false`), `balcon` (`true`/`false`), `luz` (`true`/`false` luz nocturna).

*(Otras claves avanzadas soportadas por `DatosCasaModular` en `.ntmap`: `forma` `"rectangular"`, `altura_piso` `2.4..7.5`, `altura_zocalo` `0..1.4`, `pendiente_techo` `8..48`, `alero` `0..1.5`, `ventanas_frente`, `ventanas_lados`, `ventanas_atras`, `tiene_porche`, `tiene_toldo`, `tiene_chimenea`, `tiene_totem`, `modulos_conjunto` `1..5`, `muelles_carga` `0..5`, `silos_laterales` `0..4`, `unidades_hvac` `0..6`).*

### E. Gasolineras procedurales (`gasolinera`)
```ntdsl
gasolinera cx cz ancho fondo [bahias] [surtidores] [altura_techo] [y]
```
Crea un rectángulo de estación de servicio completo (`cantidad_bahias`, `cantidad_surtidores`, `altura_techo` defecto `5.2`, `adaptar_terreno: true`).

### F. Estacionamientos / Parqueos (`parqueo`)
```ntdsl
parqueo cx cz ancho fondo [tipo] [iluminacion] [arbolado] [y]
```
- `tipo`: `0` (automóviles), `1` (camiones / tractomulas).
- `iluminacion`: `true` / `false`.
- `arbolado`: `true` / `false`.

### G. Muros y cerramientos (`muro`)
```ntdsl
muro "id_muro" x1 z1 x2 z2 [escala_y] [y]
```

### H. Zonas de concreto / Plazas (`concreto`)
```ntdsl
concreto cx cz ancho fondo [acabado] [bordillo] [y]
```
- `acabado`: `0` (cemento estándar), etc. `bordillo`: `true` / `false`.

### I. Cuerpos de agua (`agua`)
```ntdsl
agua x y z radio [profundidad] [tipo]
```
- `tipo`: `0` (lago/estanque). `profundidad` defecto `3.0`.

### J. Lotes de zonificación (`lote`)
Crea lotes de zonificación reales (`zonas_cs2` de `ControladorZonificacion.gd`) alineados a las vías:
```ntdsl
lote <tipo> cx cz ancho fondo [rot_y] [ocupada] [y]
```
- `<tipo>`: `residencial` (`1`), `comercial` (`2`), `industrial` (`3`), `mixto` (`4`).
- `ocupada`: `false` (disponible para construir) o `true` (ya ocupada por un edificio que pongas encima).
- **Regla de alineación**: si la vía corre sobre `X = 0` (`avenida_4`, margen `±18 m`), coloca un lote de `ancho = 20 m` con su centro en `X = ±28 m` (borde más cercano en `±18 m`, nunca tocando la calzada!).

---

## 3. Referencia de Terreno y Pinceles PBR / Follaje (`ControladorTerreno.gd`)

Los **23 pinceles/materiales reales** del editor de terreno son:
- **Pastos y verdes:** `cesped_verde`, `pasto_kikuyo`, `trebol_pradera`, `cesped_seco`, `cesped_paramo`, `musgo_bosque`
- **Tierra, grava y roca:** `tierra_fertil`, `barro_arcilla`, `arena_grava`, `cascajo_recebo`, `roca_gris`, `roca_ocre`
- **Follaje 3D:** `follaje_cesped_fino`, `follaje_pasto_alto`, `follaje_pajonal_seco`, `follaje_trebol_flores`, `follaje_helecho`, `follaje_arbusto_bajo`, `follaje_kikuyo_denso`, `follaje_espiga_dorada`, `follaje_cola_zorro`, `follaje_lirio_silvestre`, `follaje_junco_ribera`

---

## 4. Tráfico, Zonificación y Equipamiento Vial
En el archivo `.ntmap` el editor también maneja:
- `carreteras` (formato `2`: `puntos`, `intersecciones`, `islas_rotonda`)
- `equipamiento_vias` (postes, reductores, demarcación asociada a `inicio` / `fin` de `RoadPoint`)
- `zonas_cs2` (lotes de zonificación con `pts`, `centro`, `rot_y`, `tipo`, `ocupada`)
- **Tráfico IA:** Se genera automáticamente a lo largo de la red de `carreteras` creada con `via`.

---

## 5. Reglas obligatorias para la IA
1. Devuelve **únicamente** un bloque de código `.ntdsl` limpio y válido.
2. Inicia siempre con `mapa`, `autor`, `hora` y `spawn` (`y = 1.0`).
3. **Usa SOLO IDs reales** del catálogo de arriba (no inventes nombres como `"casa_roja"` o `"arbol_grande"`).
4. **Respeta el margen de las vías**: nunca pongas edificios, gasolineras ni árboles sobre la calzada.
5. Usa `bosque` con máximo `120–150` árboles por comando para buen rendimiento en celulares Android.
6. Crea composiciones coherentes: vía principal + cruces, iluminación con `fila "poste_luz"`, zonas verdes con `bosque`, al menos 1 `gasolinera` y 1 `parqueo` para camiones.

---

## 6. Ejemplo completo (ciudad funcional con todo)
```ntdsl
mapa "Corredor Industrial del Valle"
autor "PanterStudio"
hora 16.5

# Aparición del camión sobre la avenida principal
spawn 0 1.0 -110 0

# Red vial principal (autopista + cruce urbano + trocha rural)
via avenida_4 0 0 -160 0 0 160 asfalto verde
via calle_2 -130 0 0 130 0 0 adoquin
via trocha -130 0 0 -220 0 60 tierra

# Zona de servicios: gasolinera y parqueadero de tractomulas
gasolinera -36 -50 28 22 2 4 5.2 0
parqueo 38 -52 34 26 1 true true 0
concreto 0 42 36 28 0 true 0

# Plaza y servicios públicos
objeto "plaza_parque" 0 0 42 0 1.0
objeto "hospital" -46 0 42 90 1.0
objeto "estacion_bomberos" 46 0 42 -90 1.0
objeto "fabrica_mensajeria" 48 0 -105 -90 1.0
objeto "bodega_industrial" -48 0 -105 90 1.0

# Casas y edificios procedurales
casa_procedural -24 0 90 90 12 10 2 dos_aguas true false true
casa_procedural -24 0 118 90 14 10 3 plano false true true
casa_procedural 24 0 90 -90 11 9 2 cuatro_aguas true true true
casa_procedural 24 0 118 -90 16 12 4 plano false true true

# Casas y comercios en fila
fila "tienda_barrio" -22 18 -22 32 3 0 90
fila "casa_moderna" 22 18 22 32 3 0 -90

# Postes de luz y señalización
fila "poste_luz" -13 -140 -13 140 8 0 0
fila "poste_luz" 13 -140 13 140 8 0 180

# Lago y bosques alrededor
agua -105 0 95 26 3.5 0
bosque "arbol_roble" -105 -65 30 22 0
bosque "arbol_pino" 105 85 32 24 0
bosque "arbusto_flores" 0 42 18 14 0
```
