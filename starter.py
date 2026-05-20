"""
Teracloud Internship - Desafío de Ingreso v2
Parte 1: analizar_sentimiento(texto)

Decisiones de diseño documentadas en decisiones.md.
"""
import re
from pathlib import Path


# ------------------ PARTE 1 ------------------

def extraer_rating(linea: str) -> int | None:
    """
    Intenta extraer un rating numérico de una línea de texto.

    Estrategia (orden de prioridad):
    1. Buscar patrones explícitos: "rating: N", "rating N", "puntaje: N"
    2. Buscar patrón X/5 o X/Y (solo si Y es 5)
    3. Contar estrellas Unicode ★ (cada ★ = 1 punto)
    4. Buscar número suelto como fallback

    En todos los casos: si el primer número encontrado no está en [1..5], descartar.
    No se clampea: fuera de rango → ignorar.
    Si hay múltiples candidatos → tomar el primero (ver decisiones.md §1.3).
    """

    linea_lower = linea.lower()

    # Patrón 1: "rating: N", "rating N", "puntaje: N"
    m = re.search(r'(?:rating|puntaje)\s*:?\s*(\d+(?:\.\d+)?)', linea_lower)
    if m:
        val = float(m.group(1))
        if val == int(val) and 1 <= int(val) <= 5:
            return int(val)
        return None  # fuera de rango → descartar (ej: rating: 10)

    # Patrón 2: X/5
    m = re.search(r'(\d+)\s*/\s*5\b', linea_lower)
    if m:
        val = int(m.group(1))
        if 1 <= val <= 5:
            return val
        return None

    # Patrón 3: estrellas ★ (máx 5)
    stars = linea.count('★')
    if stars > 0:
        if 1 <= stars <= 5:
            return stars
        return None

    # Sin rating reconocible → None
    return None


def analizar_sentimiento(texto: str) -> dict:
    """
    Procesa el texto multilinea de reviews y devuelve conteo por categoría.

    Clasificación:
      - rating 4 o 5 → 'Positivo'
      - rating 3     → 'Neutro'
      - rating 1 o 2 → 'Negativo'
      - sin rating válido (1..5) → ignorar línea

    Ver decisiones.md para el razonamiento detrás de cada caso borde.
    """
    resultado = {'Positivo': 0, 'Neutro': 0, 'Negativo': 0}

    for linea in texto.splitlines():
        linea = linea.strip()
        if not linea:
            continue

        rating = extraer_rating(linea)
        if rating is None:
            continue  # sin rating válido: ignorar

        if rating >= 4:
            resultado['Positivo'] += 1
        elif rating == 3:
            resultado['Neutro'] += 1
        else:  # 1 o 2
            resultado['Negativo'] += 1

    return resultado


# ------------------ DEMO ------------------
if __name__ == "__main__":
    texto = Path("reviews.txt").read_text(encoding="utf-8")

    print("=== Procesando reviews.txt ===")
    print()

    # Mostrar línea por línea qué se detectó (útil para auditoría)
    for linea in texto.splitlines():
        linea_strip = linea.strip()
        if not linea_strip:
            continue
        rating = extraer_rating(linea_strip)
        estado = f"rating={rating}" if rating is not None else "IGNORADA"
        print(f"  [{estado:12}] {linea_strip[:60]}")

    print()
    print("Resumen:", analizar_sentimiento(texto))
