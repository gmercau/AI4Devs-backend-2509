# Pruebas CURL - Funcionalidades Básicas

Este documento contiene comandos curl individuales para probar las funcionalidades básicas del endpoint `PUT /candidates/:id/stage` según los criterios de aceptación.

## Configuración

**Base URL:** `http://localhost:3010`

**Asegúrate de:**
- El servidor esté corriendo en el puerto 3010
- La base de datos tenga datos de prueba (ejecuta: `npm run prisma:seed`)
- Ajustar los IDs según tus datos de prueba

## IDs de Prueba (ajusta según tu BD)

Basado en el seed, los IDs típicos son:
- **Candidate ID:** 1 (John Doe)
- **Application ID:** 1 (aplicación de John Doe a Software Engineer)
- **Interview Step IDs:**
  - 1: Initial Screening
  - 2: Technical Interview
  - 3: Manager Interview

---

## PRUEBA 1: Actualizar etapa SIN notes

**Objetivo:** Verificar que el endpoint acepta PUT con `applicationId` e `interviewStepId`

**Criterio:** El endpoint acepta una petición PUT a `/candidates/:id/stage` con `applicationId` e `interviewStepId` en el body

```bash
curl -X PUT "http://localhost:3010/candidates/1/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": 1,
    "interviewStepId": 2
  }' | jq '.'
```

**Verificar:**
- ✅ Status code: 200
- ✅ `currentInterviewStep` = 2
- ✅ Respuesta incluye `position` con `id` y `title`
- ✅ Respuesta incluye `interviewStep` con `id`, `name`, `orderIndex` e `interviewType`

---

## PRUEBA 2: Actualizar etapa CON notes

**Objetivo:** Verificar que el campo `notes` se actualiza correctamente

**Criterio:** Actualiza el campo `notes` si se proporciona

```bash
curl -X PUT "http://localhost:3010/candidates/1/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": 1,
    "interviewStepId": 3,
    "notes": "Candidato avanzó a la siguiente etapa después de la entrevista técnica"
  }' | jq '.'
```

**Verificar:**
- ✅ Status code: 200
- ✅ `currentInterviewStep` = 3
- ✅ `notes` contiene el texto proporcionado
- ✅ Respuesta incluye toda la información relacionada

---

## PRUEBA 3: Verificar persistencia (GET)

**Objetivo:** Confirmar que los cambios se guardaron en la base de datos

**Criterio:** Actualiza correctamente el campo `currentInterviewStep` en la tabla `Application`

```bash
curl -X GET "http://localhost:3010/candidates/1" \
  -H "Content-Type: application/json" | jq '.'
```

**Verificar:**
- ✅ La aplicación tiene `currentInterviewStep` = 3 (o el último valor actualizado)
- ✅ La aplicación tiene `notes` con el valor actualizado

---

## PRUEBA 4: Actualizar a otra etapa (múltiples actualizaciones)

**Objetivo:** Verificar que se pueden hacer múltiples actualizaciones

**Criterio:** Actualiza correctamente el campo `currentInterviewStep` en la tabla `Application`

```bash
curl -X PUT "http://localhost:3010/candidates/1/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": 1,
    "interviewStepId": 1,
    "notes": "Regresando a etapa inicial para revisión"
  }' | jq '.'
```

**Verificar:**
- ✅ Status code: 200
- ✅ `currentInterviewStep` = 1
- ✅ `notes` se actualiza correctamente

---

## PRUEBA 5: Verificar respuesta completa

**Objetivo:** Confirmar que la respuesta incluye toda la información relacionada

**Criterio:** Retorna la aplicación actualizada con información relacionada (position, interviewStep) en la respuesta 200

```bash
curl -X PUT "http://localhost:3010/candidates/1/stage" \
  -H "Content-Type: application/json" \
  -d '{
    "applicationId": 1,
    "interviewStepId": 2,
    "notes": "Prueba de respuesta completa"
  }' | jq '.'
```

**Verificar estructura de respuesta:**
```json
{
  "message": "Stage updated successfully",
  "data": {
    "application": {
      "id": 1,
      "positionId": 3,
      "candidateId": 1,
      "applicationDate": "...",
      "currentInterviewStep": 2,
      "notes": "Prueba de respuesta completa",
      "position": {
        "id": 3,
        "title": "Software Engineer"
      },
      "interviewStep": {
        "id": 2,
        "name": "Technical Interview",
        "orderIndex": 2,
        "interviewType": {
          "id": 2,
          "name": "Technical Interview"
        }
      }
    }
  }
}
```

---

## Ejecutar todas las pruebas

Si prefieres ejecutar todas las pruebas de una vez, usa el script:

```bash
cd backend
./curl_tests_basic_functionality.sh
```

O si no tienes permisos de ejecución:

```bash
bash curl_tests_basic_functionality.sh
```

---

## Notas

1. **Ajustar IDs:** Los IDs en los ejemplos (1, 2, 3) son referenciales. Ajusta según tus datos de prueba.

2. **Obtener IDs reales:** Puedes obtener los IDs reales consultando:
   ```bash
   # Ver candidato con sus aplicaciones
   curl http://localhost:3010/candidates/1 | jq '.'
   ```

3. **Validar InterviewStep:** Asegúrate de que el `interviewStepId` pertenezca al mismo `InterviewFlow` que la posición de la aplicación.

4. **Formato de respuesta:** Usa `jq '.'` para formatear la respuesta JSON, o elimínalo si no tienes `jq` instalado.

