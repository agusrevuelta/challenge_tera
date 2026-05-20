# decisiones.md — Teracloud Internship 

> Documento de supuestos, decisiones y razonamiento.
> Generado con asistencia de Claude (Anthropic). Ver sección "Uso de IA" al final.

---

## Parte 1 — Procesamiento de reviews

### 1.1 Texto vs. rating numérico: ¿cuál pesa más?

**Decisión:** el rating numérico gana siempre sobre el texto.

**Razonamiento:** analizar texto en español con sarcasmo ("Genial... NO. Pésimo servicio.") requiere NLP real — tokenización, detección de negaciones, contexto cultural. Sin eso, cualquier inferencia del sentimiento a partir del texto es un *guess*. El número es la señal más estructurada disponible, así que se prioriza. Es una decisión pragmática, no perfecta: acepto que un rating de 5 con texto negativo quede clasificado como Positivo, porque esa inconsistencia la documentamos en vez de inventar una corrección que tampoco sería confiable.

**Casos concretos:**
- `"Genial... NO. Pésimo servicio. (rating: 5)"` → Positivo (rating=5 gana)
- `"Pésimo producto (rating: 5)"` → Positivo (ídem)
- `"Excelente!!!!! (rating: 1)"` → Negativo (rating=1 gana)

Estas líneas se procesan sin excepción especial. La inconsistencia es ruido del canal de recolección, no algo que debamos "corregir" algorítmicamente.

---

### 1.2 Ratings fuera de rango (ej: `rating: 10`, `9/5`)

**Decisión:** descartar. No clampear.

**Razonamiento:** clampear (forzar 10→5) asume que el usuario *quiso* usar una escala 1-5 y se equivocó. Pero quizás estaba usando una escala 1-10, o 1-100. No lo sé. Inventar una intención introduce un sesgo no documentable.

El enunciado dice explícitamente: *"Ignorá líneas sin rating válido (1..5)"*. Un `rating: 10` no es válido en esa escala. Descartar es más honesto y consistente con la consigna.

**Casos:**
- `"producto excelente rating: 10"` → IGNORADA
- `"9/5 si pudiera, los amo"` → IGNORADA (patrón X/5 con X=9, fuera de rango)

---

### 1.3 Múltiples números / ratings en una línea

**Decisión:** tomar el primer número encontrado por cada patrón, en orden de prioridad.

**Orden de prioridad en `extraer_rating()`:**
1. Patrón explícito: `"rating: N"`, `"rating N"`, `"puntaje: N"`
2. Patrón fracción: `"N/5"`
3. Estrellas Unicode `★` (conteo)
4. (no hay fallback de número suelto para evitar falsos positivos)

**Razonamiento:** la alternativa sería tomar el último número, o el más cercano a la palabra "rating". Pero sin más contexto cualquier regla es arbitraria. Lo importante es elegir una y documentarla. El primer match en el patrón más específico minimiza las ambigüedades.

**Caso de prueba:** `"rating: 3, puntaje: 5"` → se toma `3` (primer match del patrón explícito). Si el input fuera `"puntaje: 5 rating: 3"` también tomaría `5` porque ambos son patrón 1 y busco la primera ocurrencia.

---

### 1.4 Líneas ignoradas y por qué

| Línea | Razón |
|---|---|
| `"mal servicio"` | Sin rating de ningún tipo |
| `"sin comentarios"` | Sin rating |
| `"ok"` | Sin rating |
| `"Recomendado al 100%. 5 estrellas."` | "5 estrellas" en texto pero no en formato reconocible (★); "100%" no es un rating. Ignorada. |
| `"sin rating disponible (rating: ??)"` | `??` no es numérico |
| `"producto excelente rating: 10"` | Fuera de rango 1-5 |
| `"9/5 si pudiera, los amo"` | Fuera de rango en formato N/5 |

**Resultado final:** `{'Positivo': 12, 'Neutro': 3, 'Negativo': 10}` — 25 líneas procesadas, 7 ignoradas.

---

## Parte 2 — SQL

### 2.1 Normalización de ciudad

Los datos tienen `'Madrid'`, `'madrid'`, `'MADRID'` y `'Barcelona '` (con espacio). En todos los queries aplico `TRIM(UPPER(c.ciudad))` para agrupar correctamente. Sin esto, el Query 1 daría resultados fragmentados por ciudad.

### 2.2 Query 1: ¿qué interpretación de "promedio"?

**Elegí la interpretación B:** promedio del gasto total por cliente, luego promediado entre los clientes de esa ciudad.

**Razonamiento:** la interpretación A (AVG de todos los tickets de la ciudad) está distorsionada por clientes con muchos pedidos baratos. Si un cliente hizo 20 pedidos de $10 y otro hizo 1 de $200, el primero "pesa" más en el promedio. La B trata a cada cliente igual, lo que es más representativo del "cliente típico" de esa ciudad.

**Ambas están en `respuestas_sql.sql` para contraste.**

### 2.3 Valencia lidera — outlier importante

Con la interpretación B, Valencia da $3.006,09 promedio. Esto es sospechoso: hay un pedido de $9.999,99 (id_pedido=1165, cliente Gabriela Sanz). Con solo 4 clientes en Valencia, un único outlier mueve el promedio enormemente. El "liderazgo" de Valencia no es significativo estadísticamente. Lo reporto en la síntesis.

### 2.4 Suciedad encontrada en Query 2 (5 tipos, pedía ≥3)

1. **Pedidos huérfanos:** `id_cliente` 99, 101 y 250 no existen en `clientes`
2. **Monto NULL:** 11 pedidos sin monto registrado
3. **Ciudad inconsistente:** `'madrid'`, `'MADRID'`, `'Barcelona '` (espacio trailing)
4. **Email duplicado:** `cesar.a@mail.com` aparece en id_cliente 29 y 31 (posible duplicado o cliente familiar)
5. **Ciudad NULL:** cliente 13 (Marta Silva) sin ciudad

Adicionalmente: pedidos con monto negativo están en estado `'devuelto'` — eso parece intencional según el enunciado, no es suciedad sino convención del sistema.

### 2.5 Query 3: clientes sin pedidos

Solo 2 clientes nunca hicieron un pedido: Florencia Acuna (Bilbao) y Eduardo Pinto (Sevilla). Se usa LEFT JOIN con `WHERE p.id_pedido IS NULL` para detectarlos.

---

## Parte 3 — Bug y síntesis

### 3.1 Bug en el query del compañero

**El bug:** el `WHERE p.estado = 'completado' AND p.monto > 0` convierte el `LEFT JOIN` en un `INNER JOIN` implícito. Cuando un cliente no tiene pedidos completados, su fila en el join tiene `p.*` = NULL, y el WHERE filtra esas filas — eliminando del resultado a clientes (y ciudades) sin pedidos completados.

**Consecuencia concreta:** Bilbao aparece con resultados "raros" porque sus clientes tienen pocos o ningún pedido completado. Sevilla también se ve afectada. Además, sin normalización de ciudad, Madrid se fragmenta en tres grupos distintos.

**Fix:** mover los filtros de pedidos al `ON` del JOIN, y normalizar ciudad con `TRIM(UPPER(...))`. Ver `query_corregido.sql`.

---

## Uso de IA

**Herramienta:** Claude (claude.ai)

**Prompt principal usado:**
> "Tengo un challenge de internship de data. Subí el zip con los archivos. Resolve el challenge y devolveme un zip entregable. A la hora de resolver tené en cuenta estos mis razonamientos: 1.1 El rating numerico gana sobre el texto porque analizar texto en español con sarcasmo ("Genial... NO") requiere NLP real. Sin eso, cualquier inferencia del texto es un guess. El número es la señal más estructurada que tenés, así que la priorizás. Es una decisión pragmática, no perfecta. 1.2 Descarto el rating 10 y no lo clampeo pq clampear asume que el usuario quiso decir 5. Pero quizás estaba usando una escala del 1 al 10. No sabés. Descartar es más honesto que inventar una intención. El enunciado además dice "ignorá líneas sin rating válido (1..5)", lo que refuerza el descarte. 1.3 Tomo el primer numero de varios pq es mas simple. La alternativa sería el último, o el más cercano a la palabra "rating", pero sin más contexto cualquier regla es arbitraria. Lo importante es elegir una y documentarla. 2.2 Elegi la interpretacion b del query 1 porque la interpretación A está distorsionada por clientes con muchos pedidos baratos. Si un cliente hizo 20 pedidos de $10 y otro hizo 1 de $200, el primero "pesa" más en el promedio. La B trata a cada cliente igual, lo que es más representativo del "cliente típico" de esa ciudad. 2.3 Valencia lidera pero es sospechoso porque hay un pedido de $9.999,99 que infla todo. Con 4 clientes en Valencia, un solo outlier mueve el promedio enormemente. 3.1 Ninguna hipotesis es testeable porque las reviews no tienen id_cliente."

**Qué acepté de la IA:**
- Estructura general del código Python y el `extraer_rating()` con los patrones regex
- Las queries SQL y sus comentarios explicativos
- El análisis del bug de la Parte 3.1

**Qué mantuve propio (razonamiento previo al prompt):**
- La decisión de priorizar rating numérico sobre texto (§1.1)
- El descarte en vez de clampeo para valores fuera de rango (§1.2)
- La elección del primer número en caso de múltiples candidatos (§1.3)
- La elección de interpretación B para el Query 1 (§2.2)
- La observación sobre el outlier de Valencia (§2.3)
- La conclusión de que H1 y H2 son intestables dado el diseño de los datos (§3.1 síntesis)

**Qué descarté:**
- Sugerencias de usar NLP (spacy/transformers) para el sarcasmo: correcto técnicamente pero over-engineered para este scope y tiempo disponible
