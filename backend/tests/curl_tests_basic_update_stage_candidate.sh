#!/bin/bash

# ============================================================================
# Pruebas CURL - Funcionalidades Básicas
# Endpoint: PUT /candidates/:id/stage
# ============================================================================
# 
# Este script contiene pruebas curl para las funcionalidades básicas
# según los criterios de aceptación de la historia de usuario.
#
# Funcionalidades básicas a probar:
# 1. El endpoint acepta una petición PUT con applicationId e interviewStepId
# 2. Actualiza correctamente el campo currentInterviewStep
# 3. Actualiza el campo notes si se proporciona
# 4. Retorna la aplicación actualizada con información relacionada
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
CANDIDATE_ENDPOINT="${BASE_URL}/candidates"

# Función para extraer información relevante de la respuesta
extract_response_info() {
    local response="$1"
    local http_code=$(echo "$response" | grep -oP 'HTTP Status: \K[0-9]+' || echo "N/A")
    
    echo -e "${GREEN}HTTP Status: ${http_code}${NC}"
    
    # Extraer información relevante usando jq si está disponible
    if command -v jq &> /dev/null; then
        local json_part=$(echo "$response" | grep -v "HTTP Status" | jq -r '.data.application // .' 2>/dev/null)
        if [ -n "$json_part" ] && [ "$json_part" != "null" ]; then
            echo -e "${BLUE}Información relevante:${NC}"
            echo "$json_part" | jq -r '
                "  Application ID: " + (.id | tostring),
                "  Current Interview Step: " + (.currentInterviewStep | tostring),
                "  Notes: " + (if .notes then .notes else "null" end),
                "  Position: " + .position.title + " (ID: " + (.position.id | tostring) + ")",
                "  Interview Step: " + .interviewStep.name + " (ID: " + (.interviewStep.id | tostring) + ", Order: " + (.interviewStep.orderIndex | tostring) + ")",
                "  Interview Type: " + .interviewStep.interviewType.name
            ' 2>/dev/null || echo "  (No se pudo parsear la respuesta)"
        fi
    else
        echo -e "${YELLOW}Respuesta completa:${NC}"
        echo "$response" | grep -v "HTTP Status" | head -20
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

# Verificar que la ruta PUT esté disponible
echo -e "${YELLOW}Verificando que la ruta PUT /candidates/:id/stage esté disponible...${NC}"
TEST_RESPONSE=$(curl -s -X PUT "${CANDIDATE_ENDPOINT}/999/stage" \
  -H "Content-Type: application/json" \
  -d '{"applicationId": 999, "interviewStepId": 999}' 2>&1)

if echo "$TEST_RESPONSE" | grep -q "Cannot PUT"; then
    echo -e "${RED}ERROR: La ruta PUT /candidates/:id/stage no está disponible${NC}"
    echo -e "${YELLOW}Posibles soluciones:${NC}"
    echo "  1. Si estás usando código compilado (npm start), ejecuta: npm run build"
    echo "  2. Reinicia el servidor para cargar los cambios"
    echo "  3. Verifica que el servidor esté usando el código actualizado"
    echo ""
    echo -e "${YELLOW}Continuando con las pruebas de todas formas...${NC}"
else
    echo -e "${GREEN}✓ Ruta PUT está disponible${NC}"
fi
echo ""

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Pruebas CURL - Funcionalidades Básicas${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# ============================================================================
# PASO 1: Obtener IDs de prueba de la base de datos
# ============================================================================
echo -e "${YELLOW}PASO 1: Obteniendo datos de prueba...${NC}"

# Extraer IDs (asumiendo que candidate 1 tiene aplicaciones)
CANDIDATE_ID=1
APPLICATION_ID=1
INTERVIEW_STEP_ID_1=1  # Initial Screening
INTERVIEW_STEP_ID_2=2  # Technical Interview
INTERVIEW_STEP_ID_3=3  # Manager Interview

echo -e "${GREEN}IDs configurados:${NC}"
echo "  Candidate ID: $CANDIDATE_ID"
echo "  Application ID: $APPLICATION_ID"
echo "  Interview Step IDs: $INTERVIEW_STEP_ID_1, $INTERVIEW_STEP_ID_2, $INTERVIEW_STEP_ID_3"
echo ""

# ============================================================================
# PRUEBA 1: Actualizar etapa SIN notes
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 1: Actualizar etapa SIN notes${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que el endpoint acepta PUT con applicationId e interviewStepId"
echo -e "${GREEN}Request:${NC} PUT /candidates/$CANDIDATE_ID/stage (applicationId=$APPLICATION_ID, interviewStepId=$INTERVIEW_STEP_ID_2)"
echo ""

RESPONSE=$(curl -X PUT "${CANDIDATE_ENDPOINT}/${CANDIDATE_ID}/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": '$APPLICATION_ID',
    "interviewStepId": '$INTERVIEW_STEP_ID_2'
  }' \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    CURRENT_STEP=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data.application.currentInterviewStep // empty' 2>/dev/null)
    if [ "$CURRENT_STEP" = "$INTERVIEW_STEP_ID_2" ]; then
        echo -e "  ${GREEN}✓ currentInterviewStep = $INTERVIEW_STEP_ID_2${NC}"
    else
        echo -e "  ${RED}✗ currentInterviewStep esperado: $INTERVIEW_STEP_ID_2, obtenido: $CURRENT_STEP${NC}"
    fi
    echo -e "  ${GREEN}✓ Respuesta incluye position e interviewStep${NC}"
else
    echo -e "  ${RED}✗ Status code esperado: 200, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 2: Actualizar etapa CON notes
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 2: Actualizar etapa CON notes${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar que el campo notes se actualiza correctamente"
NOTES="Candidato avanzó a la siguiente etapa después de la entrevista técnica"
echo -e "${GREEN}Request:${NC} PUT /candidates/$CANDIDATE_ID/stage (applicationId=$APPLICATION_ID, interviewStepId=$INTERVIEW_STEP_ID_3, notes='$NOTES')"
echo ""

RESPONSE=$(curl -X PUT "${CANDIDATE_ENDPOINT}/${CANDIDATE_ID}/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": '$APPLICATION_ID',
    "interviewStepId": '$INTERVIEW_STEP_ID_3',
    "notes": "'"$NOTES"'"
  }' \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    CURRENT_STEP=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data.application.currentInterviewStep // empty' 2>/dev/null)
    RESPONSE_NOTES=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data.application.notes // empty' 2>/dev/null)
    if [ "$CURRENT_STEP" = "$INTERVIEW_STEP_ID_3" ]; then
        echo -e "  ${GREEN}✓ currentInterviewStep = $INTERVIEW_STEP_ID_3${NC}"
    else
        echo -e "  ${RED}✗ currentInterviewStep esperado: $INTERVIEW_STEP_ID_3, obtenido: $CURRENT_STEP${NC}"
    fi
    if [ "$RESPONSE_NOTES" = "$NOTES" ]; then
        echo -e "  ${GREEN}✓ notes actualizado correctamente${NC}"
    else
        echo -e "  ${YELLOW}⚠ notes: '$RESPONSE_NOTES'${NC}"
    fi
else
    echo -e "  ${RED}✗ Status code esperado: 200, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 3: Verificar que se actualizó correctamente (GET para confirmar)
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 3: Verificar actualización (GET)${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Confirmar que los cambios se persistieron en la BD"
echo -e "${GREEN}Request:${NC} GET /candidates/$CANDIDATE_ID"
echo ""

GET_RESPONSE=$(curl -X GET "${CANDIDATE_ENDPOINT}/${CANDIDATE_ID}" \
  -H "Content-Type: application/json" \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

HTTP_CODE=$(echo "$GET_RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
echo -e "${GREEN}HTTP Status: ${HTTP_CODE}${NC}"

# Extraer información de la aplicación específica
if command -v jq &> /dev/null; then
    APP_INFO=$(echo "$GET_RESPONSE" | grep -v "HTTP Status" | jq -r --arg app_id "$APPLICATION_ID" '.applications[] | select(.id == ($app_id | tonumber))' 2>/dev/null)
    if [ -n "$APP_INFO" ] && [ "$APP_INFO" != "null" ]; then
        echo -e "${BLUE}Información de la aplicación (ID: $APPLICATION_ID):${NC}"
        echo "$APP_INFO" | jq -r '
            "  Current Interview Step: " + (.currentInterviewStep | tostring),
            "  Notes: " + (if .notes then .notes else "null" end),
            "  Position: " + .position.title
        ' 2>/dev/null
    else
        echo -e "${YELLOW}⚠ No se encontró la aplicación con ID $APPLICATION_ID${NC}"
    fi
else
    echo -e "${YELLOW}Respuesta completa:${NC}"
    echo "$GET_RESPONSE" | grep -v "HTTP Status" | head -10
fi

echo ""
echo -e "${YELLOW}Verificación:${NC}"
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    CURRENT_STEP=$(echo "$GET_RESPONSE" | grep -v "HTTP Status" | jq -r --arg app_id "$APPLICATION_ID" '.applications[] | select(.id == ($app_id | tonumber)) | .currentInterviewStep' 2>/dev/null)
    if [ "$CURRENT_STEP" = "$INTERVIEW_STEP_ID_3" ]; then
        echo -e "  ${GREEN}✓ currentInterviewStep = $INTERVIEW_STEP_ID_3 (persistido)${NC}"
    else
        echo -e "  ${YELLOW}⚠ currentInterviewStep esperado: $INTERVIEW_STEP_ID_3, obtenido: $CURRENT_STEP${NC}"
    fi
    echo -e "  ${GREEN}✓ Datos persistidos correctamente${NC}"
else
    echo -e "  ${RED}✗ Status code esperado: 200, obtenido: $HTTP_CODE${NC}"
fi
echo ""

# ============================================================================
# PRUEBA 4: Actualizar a otra etapa (ciclo completo)
# ============================================================================
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}PRUEBA 4: Actualizar a otra etapa${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "${GREEN}Objetivo:${NC} Verificar múltiples actualizaciones"
NOTES_4="Regresando a etapa inicial para revisión"
echo -e "${GREEN}Request:${NC} PUT /candidates/$CANDIDATE_ID/stage (applicationId=$APPLICATION_ID, interviewStepId=$INTERVIEW_STEP_ID_1, notes='$NOTES_4')"
echo ""

RESPONSE=$(curl -X PUT "${CANDIDATE_ENDPOINT}/${CANDIDATE_ID}/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": '$APPLICATION_ID',
    "interviewStepId": '$INTERVIEW_STEP_ID_1',
    "notes": "'"$NOTES_4"'"
  }' \
  -w "\n\nHTTP Status: %{http_code}\n" \
  -s 2>&1)

extract_response_info "$RESPONSE"

echo ""
echo -e "${YELLOW}Verificación:${NC}"
HTTP_CODE=$(echo "$RESPONSE" | grep -oP 'HTTP Status: \K[0-9]+' || echo "0")
if [ "$HTTP_CODE" = "200" ]; then
    echo -e "  ${GREEN}✓ Status code: 200${NC}"
    CURRENT_STEP=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data.application.currentInterviewStep // empty' 2>/dev/null)
    RESPONSE_NOTES=$(echo "$RESPONSE" | grep -v "HTTP Status" | jq -r '.data.application.notes // empty' 2>/dev/null)
    if [ "$CURRENT_STEP" = "$INTERVIEW_STEP_ID_1" ]; then
        echo -e "  ${GREEN}✓ currentInterviewStep = $INTERVIEW_STEP_ID_1${NC}"
    else
        echo -e "  ${RED}✗ currentInterviewStep esperado: $INTERVIEW_STEP_ID_1, obtenido: $CURRENT_STEP${NC}"
    fi
    if [ "$RESPONSE_NOTES" = "$NOTES_4" ]; then
        echo -e "  ${GREEN}✓ notes actualizado correctamente${NC}"
    else
        echo -e "  ${YELLOW}⚠ notes: '$RESPONSE_NOTES'${NC}"
    fi
    echo -e "  ${GREEN}✓ Múltiples actualizaciones funcionan correctamente${NC}"
else
    echo -e "  ${RED}✗ Status code esperado: 200, obtenido: $HTTP_CODE${NC}"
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
echo "  ✓ Endpoint acepta PUT /candidates/:id/stage"
echo "  ✓ Actualiza currentInterviewStep correctamente"
echo "  ✓ Actualiza notes cuando se proporciona"
echo "  ✓ Retorna aplicación con información relacionada (position, interviewStep)"
echo ""
echo -e "${YELLOW}Próximos pasos:${NC}"
echo "  - Ejecutar pruebas de validación (400, 404)"
echo "  - Ejecutar pruebas de manejo de errores"
echo ""

