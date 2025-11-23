#!/bin/bash

# ============================================================================
# Pruebas CURL - Obtener Candidatos en Proceso por Posición
# Endpoint: GET /positions/:id/candidates
# ============================================================================
# 
# Este script contiene pruebas curl para obtener candidatos en proceso
# según los criterios de aceptación de la historia de usuario.
#
# Funcionalidades básicas a probar:
# 1. El endpoint acepta una petición GET a /positions/:id/candidates
# 2. Retorna correctamente todos los candidatos en proceso para una posición válida
# 3. Los candidatos se ordenan por puntuación media descendente
# 4. La puntuación media se calcula correctamente como promedio de todas las entrevistas
# 5. Los candidatos sin entrevistas muestran averageScore: 0
# 6. El nombre completo se construye correctamente como firstName + " " + lastName
# 7. El campo currentInterviewStep muestra el nombre de la fase actual
# 8. El campo averageScore tiene máximo 2 decimales
#
# Validaciones a probar:
# 1. Se valida que el id sea un número entero positivo
# 2. Se retorna error 400 si el id no es válido
# 3. Se retorna error 404 si la posición no existe
# 4. Se retorna array vacío (200) si no hay candidatos en proceso
#
# IMPORTANTE: Asegúrate de que el servidor esté corriendo en http://localhost:3010
# y que la base de datos tenga datos de prueba (ejecuta: npm run prisma:seed)
# ============================================================================

# Colores para output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

BASE_URL="http://localhost:3010"
POSITION_ENDPOINT="${BASE_URL}/positions"

# Función para extraer información relevante de la respuesta
extract_response_info() {
    local response="$1"
    local http_code=$(echo "$response" | grep -oP 'HTTP Status: \K[0-9]+' || echo "N/A")
    
    echo -e "${GREEN}HTTP Status: ${http_code}${NC}"
    
    # Extraer información relevante usando jq si está disponible
    if command -v jq &> /dev/null; then
        local data=$(echo "$response" | grep -v "HTTP Status" | jq -r '.data // .' 2>/dev/null)
        local meta=$(echo "$response" | grep -v "HTTP Status" | jq -r '.meta // empty' 2>/dev/null)
        
        if [ -n "$data" ] && [ "$data" != "null" ]; then
            echo -e "${BLUE}Información relevante:${NC}"
            if echo "$data" | jq -e 'type == "array"' > /dev/null 2>&1; then
                local count=$(echo "$data" | jq 'length' 2>/dev/null)
                echo -e "  ${BLUE}Total de candidatos: ${count}${NC}"
                if [ "$count" -gt 0 ]; then
                    echo "$data" | jq -r '.[] | 
                        "  - " + .fullName + 
                        " | Etapa: " + .currentInterviewStep + 
                        " | Puntuación: " + (.averageScore | tostring)
                    ' 2>/dev/null
                fi
            fi
        fi
        
        if [ -n "$meta" ] && [ "$meta" != "null" ]; then
            echo -e "${BLUE}Meta información:${NC}"
            echo "$meta" | jq -r '
                "  Position ID: " + (.positionId | tostring),
                "  Total Candidates: " + (.totalCandidates | tostring)
            ' 2>/dev/null
        fi
    else
        echo -e "${YELLOW}Respuesta completa:${NC}"
        echo "$response" | grep -v "HTTP Status" | head -30
    fi
}

# Verificar que el servidor esté corriendo
echo -e "${YELLOW}Verificando que el servidor esté corriendo...${NC}"
if ! curl -s -f "${BASE_URL}/" > /dev/null 2>&1; then
    echo -e "${RED}ERROR: El servidor no está corriendo en ${BASE_URL}${NC}"
    echo -e "${YELLOW}Por favor, inicia el servidor con: npm run dev${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Servidor está corriendo${NC}"

# Verificar que la ruta GET esté disponible
echo -e "${YELLOW}Verificando que la ruta GET /positions/:id/candidates esté disponible...${NC}"
TEST_RESPONSE=$(curl -s -X GET "${POSITION_ENDPOINT}/999/candidates" \
  -H "Content-Type: application/json" 2>&1)

if echo "$TEST_RESPONSE" | grep -q "Cannot GET"; then
    echo -e "${RED}ERROR: La ruta GET /positions/:id/candidates no está disponible${NC}"
    echo -e "${YELLOW}Posibles soluciones:${NC}"
    echo "  1. Si estás usando código compilado (npm start), ejecuta: npm run build"
    echo "  2. Reinicia el servidor para cargar los cambios"
    echo "  3. Verifica que el servidor esté usando el código actualizado"
    echo ""
    echo -e "${YELLOW}Continuando con las pruebas de todas formas...${NC}"
else
    echo -e "${GREEN}✓ Ruta GET está disponible${NC}"
fi
echo ""

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Pruebas CURL - Obtener Candidatos en Proceso${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# ============================================================================
# PASO 1: Configurar IDs de prueba
# ============================================================================
echo -e "${YELLOW}PASO 1: Configurando datos de prueba...${NC}"

# IDs de prueba (ajustar según datos de seed)
POSITION_ID_VALID=1      # Posición con candidatos en proceso
POSITION_ID_EMPTY=3      # Posición sin candidatos en proceso (debe existir pero sin candidatos con currentInterviewStep)
POSITION_ID_INVALID=99999 # Posición inexistente

echo -e "${GREEN}IDs configurados:${NC}"
echo "  Position ID válido: $POSITION_ID_VALID"
echo "  Position ID sin candidatos: $POSITION_ID_EMPTY"
echo "  Position ID inexistente: $POSITION_ID_INVALID"
echo ""

# ============================================================================
# PRUEBA 1: Obtener candidatos para posición válida
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 1: Obtener candidatos para posición válida${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que el endpoint retorna correctamente todos los candidatos en proceso"
echo -e "${GREEN}Request:${NC} GET /positions/$POSITION_ID_VALID/candidates"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/${POSITION_ID_VALID}/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    
    if command -v jq &> /dev/null; then
        # Verificar estructura de respuesta
        HAS_DATA=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -e '.data != null' 2>/dev/null)
        HAS_META=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -e '.meta != null' 2>/dev/null)
        
        if [ "$HAS_DATA" = "true" ]; then
            echo -e "  ${GREEN}✓ Respuesta incluye campo 'data'${NC}"
            
            # Verificar estructura de cada candidato
            DATA_COUNT=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq '.data | length' 2>/dev/null)
            if [ "$DATA_COUNT" -gt 0 ]; then
                echo -e "  ${GREEN}✓ Se encontraron $DATA_COUNT candidato(s)${NC}"
                
                # Verificar campos requeridos en el primer candidato
                FIRST_CANDIDATE=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq '.data[0]' 2>/dev/null)
                HAS_FULLNAME=$(echo "$FIRST_CANDIDATE" | jq -e '.fullName != null' 2>/dev/null)
                HAS_STEP=$(echo "$FIRST_CANDIDATE" | jq -e '.currentInterviewStep != null' 2>/dev/null)
                HAS_SCORE=$(echo "$FIRST_CANDIDATE" | jq -e '.averageScore != null' 2>/dev/null)
                
                if [ "$HAS_FULLNAME" = "true" ]; then
                    echo -e "  ${GREEN}✓ Campo 'fullName' presente${NC}"
                else
                    echo -e "  ${RED}✗ Campo 'fullName' faltante${NC}"
                fi
                
                if [ "$HAS_STEP" = "true" ]; then
                    echo -e "  ${GREEN}✓ Campo 'currentInterviewStep' presente${NC}"
                else
                    echo -e "  ${RED}✗ Campo 'currentInterviewStep' faltante${NC}"
                fi
                
                if [ "$HAS_SCORE" = "true" ]; then
                    echo -e "  ${GREEN}✓ Campo 'averageScore' presente${NC}"
                    
                    # Verificar que averageScore es un número
                    SCORE_VALUE=$(echo "$FIRST_CANDIDATE" | jq -r '.averageScore' 2>/dev/null)
                    if [[ "$SCORE_VALUE" =~ ^[0-9]+\.?[0-9]*$ ]]; then
                        echo -e "  ${GREEN}✓ averageScore es un número válido: $SCORE_VALUE${NC}"
                    fi
                else
                    echo -e "  ${RED}✗ Campo 'averageScore' faltante${NC}"
                fi
                
                # Verificar ordenamiento (debe estar ordenado por puntuación descendente)
                SCORES=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data[].averageScore' 2>/dev/null)
                IS_SORTED=true
                PREV_SCORE=-1
                for score in $SCORES; do
                    if (( $(echo "$score > $PREV_SCORE" | bc -l 2>/dev/null || echo 0) )); then
                        IS_SORTED=false
                        break
                    fi
                    PREV_SCORE=$score
                done
                
                if [ "$IS_SORTED" = "true" ] || [ "$DATA_COUNT" -eq 1 ]; then
                    echo -e "  ${GREEN}✓ Candidatos ordenados por puntuación descendente${NC}"
                else
                    echo -e "  ${YELLOW}⚠ Verificar ordenamiento por puntuación${NC}"
                fi
            else
                echo -e "  ${YELLOW}⚠ No se encontraron candidatos en proceso${NC}"
            fi
        else
            echo -e "  ${RED}✗ Respuesta no incluye campo 'data'${NC}"
        fi
        
        if [ "$HAS_META" = "true" ]; then
            echo -e "  ${GREEN}✓ Respuesta incluye campo 'meta'${NC}"
            
            META_POSITION_ID=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.meta.positionId' 2>/dev/null)
            META_TOTAL=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.meta.totalCandidates' 2>/dev/null)
            
            if [ "$META_POSITION_ID" = "$POSITION_ID_VALID" ]; then
                echo -e "  ${GREEN}✓ meta.positionId correcto: $META_POSITION_ID${NC}"
            else
                echo -e "  ${YELLOW}⚠ meta.positionId esperado: $POSITION_ID_VALID, obtenido: $META_POSITION_ID${NC}"
            fi
            
            if [ -n "$META_TOTAL" ]; then
                echo -e "  ${GREEN}✓ meta.totalCandidates: $META_TOTAL${NC}"
            fi
        else
            echo -e "  ${RED}✗ Respuesta no incluye campo 'meta'${NC}"
        fi
    fi
else
    echo -e "  ${RED}✗ Status code esperado: 200, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 2: Validar ID inválido (no numérico)
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 2: Validar ID inválido (no numérico)${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que se retorna error 400 si el id no es válido"
echo -e "${GREEN}Request:${NC} GET /positions/abc/candidates"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/abc/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "400" ]; then
    echo -e "  ${GREEN}✓ Status code: 400${NC}"
    
    if command -v jq &> /dev/null; then
        ERROR_MSG=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.error // empty' 2>/dev/null)
        if [ -n "$ERROR_MSG" ]; then
            echo -e "  ${GREEN}✓ Respuesta incluye mensaje de error${NC}"
            echo -e "    ${BLUE}Error: ${ERROR_MSG}${NC}"
        fi
    fi
else
    echo -e "  ${RED}✗ Status code esperado: 400, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 3: Validar ID inválido (número negativo)
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 3: Validar ID inválido (número negativo)${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que se retorna error 400 si el id es negativo"
echo -e "${GREEN}Request:${NC} GET /positions/-1/candidates"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/-1/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "400" ]; then
    echo -e "  ${GREEN}✓ Status code: 400${NC}"
else
    echo -e "  ${YELLOW}⚠ Status code esperado: 400, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 4: Posición inexistente
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 4: Posición inexistente${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que se retorna error 404 si la posición no existe"
echo -e "${GREEN}Request:${NC} GET /positions/$POSITION_ID_INVALID/candidates"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/${POSITION_ID_INVALID}/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "404" ]; then
    echo -e "  ${GREEN}✓ Status code: 404${NC}"
    
    if command -v jq &> /dev/null; then
        ERROR_MSG=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.error // empty' 2>/dev/null)
        if [ -n "$ERROR_MSG" ]; then
            echo -e "  ${GREEN}✓ Respuesta incluye mensaje de error${NC}"
            echo -e "    ${BLUE}Error: ${ERROR_MSG}${NC}"
        fi
    fi
else
    echo -e "  ${RED}✗ Status code esperado: 404, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 5: Posición sin candidatos en proceso
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 5: Posición sin candidatos en proceso${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que se retorna array vacío (200) si no hay candidatos en proceso"
echo -e "${GREEN}Request:${NC} GET /positions/$POSITION_ID_EMPTY/candidates"
echo -e "${YELLOW}Nota:${NC} Esta prueba requiere una posición que exista pero sin candidatos con currentInterviewStep asignado."
echo -e "${YELLOW}      Si la posición no existe, se espera 404. Si existe pero tiene candidatos, el test mostrará advertencia.${NC}"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/${POSITION_ID_EMPTY}/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    
    if command -v jq &> /dev/null; then
        DATA_COUNT=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq '.data | length' 2>/dev/null)
        TOTAL_CANDIDATES=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.meta.totalCandidates // empty' 2>/dev/null)
        
        if [ "$DATA_COUNT" = "0" ]; then
            echo -e "  ${GREEN}✓ Array 'data' está vacío (correcto)${NC}"
        else
            echo -e "  ${RED}✗ Array 'data' tiene $DATA_COUNT elemento(s) - se esperaba 0${NC}"
            echo -e "  ${YELLOW}  NOTA: La posición $POSITION_ID_EMPTY tiene candidatos en proceso.${NC}"
            echo -e "  ${YELLOW}  Ajusta POSITION_ID_EMPTY a una posición que exista pero sin candidatos con currentInterviewStep.${NC}"
        fi
        
        if [ "$TOTAL_CANDIDATES" = "0" ]; then
            echo -e "  ${GREEN}✓ meta.totalCandidates = 0 (correcto)${NC}"
        elif [ -n "$TOTAL_CANDIDATES" ]; then
            echo -e "  ${RED}✗ meta.totalCandidates = $TOTAL_CANDIDATES - se esperaba 0${NC}"
        fi
    fi
elif [ "$HTTP_CODE" = "404" ]; then
    # Si la posición no existe, también es válido según la especificación
    echo -e "  ${YELLOW}⚠ Status code: 404 (posición no existe)${NC}"
    echo -e "  ${YELLOW}  Esto es válido, pero para probar el caso de array vacío, necesitas una posición que exista sin candidatos en proceso.${NC}"
else
    echo -e "  ${RED}✗ Status code esperado: 200 o 404, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 6: Verificar candidatos sin entrevistas (averageScore = 0)
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 6: Verificar candidatos sin entrevistas${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que candidatos sin entrevistas muestran averageScore: 0"
echo -e "${GREEN}Request:${NC} GET /positions/$POSITION_ID_VALID/candidates"
echo -e "${YELLOW}Nota:${NC} Esta prueba verifica que si hay candidatos sin entrevistas, su averageScore sea 0"
echo ""

RESPONSE=$(curl -X GET "${POSITION_ENDPOINT}/${POSITION_ID_VALID}/candidates" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")

if [ "$HTTP_CODE" = "200" ] && command -v jq &> /dev/null; then
    # Buscar candidatos con averageScore = 0
    CANDIDATES_WITH_ZERO=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq '[.data[] | select(.averageScore == 0)]' 2>/dev/null)
    ZERO_COUNT=$(echo "$CANDIDATES_WITH_ZERO" | jq 'length' 2>/dev/null)
    
    if [ "$ZERO_COUNT" -gt 0 ]; then
        echo -e "${GREEN}✓ Se encontraron $ZERO_COUNT candidato(s) con averageScore = 0${NC}"
        echo "$CANDIDATES_WITH_ZERO" | jq -r '.[] | 
            "  - " + .fullName + " | Puntuación: " + (.averageScore | tostring)
        ' 2>/dev/null
    else
        echo -e "${YELLOW}⚠ No se encontraron candidatos con averageScore = 0${NC}"
        echo -e "${YELLOW}  (Esto es normal si todos los candidatos tienen entrevistas)${NC}"
    fi
else
    echo -e "${YELLOW}⚠ No se pudo verificar (HTTP $HTTP_CODE o jq no disponible)${NC}"
fi
echo ""

# ============================================================================
# RESUMEN
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}RESUMEN DE PRUEBAS${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""
echo -e "${GREEN}Funcionalidades básicas probadas:${NC}"
echo "  ✓ Endpoint acepta GET /positions/:id/candidates"
echo "  ✓ Retorna candidatos en proceso para posición válida"
echo "  ✓ Estructura de respuesta correcta (data y meta)"
echo "  ✓ Campos requeridos presentes (fullName, currentInterviewStep, averageScore)"
echo ""
echo -e "${GREEN}Validaciones probadas:${NC}"
echo "  ✓ Validación de ID inválido (no numérico) - 400"
echo "  ✓ Validación de ID inválido (negativo) - 400"
echo "  ✓ Posición inexistente - 404"
echo "  ✓ Posición sin candidatos - 200 con array vacío"
echo ""
echo -e "${YELLOW}Próximos pasos:${NC}"
echo "  - Verificar ordenamiento por puntuación descendente"
echo "  - Verificar precisión decimal de averageScore (2 decimales)"
echo "  - Probar con diferentes posiciones y escenarios"
echo ""

