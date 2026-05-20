-- ============================================================
-- Teracloud Internship - Desafío de Ingreso v2
-- Parte 2: Queries SQL
-- ============================================================


-- ============================================================
-- QUERY 1B (elegida): Top 3 ciudades por gasto promedio POR CLIENTE
--   Solo pedidos completados, normalizando ciudad (TRIM + UPPER).
--
-- Decisión: elegí la interpretación B (promedio del gasto total
-- de cada cliente, luego promediado entre clientes de la ciudad).
-- Razón: la A está distorsionada por clientes con muchos pedidos
-- baratos. La B trata a cada cliente igual, representando mejor
-- al "cliente típico" de cada ciudad.
-- Ver decisiones.md §2.2 para el razonamiento completo.
--
-- Resultado:
--   VALENCIA  |  3006.09 | 4 clientes   <- outlier $9999.99, ver §2.3
--   ZARAGOZA  |   561.82 | 2 clientes
--   MADRID    |   517.48 | 11 clientes
-- ============================================================
SELECT ciudad_norm,
       ROUND(AVG(gasto_cliente), 2) AS avg_gasto_cliente,
       COUNT(*)                     AS n_clientes
FROM (
    SELECT TRIM(UPPER(c.ciudad))  AS ciudad_norm,
           p.id_cliente,
           SUM(p.monto)           AS gasto_cliente
    FROM pedidos p
    JOIN clientes c ON p.id_cliente = c.id_cliente
    WHERE p.estado     = 'completado'
      AND p.monto      IS NOT NULL
      AND c.ciudad     IS NOT NULL
    GROUP BY ciudad_norm, p.id_cliente
) t
GROUP BY ciudad_norm
ORDER BY avg_gasto_cliente DESC
LIMIT 3;
-- RESULTADO:
-- VALENCIA | 3006.09 | 4
-- ZARAGOZA |  561.82 | 2
-- MADRID   |  517.48 | 11


-- BONUS: Interpretación A (AVG del ticket por pedido) para contraste
-- Resultado:
--   VALENCIA | 668.02 | 18 pedidos
--   ZARAGOZA | 140.45 |  8 pedidos
--   MADRID   | 126.50 | 45 pedidos
SELECT TRIM(UPPER(c.ciudad))   AS ciudad_norm,
       ROUND(AVG(p.monto), 2) AS avg_ticket,
       COUNT(p.id_pedido)     AS n_pedidos
FROM pedidos p
JOIN clientes c ON p.id_cliente = c.id_cliente
WHERE p.estado  = 'completado'
  AND p.monto   IS NOT NULL
  AND c.ciudad  IS NOT NULL
GROUP BY ciudad_norm
ORDER BY avg_ticket DESC
LIMIT 3;
-- RESULTADO:
-- VALENCIA | 668.02 | 18
-- ZARAGOZA | 140.45 |  8
-- MADRID   | 126.50 | 45


-- ============================================================
-- QUERY 2: Calidad de datos
-- Encontré 5 tipos de suciedad (el enunciado pedía ≥3).
-- ============================================================

-- 2a. Pedidos huérfanos: id_cliente no existe en clientes
-- (la tabla pedidos no tiene FK explícita, por diseño)
SELECT p.id_pedido,
       p.id_cliente,
       'huerfano' AS problema
FROM pedidos p
LEFT JOIN clientes c ON p.id_cliente = c.id_cliente
WHERE c.id_cliente IS NULL;
-- RESULTADO:
-- 1159 | 99  | huerfano
-- 1160 | 99  | huerfano
-- 1161 | 101 | huerfano
-- 1162 | 250 | huerfano


-- 2b. Pedidos con monto NULL
SELECT id_pedido, id_cliente, 'monto NULL' AS problema
FROM pedidos
WHERE monto IS NULL;
-- RESULTADO: 11 pedidos (1011,1032,1039,1041,1071,1075,1079,1081,1089,1116,1154)


-- 2c. Ciudades con casing o espacios inconsistentes
-- ('madrid', 'MADRID', 'Barcelona ' con espacio al final)
SELECT id_cliente, nombre, ciudad,
       'ciudad inconsistente (casing/espacios)' AS problema
FROM clientes
WHERE ciudad != TRIM(ciudad)
   OR ciudad != (
       SELECT ciudad FROM clientes c2
       WHERE TRIM(UPPER(c2.ciudad)) = TRIM(UPPER(clientes.ciudad))
       ORDER BY ciudad LIMIT 1
   );
-- Forma más directa para mostrar los casos:
SELECT id_cliente, nombre, ciudad, LENGTH(ciudad) AS len,
       'ciudad inconsistente' AS problema
FROM clientes
WHERE ciudad IS NOT NULL
  AND (ciudad != TRIM(ciudad)
    OR ciudad = 'madrid'
    OR ciudad = 'MADRID');
-- RESULTADO muestra: id 5 (madrid), 6 (Barcelona<space>), 8 (MADRID)


-- 2d. Clientes duplicados (mismo email, distintos id_cliente)
SELECT email,
       COUNT(*)                  AS cant,
       GROUP_CONCAT(id_cliente)  AS ids,
       'email duplicado'         AS problema
FROM clientes
GROUP BY email
HAVING cant > 1;
-- RESULTADO:
-- cesar.a@mail.com | 2 | 29,31 | email duplicado


-- 2e. Cliente sin ciudad (NULL)
SELECT id_cliente, nombre, ciudad, 'ciudad NULL' AS problema
FROM clientes
WHERE ciudad IS NULL;
-- RESULTADO:
-- 13 | Marta Silva | NULL | ciudad NULL


-- ============================================================
-- QUERY 3: Clientes que NUNCA hicieron un pedido (ningún estado)
-- ============================================================
SELECT c.id_cliente,
       c.nombre,
       c.ciudad
FROM clientes c
LEFT JOIN pedidos p ON c.id_cliente = p.id_cliente
WHERE p.id_pedido IS NULL
ORDER BY c.ciudad;
-- RESULTADO:
-- 33 | Florencia Acuna | Bilbao
-- 32 | Eduardo Pinto   | Sevilla
