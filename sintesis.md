# sintesis.md — Parte 3: Debugging + Síntesis

---

## 3.2 Síntesis

### Hipótesis: ¿qué soportan los datos?

**Ninguna hipótesis es testeable con los datos actuales.**

Las reviews no tienen `id_cliente`. Son texto suelto sin vínculo con la tabla de pedidos. Sin ese puente, no se puede cruzar satisfacción (expresada en reviews) con gasto (expresado en pedidos). No es que los datos digan H1 o H2 — es que los datos no permiten responder la pregunta en absoluto.

Dicho esto, si se aceptara la premisa hipotética de que las reviews representan a la base de clientes en general (sin saber quién escribió cada una), tampoco llegaríamos a una conclusión firme: el dataset tiene 25 reviews procesables para 33 clientes distribuidos en 6 ciudades. Con ese volumen, cualquier correlación observada tendría intervalos de confianza tan amplios que no distinguirían H1 de H2 con ningún nivel de significancia razonable.

### Limitaciones de los datos

**1. Ausencia de identificador en las reviews:** es la limitación más crítica. Sin saber qué cliente escribió qué review, es imposible cruzar satisfacción con comportamiento de compra. Toda la Parte 1 produce estadísticas globales, no por cliente ni por ciudad.

**2. Tamaño muestral:** 33 clientes y ~170 pedidos. Valencia, por ejemplo, tiene 4 clientes y un outlier de $9.999,99 que triplica su promedio. Con muestras tan pequeñas, un solo dato atípico invalida cualquier comparación entre ciudades.

**3. Calidad de los datos:** ciudades con casing inconsistente, 11 montos NULL, 4 pedidos huérfanos, un email duplicado. Antes de analizar tendencias habría que limpiar y reconciliar estas inconsistencias, lo que podría cambiar el ranking de ciudades.

**4. Variables ausentes:** no hay datos de producto, categoría, canal de venta, ni fecha en las reviews. El tiempo importa — un cliente insatisfecho hoy puede haber sido satisfecho hace seis meses, y las reviews no capturan esa dinámica.

**5. Sesgo de selección en las reviews:** los clientes que dejan una review no son una muestra aleatoria. Tienden a ser los más satisfechos o los más insatisfechos. Esto distorsiona el promedio de rating como indicador de satisfacción general.

### Próximo paso propuesto

**Experimento:** agregar `id_cliente` como campo obligatorio en el sistema de recolección de reviews (o linkear las reviews existentes a través del email/cuenta). Con esa columna, se puede hacer un JOIN directo entre reviews y pedidos, calcular la correlación de Spearman entre rating promedio de cada cliente y su gasto total, y testear H1 con un test de correlación estadística apropiado para el tamaño muestral. Adicionalmente, recolectar al menos 30 reviews por ciudad para tener poder estadístico suficiente.

---

## 3.3 Pregunta sin IA

**Si mi jefe me dice "subí el gasto promedio en Madrid" sin más contexto, le respondo:**

"Antes de comprometerte con eso, necesito entender qué meta estás buscando — ¿querés atraer clientes de mayor ticket, aumentar la frecuencia de compra, o mejorar la retención? Cada una lleva a una acción distinta, y 'subir el promedio' se puede lograr de muchas maneras, incluyendo algunas que en realidad bajan el negocio (por ejemplo, desincentivar pedidos pequeños)."
